import * as THREE from "three";
import { TiffinBalanceSystem } from "../balance";
import { DabbawalaBike } from "../bike";
import { BOOST_SPEED_MULTIPLIER, clamp, damp, JUMP_DURATION, mumbaiRank, Palette } from "../constants";
import { RunScoring } from "../scoring";
import type { HudSnapshot, RunResult } from "../session";
import { NeighborhoodActors } from "./actors";
import type { NeighborhoodInput } from "./input";
import {
  DELIVERIES,
  collideBuildings,
  dist2,
  forwardFromHeading,
  nearestStreetName,
  onStreet,
  RED_LIGHT,
  SPRINT_GATE,
  START,
  wrapAngle,
} from "./layout";
import { drawMinimap } from "./minimap";
import { NeighborhoodWorld } from "./world";

const CRUISE = 7.4;
const MAX_SPEED = 13.2;
const TURN_RATE = 1.85;

export interface HoodHud extends HudSnapshot {
  streetName: string;
  objective: string;
  deliveriesDone: number;
  deliveriesTotal: number;
  light: "red" | "amber" | "green";
  sprintHint: string;
  hornReady: boolean;
}

export class NeighborhoodSession {
  readonly scene = new THREE.Scene();
  readonly camera: THREE.PerspectiveCamera;
  private readonly renderer: THREE.WebGLRenderer;
  private readonly bike = new DabbawalaBike();
  private readonly world = new NeighborhoodWorld();
  private readonly actors = new NeighborhoodActors();
  private readonly balance = new TiffinBalanceSystem();
  private readonly scoring = new RunScoring();
  private readonly sun: THREE.DirectionalLight;
  private readonly delivered = new Set<string>();

  private x = START.x;
  private z = START.z;
  private heading = START.heading;
  private speed = 0;
  private steerVisual = 0;
  private jumpTimer = 0;
  private slowTimer = 0;
  private elapsed = 0;
  private chaiCharge = 0;
  private chaiTimer = 0;
  private lockTimer = 0;
  private lunchTimer = 0;
  private invulnerableTimer = 0;
  private hornCooldown = 0;
  private bumpCooldown = 0;
  private lightTimer = 0;
  private light: "red" | "amber" | "green" = "red";
  private sprintArmed = false;
  private sprinting = false;
  private sprintResolved = false;
  private playerWonSprint = false;
  private activeIndex = 0;
  private finished = false;
  private running = false;
  private paused = false;
  private lastTime = 0;
  private raf = 0;
  private steadyHeld = 0;

  onHud?: (hud: HoodHud) => void;
  onGameOver?: (result: RunResult) => void;
  onPause?: () => void;

  constructor(
    canvas: HTMLCanvasElement,
    private readonly input: NeighborhoodInput,
    private readonly minimap: HTMLCanvasElement,
  ) {
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.08;

    this.camera = new THREE.PerspectiveCamera(60, 1, 0.1, 220);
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
    this.delivered.clear();
    this.activeIndex = 0;
    this.x = START.x;
    this.z = START.z;
    this.heading = START.heading;
    this.speed = 0;
    this.steerVisual = 0;
    this.jumpTimer = 0;
    this.slowTimer = 0;
    this.elapsed = 0;
    this.chaiCharge = 0;
    this.chaiTimer = 0;
    this.lockTimer = 0;
    this.lunchTimer = 0;
    this.invulnerableTimer = 0;
    this.hornCooldown = 0;
    this.bumpCooldown = 0;
    this.lightTimer = 0;
    this.light = "red";
    this.sprintArmed = false;
    this.sprinting = false;
    this.sprintResolved = false;
    this.playerWonSprint = false;
    this.actors.reset();
    this.world.setActiveDelivery(DELIVERIES[0]!.id);
    this.world.setLight("red");
    this.bike.group.position.set(this.x, 0, this.z);
    this.bike.group.rotation.y = this.heading;
    this.snapCamera();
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
    this.input.queueBoost();
  }

  dispose(): void {
    this.stop();
    window.removeEventListener("resize", this.resize);
    this.renderer.dispose();
  }

