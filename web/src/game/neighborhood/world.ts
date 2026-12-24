import * as THREE from "three";
import { Palette, pick } from "../constants";
import { glow, matte } from "../materials";
import { shopTexture, skyTexture } from "../textures";
import {
  BUILDINGS,
  DELIVERIES,
  EW_ROADS,
  GULLY_HALF,
  NS_ROADS,
  ROAD_HALF,
  STREETS,
  WORLD_MAX,
  WORLD_MIN,
  type BuildingBox,
} from "./layout";

export class NeighborhoodWorld {
  readonly group = new THREE.Group();
  readonly beacons = new Map<string, THREE.Group>();
  readonly lightLamps: { red: THREE.Mesh; amber: THREE.Mesh; green: THREE.Mesh } | null;
  private palms: THREE.Group[] = [];

  constructor() {
    this.group.name = "neighborhood-world";
    this.addGround();
    this.addStreets();
    this.addSidewalks();
    this.addBuildings();
    this.addStreetFurniture();
    this.addDeliveryBeacons();
    this.lightLamps = this.addTrafficLight(42, 42);
    this.addDepot();
  }

  sky(): THREE.CanvasTexture {
    return skyTexture();
  }

  setActiveDelivery(id: string | null): void {
    for (const [stopId, beacon] of this.beacons) {
      beacon.visible = true;
      const ring = beacon.getObjectByName("ring") as THREE.Mesh | undefined;
      if (ring) {
        const material = ring.material as THREE.MeshStandardMaterial;
        material.emissiveIntensity = stopId === id ? 1.4 : 0.35;
      }
    }
  }

  setLight(state: "red" | "amber" | "green"): void {
    if (!this.lightLamps) return;
    paintLamp(this.lightLamps.red, state === "red" ? 0xff3b3b : 0x3a1515, state === "red" ? 1.3 : 0.15);
    paintLamp(this.lightLamps.amber, state === "amber" ? 0xffc14a : 0x3a2a10, state === "amber" ? 1.2 : 0.12);
    paintLamp(this.lightLamps.green, state === "green" ? 0x3dff7a : 0x12351c, state === "green" ? 1.3 : 0.15);
  }

  tick(time: number): void {
    for (const palm of this.palms) {
      palm.rotation.z = Math.sin(time * 1.3 + palm.position.x) * 0.05;
    }
    for (const beacon of this.beacons.values()) {
      beacon.rotation.y = time * 1.4;
      beacon.position.y = 0.15 + Math.sin(time * 3) * 0.08;
    }
  }

  private addGround(): void {
    const size = WORLD_MAX - WORLD_MIN + 16;
    const ground = new THREE.Mesh(new THREE.PlaneGeometry(size, size), matte(Palette.sidewalk, { roughness: 0.95 }));
    ground.rotation.x = -Math.PI / 2;
    ground.position.set((WORLD_MIN + WORLD_MAX) / 2, -0.03, (WORLD_MIN + WORLD_MAX) / 2);
    ground.receiveShadow = true;
    this.group.add(ground);
  }

