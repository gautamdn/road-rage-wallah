import * as THREE from "three";

export class SpeedEffects {
  readonly group = new THREE.Group();
  private readonly streaks: THREE.Mesh[] = [];
  private readonly dust: THREE.Points;
  private dustLife = 0;

  constructor() {
    const streakMat = new THREE.MeshBasicMaterial({
      color: 0xfff4d8,
      transparent: true,
      opacity: 0.0,
      depthWrite: false,
    });
    for (let i = 0; i < 18; i += 1) {
      const streak = new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.03, 1.8), streakMat.clone());
      streak.position.set((Math.random() - 0.5) * 10, 0.4 + Math.random() * 3.2, -8 - Math.random() * 30);
      this.group.add(streak);
      this.streaks.push(streak);
    }

    const count = 40;
    const positions = new Float32Array(count * 3);
    for (let i = 0; i < count; i += 1) {
      positions[i * 3] = (Math.random() - 0.5) * 0.6;
      positions[i * 3 + 1] = Math.random() * 0.3;
      positions[i * 3 + 2] = 0.6 + Math.random() * 0.8;
    }
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute("position", new THREE.BufferAttribute(positions, 3));
    this.dust = new THREE.Points(
      geometry,
      new THREE.PointsMaterial({ color: 0xd9c7a4, size: 0.08, transparent: true, opacity: 0.45, depthWrite: false }),
    );
    this.group.add(this.dust);
  }

  update(dt: number, speed: number, boosting: boolean, bikeX: number): void {
    const intensity = Math.min(1, Math.max(0, (speed - 13) / 14) + (boosting ? 0.45 : 0));
    for (const streak of this.streaks) {
      streak.position.z += speed * dt * 1.35;
      if (streak.position.z > 8) {
        streak.position.set((Math.random() - 0.5) * 10, 0.4 + Math.random() * 3.2, -18 - Math.random() * 24);
      }
      (streak.material as THREE.MeshBasicMaterial).opacity = intensity * 0.38;
      streak.scale.z = 0.6 + intensity * 1.8;
    }
    this.dust.position.x = bikeX;
    this.dustLife += dt * speed;
    const positions = this.dust.geometry.getAttribute("position") as THREE.BufferAttribute;
    for (let i = 0; i < positions.count; i += 1) {
      let z = positions.getZ(i) + speed * dt * 0.35;
      if (z > 2.2) z = 0.4;
      positions.setZ(i, z);
      positions.setY(i, 0.05 + ((this.dustLife * 0.2 + i) % 1) * 0.25);
    }
    positions.needsUpdate = true;
    (this.dust.material as THREE.PointsMaterial).opacity = 0.18 + intensity * 0.4;
  }
}
