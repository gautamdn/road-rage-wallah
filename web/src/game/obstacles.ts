import * as THREE from "three";
import { clampLane, hitDepth, type PickupKind, Palette } from "./constants";
import { glass, glow, matte, metal } from "./materials";
import { taxiPlateTexture, taxiTopperTexture } from "./textures";

export class MumbaiObstacle {
  readonly group = new THREE.Group();
  readonly kind: PickupKind;
  readonly lane: number;
  readonly hitDepth: number;
  consumed = false;
  private didSplash = false;
  private splash?: THREE.Points;

  constructor(kind: PickupKind, lane: number) {
    this.kind = kind;
    this.lane = clampLane(lane);
    this.hitDepth = hitDepth(kind);
    this.group.name = kind;
    this.build();
  }

  get position(): THREE.Vector3 {
    return this.group.position;
  }

  collect(): void {
    this.consumed = true;
    this.group.userData.collecting = 0.18;
  }

  splashIfNeeded(scene: THREE.Scene): void {
    if (this.kind !== "monsoonPuddle" || this.didSplash) return;
    this.didSplash = true;
    const count = 28;
    const positions = new Float32Array(count * 3);
    const velocities: THREE.Vector3[] = [];
    for (let i = 0; i < count; i += 1) {
      positions[i * 3] = (Math.random() - 0.5) * 0.5;
      positions[i * 3 + 1] = 0.05;
      positions[i * 3 + 2] = (Math.random() - 0.5) * 0.5;
      velocities.push(new THREE.Vector3((Math.random() - 0.5) * 2.2, 1.4 + Math.random() * 1.4, (Math.random() - 0.5) * 2.2));
    }
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute("position", new THREE.BufferAttribute(positions, 3));
    const material = new THREE.PointsMaterial({
      color: 0xb9e4ff,
      size: 0.08,
      transparent: true,
      opacity: 0.9,
      depthWrite: false,
    });
    this.splash = new THREE.Points(geometry, material);
    this.splash.userData.life = 0.45;
    this.splash.userData.velocities = velocities;
    this.group.add(this.splash);
    void scene;
  }

  tickSway(time: number, dt: number): void {
    if (this.group.userData.collecting != null) {
      this.group.userData.collecting -= dt;
      const t = Math.max(this.group.userData.collecting, 0) / 0.18;
      this.group.scale.setScalar(1 + (1 - t) * 0.35);
      this.group.traverse((child) => {
        const mesh = child as THREE.Mesh;
        const material = mesh.material as THREE.Material | undefined;
        if (material && "opacity" in material) {
          material.transparent = true;
          (material as THREE.MeshStandardMaterial).opacity = t;
        }
      });
    }
    switch (this.kind) {
      case "cuttingChai":
      case "steelDabbaLock":
      case "lunchRush":
        this.group.position.y = 0.55 + Math.sin(time * 4 + this.lane) * 0.08;
        this.group.rotation.y = time * 1.6;
        break;
      case "streetHandcart":
        this.group.rotation.z = Math.sin(time * 3) * 0.03;
        break;
      default:
        break;
    }
    if (this.splash) {
      this.splash.userData.life -= dt;
      const positions = this.splash.geometry.getAttribute("position") as THREE.BufferAttribute;
      const velocities = this.splash.userData.velocities as THREE.Vector3[];
      for (let i = 0; i < velocities.length; i += 1) {
        const v = velocities[i]!;
        v.y -= 3.2 * dt;
        positions.setXYZ(i, positions.getX(i) + v.x * dt, positions.getY(i) + v.y * dt, positions.getZ(i) + v.z * dt);
      }
      positions.needsUpdate = true;
      (this.splash.material as THREE.PointsMaterial).opacity = Math.max(0, this.splash.userData.life / 0.45);
      if (this.splash.userData.life <= 0) {
        this.group.remove(this.splash);
        this.splash = undefined;
      }
    }
  }

