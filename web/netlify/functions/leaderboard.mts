import { getStore } from "@netlify/blobs";
import type { Config, Context } from "@netlify/functions";

const MODE_IDS = new Set(["dabbawala-dash", "gully-circuit"]);
const DEFAULT_MODE = "dabbawala-dash";
const MAX_STORED = 80;
const MAX_RETURNED = 20;

function resolveMode(value: unknown): string {
  return typeof value === "string" && MODE_IDS.has(value) ? value : DEFAULT_MODE;
}

interface LeaderboardEntry {
  id: string;
  playerName: string;
  xHandle: string | null;
  score: number;
  distanceMeters: number;
  tiffinsRemaining: number;
  rankTitle: string;
  modeId: string;
  date: string;
}

function json(data: unknown, status = 200): Response {
  return Response.json(data, {
    status,
    headers: {
      "cache-control": "no-store",
    },
  });
}

function rankForScore(score: number): string {
  if (score < 800) return "Dadar Rookie";
  if (score < 2200) return "Bandra Hustler";
  if (score < 5000) return "Lower Parel Pro";
  return "Churchgate Legend";
}

function sanitizeName(value: unknown): string {
  if (typeof value !== "string") return "Dabbawala";
  const cleaned = value.replace(/[^\w\s.@+-]/g, "").trim().slice(0, 24);
  return cleaned || "Dabbawala";
}

function sanitizeHandle(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const handle = value.trim().replace(/^@+/, "");
  if (!handle) return null;
  if (!/^[A-Za-z0-9_]{1,15}$/.test(handle)) return null;
  return handle;
}

function asInt(value: unknown, min: number, max: number): number | null {
  const number = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(number)) return null;
  const rounded = Math.round(number);
  if (rounded < min || rounded > max) return null;
  return rounded;
}

async function readAll(store: ReturnType<typeof getStore>, modeId: string): Promise<LeaderboardEntry[]> {
  const { blobs } = await store.list({ prefix: "entries/" });
  const entries: LeaderboardEntry[] = [];
  for (const blob of blobs) {
    const entry = (await store.get(blob.key, { type: "json" })) as LeaderboardEntry | null;
    if (entry && entry.modeId === modeId) entries.push(entry);
  }
  entries.sort((lhs, rhs) => {
    if (lhs.score === rhs.score) return rhs.date.localeCompare(lhs.date);
    return rhs.score - lhs.score;
  });
  return entries;
}

export default async (req: Request, _context: Context) => {
  const store = getStore({ name: "leaderboard", consistency: "strong" });

  if (req.method === "GET") {
    const modeId = resolveMode(new URL(req.url).searchParams.get("modeId"));
    const entries = await readAll(store, modeId);
    return json({ entries: entries.slice(0, MAX_RETURNED), source: "netlify-blobs" });
  }

  if (req.method === "POST") {
    let body: Record<string, unknown>;
    try {
      body = (await req.json()) as Record<string, unknown>;
    } catch {
      return json({ error: "Expected JSON body" }, 400);
    }

    const score = asInt(body.score, 0, 250000);
    const distanceMeters = asInt(body.distanceMeters, 0, 20000);
    const tiffinsRemaining = asInt(body.tiffinsRemaining, 0, 4);
    if (score == null || distanceMeters == null || tiffinsRemaining == null) {
      return json({ error: "Score payload is incomplete or out of range" }, 400);
    }

    const xHandle = sanitizeHandle(body.xHandle);
    const entry: LeaderboardEntry = {
      id: crypto.randomUUID(),
      playerName: sanitizeName(body.playerName ?? (xHandle ? `@${xHandle}` : "Dabbawala")),
      xHandle,
      score,
      distanceMeters,
      tiffinsRemaining,
      rankTitle: rankForScore(score),
      modeId: resolveMode(body.modeId),
      date: new Date().toISOString(),
    };

    await store.setJSON(`entries/${entry.id}`, entry);

    const entries = await readAll(store, entry.modeId);
    if (entries.length > MAX_STORED) {
      const extras = entries.slice(MAX_STORED);
      await Promise.all(extras.map((item) => store.delete(`entries/${item.id}`)));
    }

    return json({ entry, source: "netlify-blobs" }, 201);
  }

  return new Response("Method not allowed", { status: 405 });
};

export const config: Config = {
  path: "/api/leaderboard",
  method: ["GET", "POST"],
  rateLimit: {
    action: "rate_limit",
    aggregateBy: ["ip"],
    windowSize: 60,
    windowLimit: 40,
  },
};
