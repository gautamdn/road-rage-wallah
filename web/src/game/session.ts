import * as THREE from "three";
import { TiffinBalanceSystem } from "./balance";
import { DabbawalaBike } from "./bike";
import {
  applyLaneDelta,
  BASE_SPEED,
  BOOST_SPEED_MULTIPLIER,
  clamp,
  damp,
  JUMP_DURATION,
  kindForRoll,
  laneX,
  LANE_COUNT,
  mumbaiRank,
  Palette,
  randInt,
  randRange,
  RECYCLE_Z,
  SPAWN_TOTAL,
  SPAWN_Z,
} from "./constants";
import { SpeedEffects } from "./effects";
import type { GameAction, InputController } from "./input";
import { MumbaiObstacle } from "./obstacles";
import { RunScoring } from "./scoring";
import { skyTexture } from "./textures";
import { MumbaiWorld } from "./world";

export interface HudSnapshot {
  score: number;
  distanceMeters: number;
  combo: number;
  bestCombo: number;
  tiffinsRemaining: number;
  wobbleNormalized: number;
  balanceSigned: number;
  chaiBoostCharge: number;
  chaiBoostActive: boolean;
  chaiBoostRemaining: number;
  dabbaLockRemaining: number;
  lunchRushRemaining: number;
  rankTitle: string;
  speed: number;
}

export interface RunResult {
  score: number;
  distanceMeters: number;
  tiffinsRemaining: number;
  bestCombo: number;
  rankTitle: string;
  crashReason: string;
}

export class DabbawalaSession {
  readonly scene = new THREE.Scene();
  readonly camera: THREE.PerspectiveCamera;
  private readonly renderer: THREE.WebGLRenderer;
  private readonly bike = new DabbawalaBike();
  private readonly world = new MumbaiWorld();
  private readonly effects = new SpeedEffects();
  private readonly live: MumbaiObstacle[] = [];
  private readonly balance = new TiffinBalanceSystem();
  private readonly scoring = new RunScoring();
  private readonly sun: THREE.DirectionalLight;

  private lane = 1;
  private targetX = 0;
  private bikeX = 0;
  private bikeVX = 0;
  private jumpTimer = 0;
  private slowTimer = 0;
  private spawnCooldown = 0.8;
  private elapsed = 0;
  private chaiCharge = 0;
  private chaiTimer = 0;
  private lockTimer = 0;
  private lunchTimer = 0;
  private invulnerableTimer = 0;
  private currentSpeed = BASE_SPEED;
  private finished = false;
  private running = false;
  private paused = false;
  private lastTime = 0;
  private raf = 0;
  private boostPulse = 0;
  private lastBoostPulse = 0;

  onHud?: (hud: HudSnapshot) => void;
  onGameOver?: (result: RunResult) => void;
  onPause?: () => void;

  constructor(
    canvas: HTMLCanvasElement,
    private readonly input: InputController,
  ) {
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.08;

    this.camera = new THREE.PerspectiveCamera(58, 1, 0.1, 180);
    this.camera.position.set(0, 5.4, 9.2);
    this.camera.lookAt(0, 1.1, -8);

    this.sun = new THREE.DirectionalLight(0xfff2d1, 2.15);
    this.configureScene();
    this.resize();
    window.addEventListener("resize", this.resize);
  }

  start(): void {
    this.finished = false;
    this.paused = false;
    this.running = true;
    this.balance.reset();
    this.scoring.reset();
    this.lane = 1;
    this.targetX = laneX(this.lane);
    this.bikeX = this.targetX;
    this.bikeVX = 0;
    this.jumpTimer = 0;
    this.slowTimer = 0;
    this.spawnCooldown = 0.8;
    this.elapsed = 0;
    this.chaiCharge = 0;
    this.chaiTimer = 0;
    this.lockTimer = 0;
    this.lunchTimer = 0;
    this.invulnerableTimer = 0;
    this.currentSpeed = BASE_SPEED;
    this.bike.group.position.set(this.targetX, 0, 0);
    this.clearPickups();
    this.lastTime = performance.now();
    this.input.setEnabled(true);
    this.publishHud();
    this.loop(this.lastTime);
  }

  stop(): void {
    this.running = false;
    this.input.setEnabled(false);
    cancelAnimationFrame(this.raf);
  }