  private addStreets(): void {
    for (const street of STREETS) {
      const length = street.to - street.from;
      const width = street.half * 2;
      const road = new THREE.Mesh(
        new THREE.BoxGeometry(street.axis === "ns" ? width : length, 0.08, street.axis === "ns" ? length : width),
        matte(street.gully ? 0x4a433c : Palette.asphalt, { roughness: 0.92 }),
      );
      const mid = (street.from + street.to) / 2;
      if (street.axis === "ns") road.position.set(street.center, -0.01, mid);
      else road.position.set(mid, -0.01, street.center);
      road.receiveShadow = true;
      this.group.add(road);

      if (!street.gully) {
        const marks = Math.floor(length / 3.2);
        for (let i = 0; i < marks; i += 1) {
          const dash = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.02, 1.4), matte(Palette.lanePaint));
          const along = street.from + 1.6 + i * 3.2;
          if (street.axis === "ns") dash.position.set(street.center, 0.04, along);
          else {
            dash.position.set(along, 0.04, street.center);
            dash.rotation.y = Math.PI / 2;
          }
          this.group.add(dash);
        }
      }
    }

    for (const x of NS_ROADS) {
      for (const z of EW_ROADS) {
        const pad = new THREE.Mesh(new THREE.BoxGeometry(ROAD_HALF * 2 + 0.4, 0.09, ROAD_HALF * 2 + 0.4), matte(0x3f434c));
        pad.position.set(x, 0.0, z);
        pad.receiveShadow = true;
        this.group.add(pad);
      }
    }
  }

  private addSidewalks(): void {
    for (const street of STREETS) {
      if (street.gully) continue;
      const length = street.to - street.from;
      const mid = (street.from + street.to) / 2;
      for (const side of [-1, 1]) {
        const walk = new THREE.Mesh(
          new THREE.BoxGeometry(
            street.axis === "ns" ? 2.3 : length,
            0.12,
            street.axis === "ns" ? length : 2.3,
          ),
          matte(Palette.sidewalk),
        );
        if (street.axis === "ns") walk.position.set(street.center + side * (street.half + 1.15), 0.02, mid);
        else walk.position.set(mid, 0.02, street.center + side * (street.half + 1.15));
        walk.receiveShadow = true;
        this.group.add(walk);
      }
    }
  }

  private addBuildings(): void {
    for (const box of BUILDINGS) {
      this.group.add(makeBuilding(box));
    }
  }

  private addStreetFurniture(): void {
    const palmSpots: [number, number][] = [
      [-7.4, 14],
      [7.4, 28],
      [34.6, 18],
      [49.4, 56],
      [76.6, 22],
      [91.4, 60],
      [18, -7.2],
      [60, 7.4],
      [30, 91.2],
      [70, 76.6],
    ];
    for (const [x, z] of palmSpots) {
      const palm = makePalm();
      palm.position.set(x, 0, z);
      this.group.add(palm);
      this.palms.push(palm);
    }

    const lamps: [number, number][] = [
      [-6.6, 0],
      [6.6, 42],
      [35.4, 21],
      [48.6, 63],
      [77.4, 42],
      [90.6, 84],
      [21, 84],
      [63, 0],
    ];
    for (const [x, z] of lamps) this.group.add(makeLamp(x, z));

    this.addBunting(0, 21);
    this.addBunting(42, 63);
    this.addGullyWash();
  }

  private addDeliveryBeacons(): void {
    for (const stop of DELIVERIES) {
      const beacon = new THREE.Group();
      beacon.name = `beacon-${stop.id}`;
      const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.06, 2.4, 8), matte(Palette.lamp));
      pole.position.y = 1.2;
      const ring = new THREE.Mesh(new THREE.TorusGeometry(0.55, 0.07, 8, 18), glow(Palette.saffron, 0.8));
      ring.name = "ring";
      ring.rotation.x = Math.PI / 2;
      ring.position.y = 2.35;
      const dabba = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, 0.28, 12), glow(0xd5dce4, 0.35));
      dabba.position.y = 2.35;
      beacon.add(pole, ring, dabba);
      beacon.position.set(stop.x + 3.4, 0, stop.z);
      this.group.add(beacon);
      this.beacons.set(stop.id, beacon);
    }
  }

  private addTrafficLight(x: number, z: number): { red: THREE.Mesh; amber: THREE.Mesh; green: THREE.Mesh } {
    const root = new THREE.Group();
    root.position.set(x + 6.4, 0, z + 6.4);
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.1, 3.6, 8), matte(0x2a2e36));
    pole.position.y = 1.8;
    const box = new THREE.Mesh(new THREE.BoxGeometry(0.38, 1.05, 0.28), matte(0x1a1c22));
    box.position.y = 3.35;
    const red = lampMesh(0xff3b3b);
    red.position.set(0, 3.68, 0.16);
    const amber = lampMesh(0xffc14a);
    amber.position.set(0, 3.35, 0.16);
    const green = lampMesh(0x3dff7a);
    green.position.set(0, 3.02, 0.16);
    root.add(pole, box, red, amber, green);
    this.group.add(root);
    return { red, amber, green };
  }

  private addDepot(): void {
    const stall = new THREE.Mesh(new THREE.BoxGeometry(3.2, 2.4, 2.2), matte(0xf0c27a));
    stall.position.set(-7.6, 1.2, 12);
    stall.castShadow = true;
    const sign = new THREE.Mesh(
      new THREE.PlaneGeometry(2.6, 0.7),
      new THREE.MeshBasicMaterial({ map: shopTexture("DABBA DEPOT", 0xf0c27a) }),
    );
    sign.position.set(-5.95, 2.15, 12);
    sign.rotation.y = Math.PI / 2;
    this.group.add(stall, sign);
  }

  private addBunting(x: number, z: number): void {
    const cord = new THREE.Mesh(new THREE.BoxGeometry(11.2, 0.03, 0.03), matte(0x3a2a18));
    cord.position.set(x, 3.5, z);
    this.group.add(cord);
    for (let i = 0; i < 9; i += 1) {
      const flag = new THREE.Mesh(new THREE.ConeGeometry(0.2, 0.42, 4), matte(Palette.bunting[i % Palette.bunting.length]!));
      flag.position.set(x - 4.4 + i * 1.1, 3.24, z);
      flag.rotation.x = Math.PI;
      this.group.add(flag);
    }
  }

  private addGullyWash(): void {
    for (let i = 0; i < 5; i += 1) {
      const cloth = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.9, 0.04), matte(pick([0xe23b3b, 0x3d8bff, 0xf5f5f5, 0xf59e2d])));
      cloth.position.set(21 - GULLY_HALF - 0.15, 2.5, 12 + i * 3.4);
      this.group.add(cloth);
    }
  }
}

