import * as THREE from "three";
import { Palette, pick, randRange, SEGMENT_COUNT, SEGMENT_LENGTH } from "./constants";
import { glow, matte } from "./materials";
import { nextShopName, shopTexture } from "./textures";

export class MumbaiWorld {
  readonly segments: THREE.Group[] = [];
  readonly clouds: THREE.Group[] = [];
  private shopCursor = 0;

  populate(scene: THREE.Scene): void {
    this.segments.length = 0;
    this.shopCursor = 0;
    for (let index = 0; index < SEGMENT_COUNT; index += 1) {
      const segment = this.makeSegment(index);
      segment.position.z = index * -SEGMENT_LENGTH + 8;
      scene.add(segment);
      this.segments.push(segment);
    }
    this.populateClouds(scene);
  }

  scroll(dz: number, recycleZ: number, time: number): void {
    const span = this.segments.length * SEGMENT_LENGTH;
    for (const segment of this.segments) {
      segment.position.z += dz;
      this.swayPalms(segment, time);
      if (segment.position.z > recycleZ) {
        segment.position.z -= span;
        this.restyle(segment);
      }
    }
  }

  driftClouds(dt: number, dz: number): void {
    for (const cloud of this.clouds) {
      cloud.position.x += dt * 0.55;
      cloud.position.z += dz * 0.18;
      if (cloud.position.x > 18) cloud.position.x = -18;
      if (cloud.position.z > 12) cloud.position.z = -90;
    }
  }

  private populateClouds(scene: THREE.Scene): void {
    const placements: [number, number, number, number][] = [
      [-10, 11.5, -28, 1.1],
      [8, 13.2, -46, 1.35],
      [-4, 12.4, -68, 0.95],
      [12, 14.0, -86, 1.2],
      [-14, 12.8, -18, 0.85],
    ];
    placements.forEach((item, index) => {
      const cloud = makeCloud(item[3]);
      cloud.name = `cloud-${index}`;
      cloud.position.set(item[0], item[1], item[2]);
      scene.add(cloud);
      this.clouds.push(cloud);
    });
  }