  setPaused(paused: boolean): void {
    this.paused = paused;
    this.input.setEnabled(!paused && this.running && !this.finished);
    if (!paused) this.lastTime = performance.now();
  }

  requestBoost(): void {
    this.boostPulse += 1;
  }

  dispose(): void {
    this.stop();
    window.removeEventListener("resize", this.resize);
    this.renderer.dispose();
  }

  private configureScene(): void {
    this.scene.background = skyTexture();
    this.scene.fog = new THREE.Fog(Palette.fog, 34, 108);

    const hemi = new THREE.HemisphereLight(0xcfe6ff, 0xc9a36a, 0.85);
    this.scene.add(hemi);

    const ambient = new THREE.AmbientLight(0xc7d1e6, 0.35);
    this.scene.add(ambient);

    this.sun.position.set(8, 16, 6);
    this.sun.castShadow = true;
    this.sun.shadow.mapSize.set(1024, 1024);
    this.sun.shadow.camera.near = 1;
    this.sun.shadow.camera.far = 40;
    this.sun.shadow.camera.left = -12;
    this.sun.shadow.camera.right = 12;
    this.sun.shadow.camera.top = 12;
    this.sun.shadow.camera.bottom = -12;
    this.scene.add(this.sun);

    const fill = new THREE.DirectionalLight(0xb8d1ff, 0.45);
    fill.position.set(-8, 6, -4);
    this.scene.add(fill);

    this.bike.group.scale.setScalar(1.18);
    this.bike.group.traverse((child) => {
      const mesh = child as THREE.Mesh;
      if (mesh.isMesh) {
        mesh.castShadow = true;
        mesh.receiveShadow = true;
      }
    });
    this.scene.add(this.bike.group);
    this.scene.add(this.effects.group);
    this.world.populate(this.scene);
  }

  private loop = (time: number): void => {
    if (!this.running) return;
    this.raf = requestAnimationFrame(this.loop);
    const dt = clamp((time - this.lastTime) / 1000, 0, 1 / 20);
    this.lastTime = time;
    if (!this.paused && !this.finished) {
      this.update(dt);
    }
    this.renderer.render(this.scene, this.camera);
  };

  private update(dt: number): void {
    this.elapsed += dt;
    this.handleInput();
    this.tickTimers(dt);
    this.advanceWorld(dt);
    this.updateBike(dt);
    this.balance.stabilizerActive = this.lockTimer > 0;
    this.balance.update(dt);
    if (this.balance.droppedThisStep) {
      this.scoring.resetCombo();
      this.bike.dropTopTiffin();
      buzz(18);
      if (this.balance.isWipedOut) {
        this.endRun("The dabba stack spilled across the lane.");
        return;
      }
    }
    this.collide();
    this.scoring.lunchRushActive = this.lunchTimer > 0;
    this.scoring.addDistance(this.currentSpeed * dt);
    this.bike.applyWobble(this.balance.tilt, this.balance.tiffinsRemaining);
    this.bike.spinWheels(this.currentSpeed, dt);
    this.bike.updateFalling(dt);
    this.effects.update(dt, this.currentSpeed, this.chaiTimer > 0, this.bikeX);
    this.updateCamera(dt);
    this.publishHud();
  }

  private handleInput(): void {
    if (this.boostPulse !== this.lastBoostPulse) {
      this.lastBoostPulse = this.boostPulse;
      this.activateBoost();
    }
    for (const event of this.input.drain()) {
      this.applyAction(event);
    }
  }

  private applyAction(event: GameAction): void {
    switch (event) {
      case "left":
        this.shiftLane(-1);
        break;
      case "right":
        this.shiftLane(1);
        break;
      case "jump":
        this.beginJump();
        break;
      case "steady":
        this.balance.steady();
        buzz(10);
        break;
      case "boost":
        this.activateBoost();
        break;
      case "pause":
        this.onPause?.();
        break;
    }
  }

  private shiftLane(delta: number): void {
    const next = applyLaneDelta(this.lane, delta);
    if (next === this.lane) return;
    const direction = next - this.lane;
    this.lane = next;
    this.targetX = laneX(this.lane);
    this.balance.applyLaneChange(direction);
    buzz(12);
  }

  private beginJump(): void {
    if (this.jumpTimer > 0) return;
    this.jumpTimer = JUMP_DURATION;
    buzz(14);
  }