  private configureScene(): void {
    this.scene.background = this.world.sky();
    this.scene.fog = new THREE.Fog(Palette.fog, 42, 130);
    this.scene.add(new THREE.HemisphereLight(0xcfe6ff, 0xc9a36a, 0.88));
    this.scene.add(new THREE.AmbientLight(0xc7d1e6, 0.34));
    this.sun.position.set(18, 28, 10);
    this.sun.castShadow = true;
    this.sun.shadow.mapSize.set(1024, 1024);
    this.sun.shadow.camera.near = 1;
    this.sun.shadow.camera.far = 80;
    this.sun.shadow.camera.left = -28;
    this.sun.shadow.camera.right = 28;
    this.sun.shadow.camera.top = 28;
    this.sun.shadow.camera.bottom = -28;
    this.scene.add(this.sun);
    const fill = new THREE.DirectionalLight(0xb8d1ff, 0.42);
    fill.position.set(-10, 8, -6);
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
    this.scene.add(this.world.group);
    this.scene.add(this.actors.group);
  }

  private loop = (time: number): void => {
    if (!this.running) return;
    this.raf = requestAnimationFrame(this.loop);
    const dt = clamp((time - this.lastTime) / 1000, 0, 1 / 12);
    this.lastTime = time;
    if (!this.paused && !this.finished) this.update(dt);
    this.renderer.render(this.scene, this.camera);
  };

  private update(dt: number): void {
    this.elapsed += dt;
    const controls = this.input.sample();
    if (controls.pause) {
      this.onPause?.();
      return;
    }
    if (controls.boost) this.activateBoost();
    if (controls.horn) this.honk();
    if (controls.jump) this.beginJump();
    if (controls.steady) {
      this.balance.steady();
      buzz(10);
    }
    if (controls.brake > 0.55 && this.speed < 3.2) {
      this.steadyHeld += dt;
      if (this.steadyHeld > 0.18) {
        this.balance.steady();
        this.steadyHeld = 0;
      }
    } else {
      this.steadyHeld = 0;
    }

    this.tickTimers(dt);
    this.tickLight(dt);
    this.drive(controls.steer, controls.throttle, controls.brake, dt);
    this.actors.update(dt, this.elapsed, this.light, this.sprinting);
    this.world.tick(this.elapsed);
    this.world.setLight(this.light);

    this.balance.stabilizerActive = this.lockTimer > 0;
    this.balance.applyTurn(this.steerVisual, this.speed, dt);
    this.balance.update(dt);
    if (this.balance.droppedThisStep) {
      this.scoring.resetCombo();
      this.bike.dropTopTiffin();
      buzz(18);
      if (this.balance.isWipedOut) {
        this.endRun("The dabba stack spilled across the gully.");
        return;
      }
    }

    this.collide();
    this.checkDelivery();
    this.checkSprint();
    this.scoring.lunchRushActive = this.lunchTimer > 0;
    this.scoring.addDistance(Math.abs(this.speed) * dt);
    this.bike.applyWobble(this.balance.tilt, this.balance.tiffinsRemaining);
    this.bike.spinWheels(this.speed, dt);
    this.bike.updateFalling(dt);
    this.updateCamera(dt);
    this.publishHud();
  }

  private drive(steer: number, throttle: number, brake: number, dt: number): void {
    this.steerVisual = damp(this.steerVisual, steer, 10, dt);
    const boosting = this.chaiTimer > 0;
    const max = (boosting ? MAX_SPEED * BOOST_SPEED_MULTIPLIER : MAX_SPEED) * (this.slowTimer > 0 ? 0.7 : 1);
    const cruise = throttle > 0.1 ? max : CRUISE;
    if (brake > 0.2) this.speed = damp(this.speed, 0, 6.5 * brake, dt);
    else this.speed = damp(this.speed, cruise, throttle > 0.1 ? 2.8 : 1.6, dt);
    if (!onStreet(this.x, this.z, 2.6)) this.speed = Math.min(this.speed, 5.2);

    const turn = this.steerVisual * TURN_RATE * (0.35 + this.speed / MAX_SPEED);
    this.heading = wrapAngle(this.heading - turn * dt);
    const forward = forwardFromHeading(this.heading);
    this.x += forward.x * this.speed * dt;
    this.z += forward.z * this.speed * dt;

    const resolved = collideBuildings(this.x, this.z, 0.72);
    if (resolved.hit) {
      this.x = resolved.x;
      this.z = resolved.z;
      this.speed *= 0.45;
      if (this.bumpCooldown <= 0) {
        this.balance.applyBump(1.25);
        this.bumpCooldown = 0.45;
        buzz(16);
      }
    } else {
      this.x = resolved.x;
      this.z = resolved.z;
    }

    this.bike.group.position.set(this.x, this.bike.group.position.y, this.z);
    this.bike.group.rotation.y = this.heading;
    this.bike.setLean(clamp(this.steerVisual * 0.42, -0.4, 0.4), dt);

    if (this.jumpTimer > 0) {
      const t = 1 - this.jumpTimer / JUMP_DURATION;
      this.bike.group.position.y = Math.sin(t * Math.PI) * 1.15;
    } else {
      this.bike.group.position.y = damp(this.bike.group.position.y, 0, 18, dt);
    }
  }

