import { clamp } from "../constants";

export const HOOD_MODE_ID = "gully-circuit";

export const ROAD_HALF = 5.1;
export const GULLY_HALF = 2.55;
export const SIDEWALK = 2.15;
export const WORLD_MIN = -12;
export const WORLD_MAX = 96;

export const NS_ROADS = [0, 42, 84] as const;
export const EW_ROADS = [0, 42, 84] as const;

export interface Street {
  id: string;
  name: string;
  axis: "ns" | "ew";
  center: number;
  from: number;
  to: number;
  half: number;
  gully: boolean;
}

export interface BuildingBox {
  minX: number;
  maxX: number;
  minZ: number;
  maxZ: number;
  height: number;
  color: number;
  shop: string;
}

export interface DeliveryStop {
  id: string;
  name: string;
  x: number;
  z: number;
}

export const STREETS: Street[] = [
  { id: "lamington", name: "Lamington Road", axis: "ns", center: 0, from: -8, to: 92, half: ROAD_HALF, gully: false },
  { id: "girgaon", name: "Girgaon Road", axis: "ns", center: 42, from: -8, to: 92, half: ROAD_HALF, gully: false },
  { id: "kalbadevi", name: "Kalbadevi Road", axis: "ns", center: 84, from: -8, to: 92, half: ROAD_HALF, gully: false },
  { id: "marine", name: "Marine Cross", axis: "ew", center: 0, from: -8, to: 92, half: ROAD_HALF, gully: false },
  { id: "princess", name: "Princess Street", axis: "ew", center: 42, from: -8, to: 92, half: ROAD_HALF, gully: false },
  { id: "null", name: "Null Bazaar", axis: "ew", center: 84, from: -8, to: 92, half: ROAD_HALF, gully: false },
  { id: "irani-gully", name: "Irani Gully", axis: "ns", center: 21, from: 7, to: 35, half: GULLY_HALF, gully: true },
  { id: "dhobi-gully", name: "Dhobi Gully", axis: "ew", center: 63, from: 49, to: 77, half: GULLY_HALF, gully: true },
];

export const DELIVERIES: DeliveryStop[] = [
  { id: "irani", name: "Irani Cafe", x: 42, z: 10 },
  { id: "regal", name: "Regal Cinema", x: 84, z: 42 },
  { id: "bombay", name: "Bombay Store", x: 0, z: 84 },
  { id: "kripa", name: "Shree Kripa", x: 42, z: 78 },
];

export const START = { x: 1.6, z: 16, heading: 0 };
export const RED_LIGHT = { x: 42, z: 42 };
export const SPRINT_GATE = { x: 42, z: 18 };
export const COW_HOME = { x: 21, z: 21 };

const SHOPS = ["REGAL CINEMA", "IRANI CAFE", "BOMBAY STORE", "SHREE KRIPA", "CUTTING CHAI", "DABBA DEPOT"];
const COLORS = [0xf6e27a, 0xd36a4a, 0xf4b6c8, 0xc9b6e4, 0xa9dcc8, 0xf0c27a];

export function buildBlocks(): BuildingBox[] {
  const boxes: BuildingBox[] = [];
  const inset = ROAD_HALF + 0.35;
  let shop = 0;
  for (let ix = 0; ix < NS_ROADS.length - 1; ix += 1) {
    for (let iz = 0; iz < EW_ROADS.length - 1; iz += 1) {
      const minX = NS_ROADS[ix]! + inset;
      const maxX = NS_ROADS[ix + 1]! - inset;
      const minZ = EW_ROADS[iz]! + inset;
      const maxZ = EW_ROADS[iz + 1]! - inset;
      const gullyNs = ix === 0 && iz === 0;
      const gullyEw = ix === 1 && iz === 1;
      if (gullyNs) {
        boxes.push(block(minX, 21 - GULLY_HALF - 0.4, minZ, maxZ, shop));
        shop += 1;
        boxes.push(block(21 + GULLY_HALF + 0.4, maxX, minZ, maxZ, shop));
        shop += 1;
      } else if (gullyEw) {
        boxes.push(block(minX, maxX, minZ, 63 - GULLY_HALF - 0.4, shop));
        shop += 1;
        boxes.push(block(minX, maxX, 63 + GULLY_HALF + 0.4, maxZ, shop));
        shop += 1;
      } else {
        boxes.push(block(minX, maxX, minZ, maxZ, shop));
        shop += 1;
      }
    }
  }
  boxes.push(
    { minX: -13.5, maxX: -7.4, minZ: 8, maxZ: 20, height: 6.2, color: 0xd36a4a, shop: "CUTTING CHAI" },
    { minX: -13.5, maxX: -7.4, minZ: 24, maxZ: 36, height: 5.1, color: 0xf6e27a, shop: "IRANI CAFE" },
    { minX: -13.5, maxX: -7.4, minZ: 48, maxZ: 62, height: 7.0, color: 0xc9b6e4, shop: "BOMBAY STORE" },
    { minX: -13.5, maxX: -7.4, minZ: 66, maxZ: 80, height: 5.6, color: 0xa9dcc8, shop: "SHREE KRIPA" },
    { minX: 91.2, maxX: 97.4, minZ: 8, maxZ: 22, height: 6.4, color: 0xf4b6c8, shop: "REGAL CINEMA" },
    { minX: 91.2, maxX: 97.4, minZ: 50, maxZ: 66, height: 5.8, color: 0xf0c27a, shop: "DABBA DEPOT" },
    { minX: 91.2, maxX: 97.4, minZ: 70, maxZ: 82, height: 6.8, color: 0xd36a4a, shop: "CUTTING CHAI" },
    { minX: 10, maxX: 24, minZ: -13.2, maxZ: -7.2, height: 5.4, color: 0xa9dcc8, shop: "IRANI CAFE" },
    { minX: 50, maxX: 66, minZ: -13.2, maxZ: -7.2, height: 6.6, color: 0xf6e27a, shop: "REGAL CINEMA" },
    { minX: 12, maxX: 28, minZ: 91.2, maxZ: 97.2, height: 5.9, color: 0xc9b6e4, shop: "BOMBAY STORE" },
    { minX: 52, maxX: 70, minZ: 91.2, maxZ: 97.2, height: 6.3, color: 0xf4b6c8, shop: "SHREE KRIPA" },
  );
  return boxes;
}