  private build(): void {
    switch (this.kind) {
      case "pothole":
        this.buildPothole();
        break;
      case "monsoonPuddle":
        this.buildPuddle();
        break;
      case "kaaliPeeliTaxi":
        this.buildTaxi();
        break;
      case "streetHandcart":
        this.buildHandcart();
        break;
      case "cuttingChai":
        this.buildChai();
        break;
      case "steelDabbaLock":
        this.buildLock();
        break;
      case "lunchRush":
        this.buildLunch();
        break;
    }
  }

  private buildPothole(): void {
    const hole = new THREE.Mesh(new THREE.CylinderGeometry(0.55, 0.55, 0.04, 18), matte(Palette.pothole));
    hole.position.y = 0.01;
    const rim = new THREE.Mesh(new THREE.TorusGeometry(0.56, 0.04, 8, 20), matte(0x383838));
    rim.rotation.x = Math.PI / 2;
    rim.position.y = 0.03;
    this.group.add(hole, rim);
  }

  private buildPuddle(): void {
    const puddle = new THREE.Mesh(
      new THREE.CylinderGeometry(0.78, 0.78, 0.025, 22),
      new THREE.MeshPhysicalMaterial({
        color: Palette.puddle,
        metalness: 0.85,
        roughness: 0.08,
        transparent: true,
        opacity: 0.78,
      }),
    );
    puddle.position.y = 0.02;
    const highlight = new THREE.Mesh(
      new THREE.CylinderGeometry(0.28, 0.28, 0.01, 16),
      new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.35 }),
    );
    highlight.position.set(-0.16, 0.04, -0.1);
    this.group.add(puddle, highlight);
  }

  private buildTaxi(): void {
    const body = new THREE.Mesh(new THREE.BoxGeometry(1.38, 0.52, 2.35), matte(Palette.taxiBlack));
    body.position.y = 0.48;
    const cabin = new THREE.Mesh(new THREE.BoxGeometry(1.24, 0.5, 1.18), matte(Palette.taxiYellow));
    cabin.position.set(0, 0.96, -0.08);
    const stripe = new THREE.Mesh(new THREE.BoxGeometry(1.4, 0.16, 2.36), matte(Palette.taxiYellow));
    stripe.position.y = 0.54;
    const windshield = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.32, 0.06), glass(0x8ed4f5, 0.7));
    windshield.position.set(0, 0.98, -0.66);
    const topper = new THREE.Mesh(new THREE.BoxGeometry(0.62, 0.18, 0.28), glow(Palette.taxiYellow, 0.55));
    topper.position.set(0, 1.3, -0.05);
    const label = new THREE.Mesh(
      new THREE.PlaneGeometry(0.54, 0.14),
      new THREE.MeshBasicMaterial({ map: taxiTopperTexture() }),
    );
    label.position.set(0, 1.3, 0.1);
    const plate = new THREE.Mesh(
      new THREE.PlaneGeometry(0.46, 0.18),
      new THREE.MeshBasicMaterial({ map: taxiPlateTexture() }),
    );
    plate.position.set(0, 0.34, 1.19);
    this.group.add(body, cabin, stripe, windshield, topper, label, plate);
    this.addLamp(-0.42, 0.46, -1.16, 0xfff4c2);
    this.addLamp(0.42, 0.46, -1.16, 0xfff4c2);
    this.addLamp(-0.42, 0.46, 1.16, 0xe23b3b);
    this.addLamp(0.42, 0.46, 1.16, 0xe23b3b);
    this.addWheel(-0.64, 0.72);
    this.addWheel(0.64, 0.72);
    this.addWheel(-0.64, -0.72);
    this.addWheel(0.64, -0.72);
  }

  private buildHandcart(): void {
    const bed = new THREE.Mesh(new THREE.BoxGeometry(1.25, 0.1, 1.65), matte(Palette.wood));
    bed.position.y = 0.52;
    this.group.add(bed);
    for (let i = 0; i < 4; i += 1) {
      const slat = new THREE.Mesh(new THREE.BoxGeometry(1.22, 0.03, 0.08), matte(0x6e4520));
      slat.position.set(0, 0.58, -0.6 + i * 0.38);
      this.group.add(slat);
    }
    const produce: [number, number, number, number][] = [
      [0xe23b3b, -0.28, 0.78, -0.2],
      [0xf2c230, 0.18, 0.8, -0.05],
      [0x3cb54a, -0.05, 0.86, 0.22],
      [0xf08a2a, 0.3, 0.76, 0.28],
      [0xc43b8a, -0.32, 0.74, 0.3],
      [0x7bc043, 0.02, 0.92, 0.02],
    ];
    for (const item of produce) {
      const fruit = new THREE.Mesh(new THREE.SphereGeometry(0.13, 10, 8), matte(item[0]));
      fruit.position.set(item[1], item[2], item[3]);
      this.group.add(fruit);
    }
    const handle = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.08, 0.95), matte(Palette.wood));
    handle.position.set(0, 0.78, 1.08);
    this.group.add(handle);
    this.addWheel(-0.58, 0.42, 0.3);
    this.addWheel(0.58, 0.42, 0.3);
  }

  private buildChai(): void {
    const glassCup = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.14, 0.34, 14), glass(0xffffff, 0.4));
    const tea = new THREE.Mesh(new THREE.CylinderGeometry(0.13, 0.12, 0.18, 14), glow(Palette.chai, 0.7));
    tea.position.y = -0.04;
    const halo = new THREE.Mesh(new THREE.TorusGeometry(0.28, 0.025, 8, 18), glow(Palette.chaiGlow, 1.1));
    halo.rotation.x = Math.PI / 2;
    halo.position.y = 0.02;
    this.group.add(glassCup, tea, halo);
    for (let i = 0; i < 5; i += 1) {
      const spark = new THREE.Mesh(new THREE.SphereGeometry(0.035, 8, 6), glow(Palette.chaiGlow, 1.2));
      const angle = i * ((Math.PI * 2) / 5);
      spark.position.set(Math.cos(angle) * 0.26, 0.18, Math.sin(angle) * 0.26);
      this.group.add(spark);
    }
  }

  private buildLock(): void {
    const dabba = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, 0.16, 16), metal(Palette.steel));
    const halo = new THREE.Mesh(new THREE.TorusGeometry(0.3, 0.03, 8, 18), glow(Palette.lock, 1));
    halo.rotation.x = Math.PI / 2;
    const shackle = new THREE.Mesh(new THREE.TorusGeometry(0.12, 0.03, 8, 16), metal(Palette.steelLid));
    shackle.position.y = 0.18;
    const body = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.16, 0.1), glow(Palette.lock, 0.8));
    body.position.set(0, 0.08, 0.16);
    this.group.add(dabba, halo, shackle, body);
  }

  private buildLunch(): void {
    const badge = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.1, 18), glow(Palette.lunch, 0.9));
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.34, 0.03, 8, 18), glow(Palette.saffron, 1));
    ring.rotation.x = Math.PI / 2;
    const dabba = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, 0.16, 14), metal(Palette.steel));
    dabba.position.y = 0.12;
    this.group.add(badge, ring, dabba);
  }

  private addWheel(x: number, z: number, radius = 0.22): void {
    const wheel = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, 0.12, 12), matte(0x141414));
    wheel.rotation.z = Math.PI / 2;
    wheel.position.set(x, radius, z);
    const hub = new THREE.Mesh(new THREE.CylinderGeometry(radius * 0.35, radius * 0.35, 0.13, 10), metal(Palette.steelLid));
    hub.rotation.z = Math.PI / 2;
    hub.position.set(x, radius, z);
    this.group.add(wheel, hub);
  }

  private addLamp(x: number, y: number, z: number, color: number): void {
    const lamp = new THREE.Mesh(new THREE.SphereGeometry(0.08, 8, 6), glow(color, 1.1));
    lamp.position.set(x, y, z);
    this.group.add(lamp);
  }
}
