import * as THREE from "three";
import { Palette } from "./constants";
import { matte, metal } from "./materials";

export class DabbawalaBike {
  readonly group = new THREE.Group();
  private readonly rider = new THREE.Group();
  private readonly frontWheel = new THREE.Group();
  private readonly rearWheel = new THREE.Group();
  private readonly tiffinStack = new THREE.Group();
  private readonly tiffinTiers: THREE.Group[] = [];
  private readonly falling: THREE.Object3D[] = [];
  private wheelAngle = 0;
  private lean = 0;

  constructor() {
    this.group.name = "dabbawala-bike";
    this.buildBicycle();
    this.buildRider();
    this.buildTiffins();
    this.group.add(this.rider);
  }

  spinWheels(speed: number, dt: number): void {
    this.wheelAngle += speed * dt * 1.8;
    this.frontWheel.rotation.x = this.wheelAngle;
    this.rearWheel.rotation.x = this.wheelAngle;
  }

  setLean(target: number, dt: number): void {
    this.lean += (target - this.lean) * (1 - Math.exp(-10 * dt));
    this.group.rotation.z = this.lean;
    this.rider.rotation.z = this.lean * 0.35;
    this.rider.rotation.y = -this.lean * 0.25;
  }

  applyWobble(tilt: number, tiffinsRemaining: number): void {
    this.tiffinStack.rotation.z = tilt * 0.35;
    this.tiffinTiers.forEach((tier, index) => {
      const visible = index < tiffinsRemaining;
      tier.visible = visible;
      const heightFactor = (index + 1) / Math.max(this.tiffinTiers.length, 1);
      tier.rotation.z = tilt * (0.45 + heightFactor * 0.9);
      tier.position.x = tilt * heightFactor * 0.18;
    });
  }

  dropTopTiffin(): void {
    const top = [...this.tiffinTiers].reverse().find((tier) => tier.visible);
    if (!top) return;
    const falling = top.clone(true);
    falling.visible = true;
    falling.position.copy(top.getWorldPosition(new THREE.Vector3()));
    this.group.parent?.add(falling);
    falling.userData.life = 0.5;
    falling.userData.spin = this.tiffinStack.rotation.z >= 0 ? 1 : -1;
    this.falling.push(falling);
    top.visible = false;
  }

  updateFalling(dt: number): void {
    for (let i = this.falling.length - 1; i >= 0; i -= 1) {
      const node = this.falling[i]!;
      node.userData.life -= dt;
      node.position.y -= 3.2 * dt;
      node.position.x += node.userData.spin * 1.6 * dt;
      node.position.z += 2.4 * dt;
      node.rotation.x += 2.4 * dt;
      node.rotation.z += node.userData.spin * 2.8 * dt;
      node.traverse((child) => {
        const mesh = child as THREE.Mesh;
        if (mesh.material && "opacity" in mesh.material) {
          const material = mesh.material as THREE.MeshStandardMaterial;
          material.transparent = true;
          material.opacity = Math.max(0, node.userData.life / 0.5);
        }
      });
      if (node.userData.life <= 0) {
        node.parent?.remove(node);
        this.falling.splice(i, 1);
      }
    }
  }