function makeBuilding(box: BuildingBox): THREE.Group {
  const root = new THREE.Group();
  const width = box.maxX - box.minX;
  const depth = box.maxZ - box.minZ;
  const mesh = new THREE.Mesh(new THREE.BoxGeometry(width, box.height, depth), matte(box.color));
  mesh.position.set((box.minX + box.maxX) / 2, box.height / 2, (box.minZ + box.maxZ) / 2);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  root.add(mesh);

  const sign = new THREE.Mesh(
    new THREE.PlaneGeometry(Math.min(4.2, width * 0.55), 0.85),
    new THREE.MeshBasicMaterial({ map: shopTexture(box.shop, box.color), side: THREE.DoubleSide }),
  );
  const facesWest = box.maxX < 0 || (box.minX > 0 && box.minX < 10);
  if (facesWest || box.maxX < 40) {
    sign.position.set(box.minX - 0.03, 2.15, (box.minZ + box.maxZ) / 2);
    sign.rotation.y = -Math.PI / 2;
  } else {
    sign.position.set((box.minX + box.maxX) / 2, 2.15, box.minZ - 0.03);
  }
  root.add(sign);

  const awning = new THREE.Mesh(new THREE.BoxGeometry(Math.min(5.2, width * 0.6), 0.08, 1.15), matte(pick(Palette.awnings)));
  awning.position.set((box.minX + box.maxX) / 2, 2.55, box.minZ - 0.5);
  awning.rotation.x = 0.18;
  root.add(awning);

  const cols = Math.max(2, Math.floor(width / 4.2));
  const rows = box.height > 5.4 ? 2 : 1;
  for (let row = 0; row < rows; row += 1) {
    for (let col = 0; col < cols; col += 1) {
      const windowMesh = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.7, 0.08), glow(0x8ed4f5, 0.4));
      const x = box.minX + ((col + 0.5) * width) / cols;
      windowMesh.position.set(x, 3.15 + row * 1.15, box.minZ - 0.02);
      root.add(windowMesh);
    }
  }

  const cornice = new THREE.Mesh(new THREE.BoxGeometry(width + 0.25, 0.16, depth + 0.25), matte(0xf3e6c8));
  cornice.position.set((box.minX + box.maxX) / 2, box.height + 0.05, (box.minZ + box.maxZ) / 2);
  root.add(cornice);
  return root;
}

function makePalm(): THREE.Group {
  const palm = new THREE.Group();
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
  return palm;
}

function makeLamp(x: number, z: number): THREE.Group {
  const root = new THREE.Group();
  const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 2.8, 8), matte(Palette.lamp));
  pole.position.set(x, 1.4, z);
  const bulb = new THREE.Mesh(new THREE.SphereGeometry(0.16, 10, 8), glow(Palette.lampGlow, 1.15));
  bulb.position.set(x, 2.85, z);
  root.add(pole, bulb);
  return root;
}

function lampMesh(color: number): THREE.Mesh {
  return new THREE.Mesh(new THREE.SphereGeometry(0.11, 10, 8), glow(color, 0.2));
}

function paintLamp(mesh: THREE.Mesh, color: number, intensity: number): void {
  const material = mesh.material as THREE.MeshStandardMaterial;
  material.color.setHex(color);
  material.emissive.setHex(color);
  material.emissiveIntensity = intensity;
}
