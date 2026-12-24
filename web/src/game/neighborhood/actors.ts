import * as THREE from "three";
import { DabbawalaBike } from "../bike";
import { Palette } from "../constants";
import { matte } from "../materials";
import { MumbaiObstacle } from "../obstacles";
import { dist2, forwardFromHeading, headingToward, wrapAngle } from "./layout";

export type ActorKind = "taxi" | "pedestrian" | "cow" | "cart" | "pothole" | "puddle" | "chai" | "lock" | "lunch";

export interface HazardActor {
  kind: ActorKind;
  group: THREE.Group;
  x: number;
  z: number;
  heading: number;
  speed: number;
  radius: number;
  consumed: boolean;
  yieldTimer: number;
  path: { x: number; z: number }[];
  pathIndex: number;
  homeX: number;
  homeZ: number;
}

export class NeighborhoodActors {
  readonly group = new THREE.Group();
  readonly hazards: HazardActor[] = [];
  readonly rival = new DabbawalaBike();
  rivalX = 45.4;
  rivalZ = 47.2;
  rivalHeading = 0;
  rivalSpeed = 0;
  rivalDone = false;

  constructor() {
    this.rival.group.scale.setScalar(1.12);
    this.rival.group.traverse((child) => {
      const mesh = child as THREE.Mesh;
      if (mesh.isMesh && mesh.material && "color" in mesh.material) {
        const material = mesh.material as THREE.MeshStandardMaterial;
        if (material.color.getHex() === Palette.kurta) material.color.setHex(0xf2a03a);
      }
    });
    this.group.add(this.rival.group);

    this.spawnTaxi(
      [
        { x: 0, z: 28 },
        { x: 0, z: 84 },
        { x: 42, z: 84 },
        { x: 42, z: 28 },
      ],
      7.2,
    );
    this.spawnTaxi(
      [
        { x: 84, z: 76 },
        { x: 84, z: 0 },
        { x: 42, z: 0 },
        { x: 42, z: 76 },
      ],
      6.4,
    );
    this.spawnTaxi(
      [
        { x: 10, z: 42 },
        { x: 74, z: 42 },
        { x: 74, z: 84 },
        { x: 10, z: 84 },
      ],
      6.8,
    );

    this.spawnWalker("pedestrian", 6.6, 18, 6.6, 34, 1.5);
    this.spawnWalker("pedestrian", 35.4, 50, 35.4, 70, 1.35);
    this.spawnWalker("pedestrian", 90.6, 20, 90.6, 38, 1.45);
    this.spawnWalker("cow", 21, 21, 21, 21, 0);
    this.spawnStatic("cart", 48.6, 28, 1.15);
    this.spawnStatic("cart", -3.4, 60, 1.15);
    this.spawnStatic("pothole", 42, 30, 0.7);
    this.spawnStatic("pothole", 0, 55, 0.7);
    this.spawnStatic("pothole", 70, 42, 0.7);
    this.spawnStatic("puddle", 84, 24, 0.9);
    this.spawnStatic("puddle", 18, 0, 0.9);
    this.spawnStatic("chai", 42, 22, 0.7);
    this.spawnStatic("chai", 84, 60, 0.7);
    this.spawnStatic("lock", 0, 42, 0.7);
    this.spawnStatic("lunch", 63, 63, 0.7);
  }

  reset(): void {
    this.rivalX = 45.4;
    this.rivalZ = 47.2;
    this.rivalHeading = 0;
    this.rivalSpeed = 0;
    this.rivalDone = false;
    for (const hazard of this.hazards) {
      hazard.consumed = false;
      hazard.yieldTimer = 0;
      hazard.x = hazard.homeX;
      hazard.z = hazard.homeZ;
      hazard.pathIndex = 0;
      hazard.group.visible = true;
      hazard.group.scale.setScalar(1);
    }
    this.syncMeshes();
  }