function block(minX: number, maxX: number, minZ: number, maxZ: number, shop: number): BuildingBox {
  return {
    minX,
    maxX,
    minZ,
    maxZ,
    height: 4.4 + (shop % 3) * 1.15,
    color: COLORS[shop % COLORS.length]!,
    shop: SHOPS[shop % SHOPS.length]!,
  };
}

export const BUILDINGS = buildBlocks();

export function onStreet(x: number, z: number, pad = 0): boolean {
  for (const street of STREETS) {
    if (street.axis === "ns") {
      if (Math.abs(x - street.center) <= street.half + pad && z >= street.from - pad && z <= street.to + pad) return true;
    } else if (Math.abs(z - street.center) <= street.half + pad && x >= street.from - pad && x <= street.to + pad) {
      return true;
    }
  }
  return false;
}

export function nearestStreetName(x: number, z: number): string {
  let best = STREETS[0]!;
  let bestDist = Infinity;
  for (const street of STREETS) {
    const dist =
      street.axis === "ns"
        ? Math.abs(x - street.center) + (z < street.from ? street.from - z : z > street.to ? z - street.to : 0)
        : Math.abs(z - street.center) + (x < street.from ? street.from - x : x > street.to ? x - street.to : 0);
    if (dist < bestDist) {
      bestDist = dist;
      best = street;
    }
  }
  return best.name;
}

export function collideBuildings(x: number, z: number, radius: number): { x: number; z: number; hit: boolean } {
  let nx = x;
  let nz = z;
  let hit = false;
  for (const box of BUILDINGS) {
    const closestX = clamp(nx, box.minX, box.maxX);
    const closestZ = clamp(nz, box.minZ, box.maxZ);
    const dx = nx - closestX;
    const dz = nz - closestZ;
    const distSq = dx * dx + dz * dz;
    if (distSq < radius * radius) {
      hit = true;
      if (distSq < 1e-6) {
        const left = nx - box.minX;
        const right = box.maxX - nx;
        const top = nz - box.minZ;
        const bottom = box.maxZ - nz;
        const smallest = Math.min(left, right, top, bottom);
        if (smallest === left) nx = box.minX - radius;
        else if (smallest === right) nx = box.maxX + radius;
        else if (smallest === top) nz = box.minZ - radius;
        else nz = box.maxZ + radius;
      } else {
        const dist = Math.sqrt(distSq);
        const push = (radius - dist) / dist;
        nx += dx * push;
        nz += dz * push;
      }
    }
  }
  nx = clamp(nx, WORLD_MIN, WORLD_MAX);
  nz = clamp(nz, WORLD_MIN, WORLD_MAX);
  return { x: nx, z: nz, hit };
}

export function dist2(ax: number, az: number, bx: number, bz: number): number {
  return Math.hypot(ax - bx, az - bz);
}

export function headingToward(fromX: number, fromZ: number, toX: number, toZ: number): number {
  const dx = toX - fromX;
  const dz = toZ - fromZ;
  return Math.atan2(-dx, -dz);
}

export function wrapAngle(angle: number): number {
  let next = angle;
  while (next > Math.PI) next -= Math.PI * 2;
  while (next < -Math.PI) next += Math.PI * 2;
  return next;
}

export function forwardFromHeading(heading: number): { x: number; z: number } {
  return { x: -Math.sin(heading), z: -Math.cos(heading) };
}