  private buildBicycle(): void {
    this.rearWheel.add(this.makeWheel());
    this.rearWheel.position.set(0, 0.38, 0.62);
    this.group.add(this.rearWheel);

    this.frontWheel.add(this.makeWheel());
    this.frontWheel.position.set(0, 0.38, -0.62);
    this.group.add(this.frontWheel);

    this.addTube(new THREE.Vector3(0, 0.42, 0.58), new THREE.Vector3(0, 0.92, 0.22), 0.035);
    this.addTube(new THREE.Vector3(0, 0.92, 0.22), new THREE.Vector3(0, 0.58, -0.18), 0.035);
    this.addTube(new THREE.Vector3(0, 0.58, -0.18), new THREE.Vector3(0, 0.42, -0.58), 0.032);
    this.addTube(new THREE.Vector3(0, 0.42, 0.58), new THREE.Vector3(0, 0.5, -0.08), 0.03);
    this.addTube(new THREE.Vector3(0, 0.92, 0.22), new THREE.Vector3(0, 1.02, -0.42), 0.028);

    const seatPost = new THREE.Mesh(new THREE.CylinderGeometry(0.025, 0.025, 0.22, 8), metal(Palette.steelLid));
    seatPost.position.set(0, 0.98, 0.24);
    this.group.add(seatPost);

    const seat = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.06, 0.3), matte(0x2a241c));
    seat.position.set(0, 1.1, 0.26);
    this.group.add(seat);

    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.022, 0.18, 8), metal(Palette.steel));
    stem.position.set(0, 1.08, -0.46);
    this.group.add(stem);

    const bars = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.022, 0.56, 8), metal(Palette.steel));
    bars.rotation.z = Math.PI / 2;
    bars.position.set(0, 1.16, -0.5);
    this.group.add(bars);

    const grip = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.1, 8), matte(0x2a241c));
    grip.rotation.z = Math.PI / 2;
    grip.position.set(-0.28, 1.16, -0.5);
    this.group.add(grip);
    const gripR = grip.clone();
    gripR.position.x = 0.28;
    this.group.add(gripR);

    this.buildWoodenRack();
  }

  private buildWoodenRack(): void {
    const rack = new THREE.Group();
    rack.position.set(0, 0.8, 0.54);
    for (let i = 0; i < 5; i += 1) {
      const slat = new THREE.Mesh(new THREE.BoxGeometry(0.44, 0.025, 0.07), matte(Palette.wood));
      slat.position.set(0, 0, -0.16 + i * 0.08);
      rack.add(slat);
    }
    const rail = new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.05, 0.42), matte(Palette.wood));
    rail.position.set(-0.2, 0.02, 0);
    rack.add(rail);
    const railR = rail.clone();
    railR.position.x = 0.2;
    rack.add(railR);
    this.group.add(rack);
  }

  private buildRider(): void {
    const hips = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.16, 0.2), matte(Palette.pajama));
    hips.position.set(0, 1.18, 0.16);
    this.rider.add(hips);

    const torso = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.46, 0.22), matte(Palette.kurta));
    torso.position.set(0, 1.42, 0.1);
    this.rider.add(torso);

    const collar = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.06, 0.12), matte(Palette.kurta));
    collar.position.set(0, 1.64, 0.08);
    this.rider.add(collar);

    const head = new THREE.Mesh(new THREE.SphereGeometry(0.13, 12, 10), matte(Palette.skin));
    head.position.set(0, 1.74, 0.06);
    this.rider.add(head);

    const cap = new THREE.Mesh(new THREE.CylinderGeometry(0.145, 0.145, 0.055, 12), matte(Palette.gandhiCap));
    cap.position.set(0, 1.86, 0.06);
    this.rider.add(cap);
    const capTop = new THREE.Mesh(new THREE.SphereGeometry(0.12, 12, 8), matte(Palette.gandhiCap));
    capTop.scale.set(1, 0.45, 1);
    capTop.position.set(0, 1.88, 0.06);
    this.rider.add(capTop);

    const arm = new THREE.Mesh(new THREE.CapsuleGeometry(0.04, 0.34, 4, 8), matte(Palette.kurta));
    arm.position.set(-0.2, 1.36, -0.16);
    arm.rotation.x = 0.85;
    this.rider.add(arm);
    const armR = arm.clone();
    armR.position.x = 0.2;
    this.rider.add(armR);

    const leg = new THREE.Mesh(new THREE.CapsuleGeometry(0.045, 0.34, 4, 8), matte(Palette.pajama));
    leg.position.set(-0.1, 0.92, 0.1);
    leg.rotation.x = 0.55;
    this.rider.add(leg);
    const legR = leg.clone();
    legR.position.x = 0.1;
    this.rider.add(legR);
  }

  private buildTiffins(): void {
    this.tiffinStack.position.set(0, 0.84, 0.54);
    this.group.add(this.tiffinStack);
    for (let index = 0; index < 4; index += 1) {
      const tier = new THREE.Group();
      const body = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.2, 0.18, 16), metal(Palette.steel, 0.22));
      const lid = new THREE.Mesh(new THREE.CylinderGeometry(0.215, 0.215, 0.04, 16), metal(Palette.steelLid, 0.28));
      lid.position.y = 0.1;
      const seam = new THREE.Mesh(new THREE.TorusGeometry(0.202, 0.014, 8, 18), metal(Palette.steelSeam, 0.4));
      seam.rotation.x = Math.PI / 2;
      seam.position.y = 0.01;
      const clasp = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.09, 0.03), metal(Palette.steelLid));
      clasp.position.set(0.2, 0.02, 0);
      const claspBack = clasp.clone();
      claspBack.position.x = -0.2;
      tier.add(body, lid, seam, clasp, claspBack);
      if (index === 3) {
        const handle = new THREE.Mesh(new THREE.TorusGeometry(0.055, 0.012, 8, 16), metal(Palette.steel));
        handle.position.y = 0.13;
        handle.rotation.x = Math.PI / 2;
        tier.add(handle);
      }
      tier.position.y = index * 0.24;
      this.tiffinStack.add(tier);
      this.tiffinTiers.push(tier);
    }
  }

  private makeWheel(): THREE.Group {
    const root = new THREE.Group();
    const tire = new THREE.Mesh(new THREE.TorusGeometry(0.34, 0.045, 8, 20), matte(0x121212));
    tire.rotation.y = Math.PI / 2;
    root.add(tire);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(0.3, 0.012, 8, 20), metal(Palette.steel));
    rim.rotation.y = Math.PI / 2;
    root.add(rim);
    const hub = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.08, 10), metal(Palette.steel));
    hub.rotation.z = Math.PI / 2;
    root.add(hub);
    for (let spokeIndex = 0; spokeIndex < 8; spokeIndex += 1) {
      const spoke = new THREE.Mesh(new THREE.BoxGeometry(0.012, 0.58, 0.012), metal(Palette.steelLid));
      spoke.rotation.z = spokeIndex * (Math.PI / 8);
      root.add(spoke);
    }
    return root;
  }

  private addTube(from: THREE.Vector3, to: THREE.Vector3, radius: number): void {
    const direction = new THREE.Vector3().subVectors(to, from);
    const length = direction.length();
    const tube = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, length, 8), matte(Palette.bikeFrame));
    tube.position.copy(from).add(to).multiplyScalar(0.5);
    tube.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), direction.clone().normalize());
    this.group.add(tube);
  }
}