  honk(fromX: number, fromZ: number, heading: number): number {
    const forward = forwardFromHeading(heading);
    let nudged = 0;
    for (const hazard of this.hazards) {
      if (hazard.consumed) continue;
      if (hazard.kind !== "taxi" && hazard.kind !== "pedestrian" && hazard.kind !== "cow" && hazard.kind !== "cart") continue;
      const dx = hazard.x - fromX;
      const dz = hazard.z - fromZ;
      const dist = Math.hypot(dx, dz);
      if (dist > 11 || dist < 0.2) continue;
      const ahead = (dx * forward.x + dz * forward.z) / dist;
      if (ahead < 0.15) continue;
      hazard.yieldTimer = hazard.kind === "cow" ? 3.4 : 2.4;
      nudged += 1;
      if (hazard.kind === "cow" || hazard.kind === "pedestrian") {
        hazard.x += -forward.z * 2.4;
        hazard.z += forward.x * 2.4;
      }
    }
    return nudged;
  }

  update(dt: number, time: number, light: "red" | "amber" | "green", sprinting: boolean): void {
    for (const hazard of this.hazards) {
      if (hazard.consumed) continue;
      hazard.yieldTimer = Math.max(0, hazard.yieldTimer - dt);
      if (hazard.kind === "taxi") this.driveTaxi(hazard, dt, light);
      if (hazard.kind === "pedestrian") this.walkPed(hazard, dt);
      if (hazard.kind === "cow") this.idleCow(hazard, time);
      if (hazard.kind === "chai" || hazard.kind === "lock" || hazard.kind === "lunch") {
        hazard.group.position.y = 0.55 + Math.sin(time * 4 + hazard.x) * 0.08;
        hazard.group.rotation.y = time * 1.6;
      }
    }
    this.updateRival(dt, light, sprinting);
    this.syncMeshes();
  }

  private updateRival(dt: number, light: "red" | "amber" | "green", sprinting: boolean): void {
    if (this.rivalDone) {
      this.rivalSpeed = 0;
      return;
    }
    if (!sprinting || light !== "green") {
      this.rivalSpeed = Math.max(0, this.rivalSpeed - 10 * dt);
      this.rivalHeading = 0;
    } else {
      const target = headingToward(this.rivalX, this.rivalZ, 42, 16);
      this.rivalHeading += wrapAngle(target - this.rivalHeading) * Math.min(1, 6 * dt);
      this.rivalSpeed = Math.min(11.5, this.rivalSpeed + 9 * dt);
      const forward = forwardFromHeading(this.rivalHeading);
      this.rivalX += forward.x * this.rivalSpeed * dt;
      this.rivalZ += forward.z * this.rivalSpeed * dt;
      if (this.rivalZ <= 18.5 && Math.abs(this.rivalX - 42) < 6) this.rivalDone = true;
    }
    this.rival.spinWheels(this.rivalSpeed, dt);
    this.rival.setLean(0, dt);
  }

  private driveTaxi(hazard: HazardActor, dt: number, light: "red" | "amber" | "green"): void {
    const target = hazard.path[hazard.pathIndex]!;
    const dist = dist2(hazard.x, hazard.z, target.x, target.z);
    if (dist < 1.4) hazard.pathIndex = (hazard.pathIndex + 1) % hazard.path.length;
    const next = hazard.path[hazard.pathIndex]!;
    const desired = headingToward(hazard.x, hazard.z, next.x, next.z);
    hazard.heading += wrapAngle(desired - hazard.heading) * Math.min(1, 4.5 * dt);
    const nearLight = dist2(hazard.x, hazard.z, 42, 42) < 11 && light !== "green";
    const cruise = hazard.yieldTimer > 0 || nearLight ? 1.4 : hazard.speed;
    const forward = forwardFromHeading(hazard.heading);
    hazard.x += forward.x * cruise * dt;
    hazard.z += forward.z * cruise * dt;
  }

  private walkPed(hazard: HazardActor, dt: number): void {
    const target = hazard.path[hazard.pathIndex]!;
    if (dist2(hazard.x, hazard.z, target.x, target.z) < 0.6) {
      hazard.pathIndex = (hazard.pathIndex + 1) % hazard.path.length;
    }
    const next = hazard.path[hazard.pathIndex]!;
    hazard.heading = headingToward(hazard.x, hazard.z, next.x, next.z);
    const pace = hazard.yieldTimer > 0 ? 0.2 : hazard.speed;
    const forward = forwardFromHeading(hazard.heading);
    hazard.x += forward.x * pace * dt;
    hazard.z += forward.z * pace * dt;
  }

  private idleCow(hazard: HazardActor, time: number): void {
    if (hazard.yieldTimer <= 0) {
      hazard.x = hazard.homeX + Math.sin(time * 0.4) * 0.35;
      hazard.z = hazard.homeZ + Math.cos(time * 0.35) * 0.25;
    }
    hazard.group.rotation.y = Math.sin(time * 0.6) * 0.2;
  }