  private makeSegment(index: number): THREE.Group {
    const root = new THREE.Group();
    root.name = `mumbai-segment-${index}`;

    const road = new THREE.Mesh(new THREE.BoxGeometry(8, 0.08, SEGMENT_LENGTH), matte(Palette.asphalt, { roughness: 0.92 }));
    road.position.y = -0.04;
    road.receiveShadow = true;
    root.add(road);

    for (const laneMarkX of [-1.2, 1.2]) {
      for (let z = -SEGMENT_LENGTH / 2 + 1.2; z < SEGMENT_LENGTH / 2; z += 2.6) {
        const dash = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.02, 1.5), matte(Palette.lanePaint));
        dash.position.set(laneMarkX, 0.02, z);
        root.add(dash);
      }
    }

    this.addCurb(root, -4.35);
    this.addCurb(root, 4.35);
    this.addSidewalk(root, -6.3);
    this.addSidewalk(root, 6.3);
    this.addStorefront(root, -8.4, -3.2, true);
    this.addStorefront(root, -8.4, 3.4, true);
    this.addStorefront(root, 8.4, -2.6, false);
    this.addStorefront(root, 8.4, 3.8, false);
    this.addPalm(root, -5.5, -5.5);
    this.addPalm(root, 5.5, 5.2);
    this.addPlant(root, -5.15, 1.6);
    this.addPlant(root, 5.15, -1.8);
    this.addLamp(root, -4.7, 0.4);
    this.addLamp(root, 4.7, -4.8);
    this.addBunting(root);
    return root;
  }

  private restyle(segment: THREE.Group): void {
    segment.traverse((child) => {
      if (child.name !== "storefront") return;
      const mesh = child as THREE.Mesh;
      const color = pick(Palette.storefronts);
      const material = mesh.material as THREE.MeshStandardMaterial;
      material.color.setHex(color);
      const sign = mesh.getObjectByName("sign") as THREE.Mesh | undefined;
      if (sign) {
        const shop = nextShopName(this.shopCursor);
        this.shopCursor = shop.next;
        (sign.material as THREE.MeshBasicMaterial).map = shopTexture(shop.name, color);
      }
    });
  }

  private addCurb(root: THREE.Group, x: number): void {
    const curb = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.22, SEGMENT_LENGTH), matte(Palette.curb));
    curb.position.set(x, 0.07, 0);
    curb.receiveShadow = true;
    root.add(curb);
  }

  private addSidewalk(root: THREE.Group, x: number): void {
    const walk = new THREE.Mesh(new THREE.BoxGeometry(2.5, 0.14, SEGMENT_LENGTH), matte(Palette.sidewalk));
    walk.position.set(x, 0.02, 0);
    walk.receiveShadow = true;
    root.add(walk);
  }

  private addStorefront(root: THREE.Group, x: number, z: number, facingRight: boolean): void {
    const color = pick(Palette.storefronts);
    const height = randRange(3.6, 5.8);
    const building = new THREE.Mesh(new THREE.BoxGeometry(3.2, height, 4.4), matte(color));
    building.name = "storefront";
    building.position.set(x, height / 2, z);
    building.castShadow = true;
    building.receiveShadow = true;
    root.add(building);

    const shop = nextShopName(this.shopCursor);
    this.shopCursor = shop.next;
    const sign = new THREE.Mesh(
      new THREE.PlaneGeometry(2.8, 0.88),
      new THREE.MeshBasicMaterial({ map: shopTexture(shop.name, color), side: THREE.DoubleSide }),
    );
    sign.name = "sign";
    sign.position.set(facingRight ? 1.64 : -1.64, 1.28, 0);
    sign.rotation.y = facingRight ? Math.PI / 2 : -Math.PI / 2;
    if (!facingRight) sign.scale.x = -1;
    building.add(sign);

    const awning = new THREE.Mesh(new THREE.BoxGeometry(1.2, 0.08, 3.5), matte(pick(Palette.awnings)));
    awning.position.set(facingRight ? x + 1.75 : x - 1.75, 2.22, z);
    awning.rotation.z = facingRight ? -0.18 : 0.18;
    root.add(awning);

    if (shop.name === "REGAL CINEMA") {
      const marquee = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.28, 3.2), glow(Palette.saffron, 0.8));
      marquee.position.set(facingRight ? x + 1.72 : x - 1.72, 2.55, z);
      root.add(marquee);
    }

    for (let row = 0; row < 2; row += 1) {
      for (let col = 0; col < 2; col += 1) {
        const windowMesh = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.55, 0.7), glow(0x8ed4f5, 0.45));
        windowMesh.position.set(facingRight ? x + 1.62 : x - 1.62, 2.85 + row * 0.9, z - 1.0 + col * 1.8);
        root.add(windowMesh);
      }
    }

    const balcony = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.08, 2.2), matte(Palette.curb));
    balcony.position.set(facingRight ? x + 1.85 : x - 1.85, 3.45, z);
    root.add(balcony);

    const cornice = new THREE.Mesh(new THREE.BoxGeometry(3.35, 0.16, 4.55), matte(0xf3e6c8));
    cornice.position.set(x, height + 0.04, z);
    root.add(cornice);
  }

  private addPalm(root: THREE.Group, x: number, z: number): void {
    const palm = new THREE.Group();
    palm.name = "palm";
    palm.position.set(x, 0, z);
    for (let i = 0; i < 5; i += 1) {
      const ring = new THREE.Mesh(new THREE.CylinderGeometry(0.13 - i * 0.008, 0.14 - i * 0.008, 0.52, 8), matte(Palette.palmTrunk));
      ring.position.y = 0.28 + i * 0.5;
      palm.add(ring);
    }
    for (let i = 0; i < 6; i += 1) {
      const leaf = new THREE.Mesh(new THREE.ConeGeometry(0.16, 1.35, 5), matte(i % 2 === 0 ? Palette.palmLeaf : 0x248a3c));
      leaf.position.set(0, 2.62, 0);
      leaf.rotation.y = i * ((Math.PI * 2) / 6);
      leaf.rotation.x = 1.05;
      leaf.position.x = Math.cos(i * ((Math.PI * 2) / 6)) * 0.18;
      leaf.position.z = Math.sin(i * ((Math.PI * 2) / 6)) * 0.18;
      palm.add(leaf);
    }
    root.add(palm);
  }

  private addPlant(root: THREE.Group, x: number, z: number): void {
    const pot = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.14, 0.22, 10), matte(0xc45a32));
    pot.position.set(x, 0.18, z);
    const bush = new THREE.Mesh(new THREE.SphereGeometry(0.22, 10, 8), matte(Palette.palmLeaf));
    bush.scale.set(1, 0.8, 1);
    bush.position.set(x, 0.4, z);
    root.add(pot, bush);
  }

  private addLamp(root: THREE.Group, x: number, z: number): void {
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 2.8, 8), matte(Palette.lamp));
    pole.position.set(x, 1.4, z);
    const bulb = new THREE.Mesh(new THREE.SphereGeometry(0.16, 10, 8), glow(Palette.lampGlow, 1.15));
    bulb.position.set(x, 2.85, z);
    const light = new THREE.PointLight(Palette.lampGlow, 0.55, 8, 2);
    light.position.set(x, 2.85, z);
    root.add(pole, bulb, light);
  }

  private addBunting(root: THREE.Group): void {
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.04, 3.6, 8), matte(Palette.lamp));
    pole.position.set(-4.6, 1.8, -7.2);
    const poleR = pole.clone();
    poleR.position.x = 4.6;
    const cord = new THREE.Mesh(new THREE.BoxGeometry(9.1, 0.03, 0.03), matte(0x3a2a18));
    cord.position.set(0, 3.42, -7.2);
    root.add(pole, poleR, cord);
    for (let i = 0; i < 11; i += 1) {
      const flag = new THREE.Mesh(new THREE.ConeGeometry(0.22, 0.48, 4), matte(Palette.bunting[i % Palette.bunting.length]!));
      flag.position.set(-4.2 + i * 0.84, 3.16, -7.2);
      flag.rotation.x = Math.PI;
      flag.userData.bunting = true;
      root.add(flag);
    }
  }

  private swayPalms(segment: THREE.Group, time: number): void {
    for (const child of segment.children) {
      if (child.name === "palm") {
        child.rotation.z = Math.sin(time * 1.4 + child.position.x) * 0.06;
      }
      if (child.userData.bunting) {
        child.rotation.z = Math.sin(time * 3.2 + child.position.x) * 0.12;
      }
    }
  }
}

function makeCloud(scale: number): THREE.Group {
  const root = new THREE.Group();
  const blobs: [number, number, number, number][] = [
    [0, 0, 0, 1.15],
    [0.9, 0.12, 0.1, 0.85],
    [-0.85, 0.08, -0.05, 0.78],
    [0.2, 0.38, 0.05, 0.7],
    [-0.25, 0.28, 0.18, 0.62],
  ];
  for (const blob of blobs) {
    const sphere = new THREE.Mesh(new THREE.SphereGeometry(blob[3], 6, 5), matte(Palette.cloud, { roughness: 1 }));
    sphere.position.set(blob[0], blob[1], blob[2]);
    root.add(sphere);
  }
  root.scale.set(scale, scale * 0.72, scale);
  return root;
}