  private activateBoost(): void {
    if (this.chaiCharge < 1 || this.chaiTimer > 0 || this.finished) return;
    this.chaiCharge = 0;
    this.chaiTimer = 3.4;
    this.invulnerableTimer = 3.4;
    buzz([12, 30, 18]);
  }

  private tickTimers(dt: number): void {
    this.jumpTimer = Math.max(0, this.jumpTimer - dt);
    this.slowTimer = Math.max(0, this.slowTimer - dt);
    this.chaiTimer = Math.max(0, this.chaiTimer - dt);
    this.lockTimer = Math.max(0, this.lockTimer - dt);
    this.lunchTimer = Math.max(0, this.lunchTimer - dt);
    this.invulnerableTimer = Math.max(0, this.invulnerableTimer - dt);
    this.spawnCooldown -= dt;
    if (this.spawnCooldown <= 0) {
      this.spawnPickup();
      this.spawnCooldown = randRange(0.55, 1.05);
    }

    let target = BASE_SPEED + Math.min(this.elapsed * 0.18, 10);
    if (this.chaiTimer > 0) target *= BOOST_SPEED_MULTIPLIER;
    if (this.slowTimer > 0) target *= 0.72;
    this.currentSpeed = damp(this.currentSpeed, target, 3.4, dt);
  }

  private advanceWorld(dt: number): void {
    const dz = this.currentSpeed * dt;
    this.world.scroll(dz, RECYCLE_Z, this.elapsed);
    this.world.driftClouds(dt, dz);
    for (const pickup of this.live) {
      pickup.position.z += dz;
      pickup.tickSway(this.elapsed, dt);
    }
    for (let i = this.live.length - 1; i >= 0; i -= 1) {
      const pickup = this.live[i]!;
      if (pickup.position.z > RECYCLE_Z || (pickup.consumed && pickup.group.userData.collecting != null && pickup.group.userData.collecting <= 0)) {
        this.scene.remove(pickup.group);
        this.live.splice(i, 1);
      }
    }
  }

  private updateBike(dt: number): void {
    const stiffness = 42;
    const damping = 11;
    const accel = (this.targetX - this.bikeX) * stiffness - this.bikeVX * damping;
    this.bikeVX += accel * dt;
    this.bikeX += this.bikeVX * dt;
    this.bike.group.position.x = this.bikeX;
    this.bike.setLean(clamp(-this.bikeVX * 0.045, -0.38, 0.38), dt);

    if (this.jumpTimer > 0) {
      const t = 1 - this.jumpTimer / JUMP_DURATION;
      this.bike.group.position.y = Math.sin(t * Math.PI) * 1.15;
    } else {
      this.bike.group.position.y = damp(this.bike.group.position.y, 0, 18, dt);
    }
  }

  private updateCamera(dt: number): void {
    const speedNorm = clamp((this.currentSpeed - BASE_SPEED) / 16, 0, 1);
    const boost = this.chaiTimer > 0 ? 1 : 0;
    const portrait = this.camera.aspect < 0.85;
    const targetFov = (portrait ? 62 : 50) + speedNorm * 8 + boost * 4;
    this.camera.fov = damp(this.camera.fov, targetFov, 4, dt);
    this.camera.updateProjectionMatrix();

    const bob = Math.sin(this.elapsed * (8 + speedNorm * 6)) * 0.035 * (0.4 + speedNorm);
    const camY = (portrait ? 4.35 : 5.15) + bob + boost * 0.1;
    const camZ = (portrait ? 6.6 : 7.4) + speedNorm * 0.7 + boost * 0.28;
    this.camera.position.x = damp(this.camera.position.x, this.bikeX * 0.28, 6, dt);
    this.camera.position.y = damp(this.camera.position.y, camY, 6, dt);
    this.camera.position.z = damp(this.camera.position.z, camZ, 4, dt);
    this.camera.lookAt(this.bikeX * 0.16, 1.35 + this.bike.group.position.y * 0.25, -7.2);
    this.camera.rotation.z = damp(this.camera.rotation.z, -this.bikeVX * 0.012, 8, dt);
  }

