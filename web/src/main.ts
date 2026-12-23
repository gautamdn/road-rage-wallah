import "./style.css";
import { formatScore } from "./game/constants";
import { InputController } from "./game/input";
import { DabbawalaSession, type HudSnapshot, type RunResult } from "./game/session";
import {
  displayName,
  fetchLeaderboard,
  sanitizeHandle,
  shareUrl,
  submitScore,
  type LeaderboardEntry,
} from "./leaderboard";

type Phase = "home" | "playing" | "paused" | "over" | "leaderboard";

const canvas = document.querySelector<HTMLCanvasElement>("#game-canvas")!;
const home = document.querySelector("#screen-home")!;
const hudEl = document.querySelector("#hud")!;
const pauseEl = document.querySelector("#screen-pause")!;
const overEl = document.querySelector("#screen-over")!;
const boardEl = document.querySelector("#screen-leaderboard")!;
const hint = document.querySelector("#control-hint")!;

const input = new InputController(document.body);
const session = new DabbawalaSession(canvas, input);

let phase: Phase = "home";
let lastRun: RunResult | null = null;
let submitted = false;
let lastCombo = 1;
let hintTimer = 0;

session.onHud = renderHud;
session.onGameOver = showGameOver;
session.onPause = () => {
  if (phase === "playing") pauseRun();
};

document.querySelector("#play-dabbawala")!.addEventListener("click", startRun);
document.querySelector("#open-leaderboard")!.addEventListener("click", () => showLeaderboard());
document.querySelector("#pause-btn")!.addEventListener("click", pauseRun);
document.querySelector("#resume-btn")!.addEventListener("click", resumeRun);
document.querySelector("#pause-home-btn")!.addEventListener("click", showHome);
document.querySelector("#boost-btn")!.addEventListener("click", () => session.requestBoost());
document.querySelector("#ride-again")!.addEventListener("click", startRun);
document.querySelector("#over-home")!.addEventListener("click", showHome);
document.querySelector("#over-leaderboard")!.addEventListener("click", () => showLeaderboard());
document.querySelector("#board-back")!.addEventListener("click", showHome);
document.querySelector("#submit-score")!.addEventListener("click", onSubmit);

function setPhase(next: Phase): void {
  phase = next;
  home.classList.toggle("hidden", next !== "home");
  hudEl.classList.toggle("hidden", next !== "playing" && next !== "paused");
  pauseEl.classList.toggle("hidden", next !== "paused");
  overEl.classList.toggle("hidden", next !== "over");
  boardEl.classList.toggle("hidden", next !== "leaderboard");
  canvas.style.visibility = next === "playing" || next === "paused" ? "visible" : "hidden";
}

function startRun(): void {
  submitted = false;
  lastRun = null;
  (document.querySelector("#submit-score") as HTMLButtonElement).disabled = false;
  (document.querySelector("#submit-score") as HTMLButtonElement).textContent = "Submit Score";
  document.querySelector("#share-x")!.classList.add("hidden");
  (document.querySelector("#player-name") as HTMLInputElement).disabled = false;
  (document.querySelector("#x-handle") as HTMLInputElement).disabled = false;
  setPhase("playing");
  hint.classList.remove("hidden");
  window.clearTimeout(hintTimer);
  hintTimer = window.setTimeout(() => hint.classList.add("hidden"), 5200);
  session.start();
}

function pauseRun(): void {
  if (phase !== "playing") return;
  session.setPaused(true);
  setPhase("paused");
}

function resumeRun(): void {
  if (phase !== "paused") return;
  session.setPaused(false);
  setPhase("playing");
}

function showHome(): void {
  session.stop();
  setPhase("home");
}

function showGameOver(result: RunResult): void {
  lastRun = result;
  session.stop();
  setPhase("over");
  document.querySelector("#over-rank")!.textContent = result.rankTitle.toUpperCase();
  document.querySelector("#over-reason")!.textContent = result.crashReason;
  document.querySelector("#over-score")!.textContent = formatScore(result.score);
  document.querySelector("#over-distance")!.textContent = `${result.distanceMeters} m`;
  document.querySelector("#over-tiffins")!.textContent = String(result.tiffinsRemaining);
  document.querySelector("#over-combo")!.textContent = `x${result.bestCombo}`;
}

