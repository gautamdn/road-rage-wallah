export const MODE_ID = "dabbawala-dash";
export const LANE_COUNT = 3;
export const LANE_SPACING = 2.4;

export const BASE_SPEED = 13.5;
export const BOOST_SPEED_MULTIPLIER = 1.62;
export const JUMP_DURATION = 0.58;
export const RECYCLE_Z = 18;
export const SPAWN_Z = -96;
export const SEGMENT_LENGTH = 16;
export const SEGMENT_COUNT = 8;

export const Palette = {
  sky: 0x5eb6f0,
  skyHorizon: 0xf7d48a,
  fog: 0xc9e6f8,
  asphalt: 0x3a3d45,
  lanePaint: 0xf5f5f5,
  curb: 0xe8d7b0,
  sidewalk: 0xd9c7a4,
  palmTrunk: 0x8a5a32,
  palmLeaf: 0x2fa34a,
  lamp: 0x2a2e36,
  lampGlow: 0xffe9a0,
  steel: 0xd5dce4,
  steelLid: 0x9aa3b0,
  steelSeam: 0x4e5662,
  kurta: 0xf7f4ec,
  pajama: 0xf3efe4,
  gandhiCap: 0xf8f6f0,
  skin: 0xc48454,
  bikeFrame: 0x14161a,
  wood: 0x8b5a2b,
  saffron: 0xf59e2d,
  taxiBlack: 0x121214,
  taxiYellow: 0xf5c518,
  pothole: 0x1c1a18,
  puddle: 0x4aa0d8,
  chai: 0xd4842a,
  chaiGlow: 0xffb82e,
  lock: 0x5ad0d8,
  lunch: 0xf25b6a,
  cloud: 0xfafafa,
  storefronts: [0xf6e27a, 0xd36a4a, 0xf4b6c8, 0xc9b6e4, 0xa9dcc8],
  awnings: [0xe23b3b, 0x1f9a78, 0xf59e2d, 0x5b4fcf],
  bunting: [0xf59e2d, 0xe23b4a, 0x2fcb6a, 0x3d8bff, 0xffb82e],
} as const;

export const SHOP_NAMES = ["REGAL CINEMA", "IRANI CAFE", "BOMBAY STORE", "SHREE KRIPA"] as const;

export type PickupKind =
  | "pothole"
  | "monsoonPuddle"
  | "kaaliPeeliTaxi"
  | "streetHandcart"
  | "cuttingChai"
  | "steelDabbaLock"
  | "lunchRush";

export const SPAWN_WEIGHTS: { weight: number; kind: PickupKind }[] = [
  { weight: 22, kind: "pothole" },
  { weight: 16, kind: "monsoonPuddle" },
  { weight: 18, kind: "kaaliPeeliTaxi" },
  { weight: 14, kind: "streetHandcart" },
  { weight: 12, kind: "cuttingChai" },
  { weight: 9, kind: "steelDabbaLock" },
  { weight: 9, kind: "lunchRush" },
];

export const SPAWN_TOTAL = SPAWN_WEIGHTS.reduce((sum, row) => sum + row.weight, 0);

export function kindForRoll(roll: number): PickupKind {
  let cursor = Math.max(roll, 0);
  for (const row of SPAWN_WEIGHTS) {
    if (cursor < row.weight) return row.kind;
    cursor -= row.weight;
  }
  return "pothole";
}

export function clampLane(lane: number, count = LANE_COUNT): number {
  const upper = Math.max(count - 1, 0);
  return Math.min(Math.max(lane, 0), upper);
}

export function laneX(lane: number, spacing = LANE_SPACING, count = LANE_COUNT): number {
  const clamped = clampLane(lane, count);
  const center = (count - 1) / 2;
  return (clamped - center) * spacing;
}

export function applyLaneDelta(lane: number, delta: number, count = LANE_COUNT): number {
  return clampLane(lane + delta, count);
}

export function hitDepth(kind: PickupKind): number {
  switch (kind) {
    case "kaaliPeeliTaxi":
      return 1.7;
    case "streetHandcart":
      return 1.35;
    case "pothole":
    case "monsoonPuddle":
      return 1.05;
    default:
      return 0.95;
  }
}

export function isHazard(kind: PickupKind): boolean {
  return kind === "pothole" || kind === "monsoonPuddle" || kind === "kaaliPeeliTaxi" || kind === "streetHandcart";
}

export function hexCss(hex: number): string {
  return `#${hex.toString(16).padStart(6, "0")}`;
}

export function randRange(min: number, max: number): number {
  return min + Math.random() * (max - min);
}

export function randInt(min: number, max: number): number {
  return Math.floor(randRange(min, max + 1));
}

export function pick<T>(items: readonly T[]): T {
  return items[Math.floor(Math.random() * items.length)]!;
}

export function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value));
}

export function lerp(a: number, b: number, t: number): number {
  return a + (b - a) * t;
}

export function damp(current: number, target: number, lambda: number, dt: number): number {
  return lerp(current, target, 1 - Math.exp(-lambda * dt));
}

export function mumbaiRank(score: number): string {
  if (score < 800) return "Dadar Rookie";
  if (score < 2200) return "Bandra Hustler";
  if (score < 5000) return "Lower Parel Pro";
  return "Churchgate Legend";
}

export function formatScore(value: number): string {
  return new Intl.NumberFormat("en-IN").format(value);
}