  private tickTimers(dt: number): void {
    this.jumpTimer = Math.max(0, this.jumpTimer - dt);
    this.slowTimer = Math.max(0, this.slowTimer - dt);
    this.chaiTimer = Math.max(0, this.chaiTimer - dt);
    this.lockTimer = Math.max(0, this.lockTimer - dt);
    this.lunchTimer = Math.max(0, this.lunchTimer - dt);
    this.invulnerableTimer = Math.max(0, this.invulnerableTimer - dt);
    this.hornCooldown = Math.max(0, this.hornCooldown - dt);
    this.bumpCooldown = Math.max(0, this.bumpCooldown - dt);
  }

  private tickLight(dt: number): void {
    this.lightTimer += dt;
    const cycle = this.lightTimer % 13.5;
    const next = cycle < 6 ? "red" : cycle < 7.4 ? "amber" : "green";
    if (next !== this.light) {
      this.light = next;
      if (next === "green" && this.sprintArmed && !this.sprintResolved) this.sprinting = true;
    }
    const near = dist2(this.x, this.z, RED_LIGHT.x, RED_LIGHT.z) < 16;
    if (near && this.light !== "green" && !this.sprintResolved) this.sprintArmed = true;
    if (this.sprintArmed && this.light === "red" && this.z < 38 && this.z > 30 && Math.abs(this.x - 42) < 6 && this.speed > 4) {
      this.scoring.resetCombo();
      this.balance.applyBump(0.8);
    }
  }