  private spawnPickup(): void {
    const occupied = new Set(this.live.filter((item) => item.position.z < SPAWN_Z + 10).map((item) => item.lane));
    let laneChoice = randInt(0, LANE_COUNT - 1);
    if (occupied.has(laneChoice) && occupied.size < LANE_COUNT) {
      for (let candidate = 0; candidate < LANE_COUNT; candidate += 1) {
        if (!occupied.has(candidate)) {
          laneChoice = candidate;
          break;
        }
      }
    }
    const kind = kindForRoll(randInt(0, SPAWN_TOTAL - 1));
    const node = new MumbaiObstacle(kind, laneChoice);
    node.position.set(laneX(laneChoice), 0, SPAWN_Z);
    this.scene.add(node.group);
    this.live.push(node);
  }

  private collide(): void {
    for (const pickup of this.live) {
      if (pickup.consumed) continue;
      const sameLane = pickup.lane === this.lane && Math.abs(pickup.position.x - this.bikeX) < 1.15;
      const close = Math.abs(pickup.position.z - this.bike.group.position.z) < pickup.hitDepth;
      const near = Math.abs(pickup.position.z - this.bike.group.position.z) < pickup.hitDepth + 0.85;
      if (pickup.kind === "monsoonPuddle" && sameLane && near) {
        pickup.splashIfNeeded(this.scene);
      }
      if (!sameLane || !close) continue;
      this.resolve(pickup);
    }
  }

  private resolve(pickup: MumbaiObstacle): void {
    const airborne = this.jumpTimer > 0;
    switch (pickup.kind) {
      case "pothole":
        if (airborne) return;
        pickup.consumed = true;
        this.balance.applyPothole();
        buzz(20);
        break;
      case "monsoonPuddle":
        pickup.splashIfNeeded(this.scene);
        if (airborne) return;
        pickup.consumed = true;
        this.balance.applyPuddle();
        this.slowTimer = 0.7;
        buzz(16);
        break;
      case "kaaliPeeliTaxi":
        if (this.invulnerableTimer > 0) return;
        pickup.consumed = true;
        this.endRun("A Kaali-Peeli taxi cut across the dabba line.");
        break;
      case "streetHandcart":
        if (airborne || this.invulnerableTimer > 0) return;
        pickup.consumed = true;
        this.endRun("The lunch run clipped a street handcart.");
        break;
      case "cuttingChai":
        pickup.collect();
        this.chaiCharge = 1;
        this.scoring.collectPickup();
        buzz(12);
        break;
      case "steelDabbaLock":
        pickup.collect();
        this.lockTimer = 6;
        this.scoring.collectPickup();
        buzz(12);
        break;
      case "lunchRush":
        pickup.collect();
        this.lunchTimer = 7;
        this.scoring.collectPickup();
        buzz(12);
        break;
    }
  }

  private endRun(reason: string): void {
    if (this.finished) return;
    this.finished = true;
    this.input.setEnabled(false);
    buzz([30, 40, 50]);
    this.publishHud();
    this.onGameOver?.({
      score: this.scoring.score,
      distanceMeters: Math.round(this.scoring.distance),
      tiffinsRemaining: this.balance.tiffinsRemaining,
      bestCombo: this.scoring.bestCombo,
      rankTitle: mumbaiRank(this.scoring.score),
      crashReason: reason,
    });
  }

  private publishHud(): void {
    this.onHud?.({
      score: this.scoring.score,
      distanceMeters: Math.round(this.scoring.distance),
      combo: this.scoring.combo,
      bestCombo: this.scoring.bestCombo,
      tiffinsRemaining: this.balance.tiffinsRemaining,
      wobbleNormalized: this.balance.normalizedWobble,
      balanceSigned: this.balance.signedNormalizedTilt,
      chaiBoostCharge: this.chaiCharge,
      chaiBoostActive: this.chaiTimer > 0,
      chaiBoostRemaining: this.chaiTimer,
      dabbaLockRemaining: this.lockTimer,
      lunchRushRemaining: this.lunchTimer,
      rankTitle: mumbaiRank(this.scoring.score),
      speed: this.currentSpeed,
    });
  }

  private clearPickups(): void {
    for (const pickup of this.live) this.scene.remove(pickup.group);
    this.live.length = 0;
  }

  private resize = (): void => {
    const width = window.innerWidth;
    const height = window.innerHeight;
    this.camera.aspect = width / Math.max(height, 1);
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(width, height, false);
  };
}

function buzz(pattern: number | number[]): void {
  try {
    navigator.vibrate?.(pattern);
  } catch {
    // Vibration is optional.
  }
}