async function onSubmit(): Promise<void> {
  if (!lastRun || submitted) return;
  const nameInput = document.querySelector("#player-name") as HTMLInputElement;
  const handleInput = document.querySelector("#x-handle") as HTMLInputElement;
  const handle = sanitizeHandle(handleInput.value);
  if (handleInput.value.trim() && !handle) {
    handleInput.setCustomValidity("Use a public X handle: letters, numbers, underscore, up to 15 characters.");
    handleInput.reportValidity();
    return;
  }
  handleInput.setCustomValidity("");
  const button = document.querySelector("#submit-score") as HTMLButtonElement;
  button.disabled = true;
  button.textContent = "Saving…";
  const { entry } = await submitScore({
    playerName: nameInput.value,
    xHandle: handle ?? undefined,
    score: lastRun.score,
    distanceMeters: lastRun.distanceMeters,
    tiffinsRemaining: lastRun.tiffinsRemaining,
    rankTitle: lastRun.rankTitle,
  });
  submitted = true;
  nameInput.disabled = true;
  handleInput.disabled = true;
  button.textContent = "Saved to Board";
  const share = document.querySelector("#share-x") as HTMLAnchorElement;
  share.href = shareUrl(entry);
  share.classList.remove("hidden");
}

async function showLeaderboard(): Promise<void> {
  session.stop();
  setPhase("leaderboard");
  const list = document.querySelector("#board-list")!;
  const source = document.querySelector("#board-source")!;
  list.innerHTML = `<p class="board-empty">Loading lunch runs…</p>`;
  const result = await fetchLeaderboard();
  source.textContent =
    result.source === "remote"
      ? "Scores persist on the Mumbai board."
      : "Showing scores saved on this device. Deploy to Netlify to share the board.";
  renderBoard(result.entries);
}

function renderBoard(entries: LeaderboardEntry[]): void {
  const list = document.querySelector("#board-list")!;
  if (!entries.length) {
    list.innerHTML = `<p class="board-empty">No lunch runs yet. Keep the dabbas stacked and claim Churchgate.</p>`;
    return;
  }
  list.innerHTML = entries
    .map((entry, index) => {
      const name = displayName(entry);
      const nameHtml = entry.xHandle
        ? `<a href="https://x.com/${entry.xHandle}" target="_blank" rel="noopener noreferrer">${escapeHtml(name)}</a>`
        : escapeHtml(name);
      return `<article class="board-row">
        <div class="place">#${index + 1}</div>
        <div class="meta">
          <strong>${nameHtml}</strong>
          <small>${escapeHtml(entry.rankTitle)} · ${entry.distanceMeters}m · ${entry.tiffinsRemaining} dabbas</small>
        </div>
        <strong>${formatScore(entry.score)}</strong>
      </article>`;
    })
    .join("");
}

function renderHud(hud: HudSnapshot): void {
  if (phase !== "playing" && phase !== "paused") return;
  document.querySelector("#hud-score")!.textContent = formatScore(hud.score);
  document.querySelector("#hud-distance")!.textContent = `${hud.distanceMeters}m`;
  document.querySelector("#hud-dabbas")!.textContent = `${hud.tiffinsRemaining} dabbas`;
  const combo = document.querySelector("#hud-combo")!;
  combo.textContent = `x${hud.combo}`;
  if (hud.combo !== lastCombo) {
    combo.classList.add("pop");
    window.setTimeout(() => combo.classList.remove("pop"), 180);
    lastCombo = hud.combo;
  }
  const pointer = document.querySelector("#hud-balance") as HTMLElement;
  const clamped = Math.max(-1, Math.min(hud.balanceSigned, 1));
  pointer.style.left = `${(clamped + 1) * 50}%`;

  const powers = document.querySelector("#hud-powers")!;
  const chips: string[] = [];
  if (hud.dabbaLockRemaining > 0) chips.push(chip("DABBA LOCK", hud.dabbaLockRemaining, "#3bb8c4"));
  if (hud.lunchRushRemaining > 0) chips.push(chip("LUNCH RUSH 2X", hud.lunchRushRemaining, "#e24b62"));
  if (hud.chaiBoostActive) chips.push(chip("CUTTING CHAI", hud.chaiBoostRemaining, "#d4842a"));
  powers.innerHTML = chips.join("");

  const boost = document.querySelector("#boost-btn") as HTMLButtonElement;
  const ready = hud.chaiBoostCharge >= 1 || hud.chaiBoostActive;
  boost.disabled = hud.chaiBoostCharge < 1 || phase !== "playing" || hud.chaiBoostActive;
  boost.classList.toggle("ready", ready);
  const fill = document.querySelector("#chai-fill") as HTMLElement;
  fill.style.height = `${(hud.chaiBoostActive ? 1 : Math.max(hud.chaiBoostCharge, 0.18)) * 100}%`;
}

function chip(label: string, remaining: number, color: string): string {
  return `<div class="chip" style="background:${color}">${label} ${remaining.toFixed(1)}s</div>`;
}

function escapeHtml(value: string): string {
  return value.replace(/[&<>"']/g, (char) => {
    switch (char) {
      case "&":
        return "&amp;";
      case "<":
        return "&lt;";
      case ">":
        return "&gt;";
      case '"':
        return "&quot;";
      default:
        return "&#39;";
    }
  });
}

setPhase("home");
