import { MODE_ID, mumbaiRank } from "./game/constants";

export interface LeaderboardEntry {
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

export interface ScoreSubmission {
  playerName: string;
  xHandle?: string;
  score: number;
  distanceMeters: number;
  tiffinsRemaining: number;
  rankTitle: string;
  modeId?: string;
}

const LOCAL_KEY = "rrw.web.leaderboard";

export function sanitizeHandle(value: string | undefined | null): string | null {
  if (!value) return null;
  const handle = value.trim().replace(/^@+/, "");
  if (!handle) return null;
  if (!/^[A-Za-z0-9_]{1,15}$/.test(handle)) return null;
  return handle;
}

export function displayName(entry: Pick<LeaderboardEntry, "playerName" | "xHandle">): string {
  if (entry.xHandle) return `@${entry.xHandle}`;
  return entry.playerName;
}

export function shareText(entry: Pick<LeaderboardEntry, "score" | "rankTitle" | "distanceMeters" | "modeId">): string {
  const mode = entry.modeId === "gully-circuit" ? "Gully Circuit" : "Dabbawala Dash";
  return `I scored ${entry.score} (${entry.rankTitle}) over ${entry.distanceMeters}m in Road Rage Wallah — ${mode}. Can you keep the dabbas stacked?`;
}

export function shareUrl(entry: Pick<LeaderboardEntry, "score" | "rankTitle" | "distanceMeters" | "modeId">, pageUrl = window.location.href): string {
  const params = new URLSearchParams({
    text: shareText(entry),
    url: pageUrl.split("#")[0] ?? pageUrl,
  });
  return `https://x.com/intent/tweet?${params.toString()}`;
}

export async function fetchLeaderboard(modeId = MODE_ID): Promise<{ entries: LeaderboardEntry[]; source: "remote" | "local" }> {
  try {
    const response = await fetch(`/api/leaderboard?modeId=${encodeURIComponent(modeId)}`, {
      headers: { accept: "application/json" },
    });
    if (!response.ok) throw new Error(`Leaderboard HTTP ${response.status}`);
    const payload = (await response.json()) as { entries?: LeaderboardEntry[] };
    const entries = Array.isArray(payload.entries) ? payload.entries : [];
    saveLocal(mergeEntries(loadLocal(), entries));
    return { entries: topEntries(entries, 20, modeId), source: "remote" };
  } catch {
    return { entries: topEntries(loadLocal(), 20, modeId), source: "local" };
  }
}

export async function submitScore(submission: ScoreSubmission): Promise<{ entry: LeaderboardEntry; source: "remote" | "local" }> {
  const entry = normalizeSubmission(submission);
  saveLocal(mergeEntries(loadLocal(), [entry]));
  try {
    const response = await fetch("/api/leaderboard", {
      method: "POST",
      headers: { "content-type": "application/json", accept: "application/json" },
      body: JSON.stringify(entry),
    });
    if (!response.ok) throw new Error(`Submit HTTP ${response.status}`);
    const payload = (await response.json()) as { entry?: LeaderboardEntry };
    return { entry: payload.entry ?? entry, source: "remote" };
  } catch {
    return { entry, source: "local" };
  }
}

function normalizeSubmission(submission: ScoreSubmission): LeaderboardEntry {
  const xHandle = sanitizeHandle(submission.xHandle);
  const playerName = (submission.playerName || (xHandle ? `@${xHandle}` : "Dabbawala")).trim().slice(0, 24) || "Dabbawala";
  const score = Math.max(0, Math.min(250000, Math.round(submission.score)));
  return {
    id: crypto.randomUUID(),
    playerName,
    xHandle,
    score,
    distanceMeters: Math.max(0, Math.round(submission.distanceMeters)),
    tiffinsRemaining: Math.max(0, Math.min(4, Math.round(submission.tiffinsRemaining))),
    rankTitle: submission.rankTitle || mumbaiRank(score),
    modeId: submission.modeId || MODE_ID,
    date: new Date().toISOString(),
  };
}

function loadLocal(): LeaderboardEntry[] {
  try {
    const raw = localStorage.getItem(LOCAL_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as LeaderboardEntry[];
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

function saveLocal(entries: LeaderboardEntry[]): void {
  const kept = [
    ...topEntries(entries, 50, "dabbawala-dash"),
    ...topEntries(entries, 50, "gully-circuit"),
  ];
  localStorage.setItem(LOCAL_KEY, JSON.stringify(kept));
}

function mergeEntries(a: LeaderboardEntry[], b: LeaderboardEntry[]): LeaderboardEntry[] {
  const map = new Map<string, LeaderboardEntry>();
  for (const entry of [...a, ...b]) map.set(entry.id, entry);
  return [...map.values()];
}

function topEntries(entries: LeaderboardEntry[], limit = 20, modeId = MODE_ID): LeaderboardEntry[] {
  return entries
    .filter((entry) => entry.modeId === modeId)
    .sort((lhs, rhs) => {
      if (lhs.score === rhs.score) return rhs.date.localeCompare(lhs.date);
      return rhs.score - lhs.score;
    })
    .slice(0, limit);
}