  private honk(): void {
    if (this.hornCooldown > 0) return;
    this.hornCooldown = 1.15;
    this.actors.honk(this.x, this.z, this.heading);
    beep();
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

  private collide(): void {
    const airborne = this.jumpTimer > 0;
    for (const hazard of this.actors.hazards) {
      if (hazard.consumed) continue;
      const dist = dist2(this.x, this.z, hazard.x, hazard.z);
      if (dist > hazard.radius + 0.7) continue;
      switch (hazard.kind) {
        case "pothole":
          if (airborne) break;
          hazard.consumed = true;
          hazard.group.visible = false;
          this.balance.applyPothole();
          buzz(20);
          break;
        case "puddle":
          if (airborne) break;
          hazard.consumed = true;
          this.balance.applyPuddle();
          this.slowTimer = 0.7;
          buzz(16);
          break;
        case "chai":
          hazard.consumed = true;
          hazard.group.visible = false;
          this.chaiCharge = 1;
          this.scoring.collectPickup();
          buzz(12);
          break;
        case "lock":
          hazard.consumed = true;
          hazard.group.visible = false;
          this.lockTimer = 6;
          this.scoring.collectPickup();
          buzz(12);
          break;
        case "lunch":
          hazard.consumed = true;
          hazard.group.visible = false;
          this.lunchTimer = 7;
          this.scoring.collectPickup();
          buzz(12);
          break;
        case "taxi":
        case "cart":
        case "cow":
        case "pedestrian":
          if (this.invulnerableTimer > 0 || hazard.yieldTimer > 0) break;
          if (this.bumpCooldown > 0) break;
          this.bumpCooldown = 0.7;
          this.speed *= 0.35;
          this.balance.applyBump(hazard.kind === "taxi" ? 1.7 : 1.15);
          this.scoring.resetCombo();
          buzz(22);
          if (hazard.kind === "taxi" && this.speed > 9 && this.balance.tiffinsRemaining <= 1) {
            this.endRun("A Kaali-Peeli taxi clipped the lunch run.");
            return;
          }
          break;
      }
    }
  }

  private checkDelivery(): void {
    const stop = DELIVERIES[this.activeIndex];
    if (!stop) return;
    if (dist2(this.x, this.z, stop.x, stop.z) > 5.4) return;
    this.delivered.add(stop.id);
    this.scoring.collectPickup();
    this.scoring.score += 220;
    this.activeIndex += 1;
    buzz([10, 20, 10]);
    if (this.activeIndex >= DELIVERIES.length) {
      this.world.setActiveDelivery(null);
      this.endRun("All four lunch dabbas reached their offices.");
      return;
    }
    this.world.setActiveDelivery(DELIVERIES[this.activeIndex]!.id);
  }

  private checkSprint(): void {
    if (!this.sprinting || this.sprintResolved) return;
    const playerThere = dist2(this.x, this.z, SPRINT_GATE.x, SPRINT_GATE.z) < 5.5;
    if (playerThere) {
      this.sprintResolved = true;
      this.sprinting = false;
      this.playerWonSprint = !this.actors.rivalDone;
      if (this.playerWonSprint) this.scoring.score += 400;
    } else if (this.actors.rivalDone) {
      this.sprintResolved = true;
      this.sprinting = false;
      this.playerWonSprint = false;
    }
  }

  private cameraRig(): { x: number; y: number; z: number; lookX: number; lookZ: number } {
    const portrait = this.camera.aspect < 0.85;
    const forward = forwardFromHeading(this.heading);
    const back = portrait ? 8.4 : 9.0;
    const height = portrait ? 5.15 : 5.6;
    return {
      x: this.x - forward.x * back,
      y: height + this.bike.group.position.y * 0.2,
      z: this.z - forward.z * back,
      lookX: this.x + forward.x * 8.5,
      lookZ: this.z + forward.z * 8.5,
    };
  }

  private snapCamera(): void {
    const rig = this.cameraRig();
    const clear = collideBuildings(rig.x, rig.z, 1.1);
    const camX = clear.hit ? this.x + (rig.x - this.x) * 0.38 : rig.x;
    const camZ = clear.hit ? this.z + (rig.z - this.z) * 0.38 : rig.z;
    this.camera.position.set(camX, clear.hit ? rig.y + 1.4 : rig.y, camZ);
    this.camera.lookAt(rig.lookX, 1.15, rig.lookZ);
  }

  private updateCamera(dt: number): void {
    const portrait = this.camera.aspect < 0.85;
    const boost = this.chaiTimer > 0 ? 1 : 0;
    const targetFov = (portrait ? 58 : 56) + boost * 4;
    this.camera.fov = damp(this.camera.fov, targetFov, 4, dt);
    this.camera.updateProjectionMatrix();
    const rig = this.cameraRig();
    const clear = collideBuildings(rig.x, rig.z, 1.1);
    const camX = clear.hit ? this.x + (rig.x - this.x) * 0.38 : rig.x;
    const camZ = clear.hit ? this.z + (rig.z - this.z) * 0.38 : rig.z;
    const camY = clear.hit ? rig.y + 1.4 : rig.y;
    this.camera.position.x = damp(this.camera.position.x, camX, 7.2, dt);
    this.camera.position.y = damp(this.camera.position.y, camY, 7.2, dt);
    this.camera.position.z = damp(this.camera.position.z, camZ, 7.2, dt);
    this.camera.lookAt(rig.lookX, 1.15, rig.lookZ);
    this.sun.position.set(this.x + 16, 28, this.z + 10);
    this.sun.target.position.set(this.x, 0, this.z);
    this.sun.target.updateMatrixWorld();
    if (!this.sun.target.parent) this.scene.add(this.sun.target);
  }

  private publishHud(): void {
    const stop = DELIVERIES[this.activeIndex];
    const objective = stop
      ? `${stop.name} · ${Math.round(dist2(this.x, this.z, stop.x, stop.z))}m`
      : "Lunch delivered";
    let sprintHint = "";
    if (this.sprintArmed && !this.sprintResolved) {
      if (this.light === "red") sprintHint = "RED LIGHT · wait, then sprint the rival";
      else if (this.light === "amber") sprintHint = "AMBER · get ready";
      else sprintHint = "GREEN · sprint to the far gate";
    } else if (this.sprintResolved) {
      sprintHint = this.playerWonSprint ? "You beat the rival off the light" : "Rival took the light";
    }
    drawMinimap(
      this.minimap,
      this.x,
      this.z,
      this.heading,
      stop?.id ?? null,
      this.delivered,
    );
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
      speed: this.speed,
      streetName: nearestStreetName(this.x, this.z),
      objective,
      deliveriesDone: this.delivered.size,
      deliveriesTotal: DELIVERIES.length,
      light: this.light,
      sprintHint,
      hornReady: this.hornCooldown <= 0,
    });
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

function beep(): void {
  try {
    const audio = new AudioContext();
    const osc = audio.createOscillator();
    const gain = audio.createGain();
    osc.type = "square";
    osc.frequency.value = 420;
    gain.gain.value = 0.04;
    osc.connect(gain);
    gain.connect(audio.destination);
    osc.start();
    osc.stop(audio.currentTime + 0.16);
    osc.onended = () => void audio.close();
  } catch {
    // Audio is optional.
  }
}