  private syncMeshes(): void {
    this.rival.group.position.set(this.rivalX, 0, this.rivalZ);
    this.rival.group.rotation.y = this.rivalHeading;
    for (const hazard of this.hazards) {
      hazard.group.position.x = hazard.x;
      hazard.group.position.z = hazard.z;
      if (hazard.kind === "taxi" || hazard.kind === "pedestrian" || hazard.kind === "cart") {
        hazard.group.rotation.y = hazard.heading;
      }
    }
  }

  private spawnTaxi(path: { x: number; z: number }[], speed: number): void {
    const taxi = new MumbaiObstacle("kaaliPeeliTaxi", 1);
    const start = path[0]!;
    this.hazards.push({
      kind: "taxi",
      group: taxi.group,
      x: start.x,
      z: start.z,
      heading: 0,
      speed,
      radius: 1.35,
      consumed: false,
      yieldTimer: 0,
      path,
      pathIndex: 1,
      homeX: start.x,
      homeZ: start.z,
    });
    this.group.add(taxi.group);
  }

  private spawnWalker(kind: "pedestrian" | "cow", x: number, z: number, x2: number, z2: number, speed: number): void {
    const group = kind === "cow" ? makeCow() : makePedestrian();
    this.hazards.push({
      kind,
      group,
      x,
      z,
      heading: 0,
      speed,
      radius: kind === "cow" ? 1.05 : 0.55,
      consumed: false,
      yieldTimer: 0,
      path: [
        { x, z },
        { x: x2, z: z2 },
      ],
      pathIndex: 1,
      homeX: x,
      homeZ: z,
    });
    this.group.add(group);
  }

  private spawnStatic(kind: "cart" | "pothole" | "puddle" | "chai" | "lock" | "lunch", x: number, z: number, radius: number): void {
    let group: THREE.Group;
    if (kind === "cart") group = new MumbaiObstacle("streetHandcart", 1).group;
    else if (kind === "pothole") group = new MumbaiObstacle("pothole", 1).group;
    else if (kind === "puddle") group = new MumbaiObstacle("monsoonPuddle", 1).group;
    else if (kind === "chai") group = new MumbaiObstacle("cuttingChai", 1).group;
    else if (kind === "lock") group = new MumbaiObstacle("steelDabbaLock", 1).group;
    else group = new MumbaiObstacle("lunchRush", 1).group;
    this.hazards.push({
      kind,
      group,
      x,
      z,
      heading: 0,
      speed: 0,
      radius,
      consumed: false,
      yieldTimer: 0,
      path: [],
      pathIndex: 0,
      homeX: x,
      homeZ: z,
    });
    this.group.add(group);
  }
}

function makePedestrian(): THREE.Group {
  const root = new THREE.Group();
  const body = new THREE.Mesh(new THREE.CapsuleGeometry(0.16, 0.55, 4, 8), matte(pickCloth()));
  body.position.y = 0.7;
  const head = new THREE.Mesh(new THREE.SphereGeometry(0.13, 10, 8), matte(Palette.skin));
  head.position.y = 1.22;
  root.add(body, head);
  return root;
}

function makeCow(): THREE.Group {
  const root = new THREE.Group();
  const body = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.55, 1.35), matte(0xf4efe4));
  body.position.y = 0.72;
  const hump = new THREE.Mesh(new THREE.SphereGeometry(0.22, 10, 8), matte(0xe8dcc4));
  hump.position.set(0, 1.05, 0.18);
  const head = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.28, 0.38), matte(0xf4efe4));
  head.position.set(0, 0.82, -0.78);
  const hornL = new THREE.Mesh(new THREE.ConeGeometry(0.04, 0.22, 6), matte(0xd9c7a4));
  hornL.position.set(-0.12, 1.02, -0.78);
  const hornR = hornL.clone();
  hornR.position.x = 0.12;
  root.add(body, hump, head, hornL, hornR);
  return root;
}

function pickCloth(): number {
  const colors = [0xe23b3b, 0x3d8bff, 0x2fcb6a, 0xf59e2d, 0xf4b6c8];
  return colors[Math.floor(Math.random() * colors.length)]!;
}
