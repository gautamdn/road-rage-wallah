export type GameAction = "left" | "right" | "jump" | "steady" | "boost" | "pause";

export class InputController {
  private queue: GameAction[] = [];
  private pointerId: number | null = null;
  private startX = 0;
  private startY = 0;
  private lastX = 0;
  private lastY = 0;
  private startTime = 0;
  private laneArmed = true;
  private consumedGesture = false;
  private enabled = false;

  constructor(private readonly target: HTMLElement) {
    window.addEventListener("keydown", this.onKey);
    target.addEventListener("pointerdown", this.onPointerDown);
    target.addEventListener("pointermove", this.onPointerMove);
    target.addEventListener("pointerup", this.onPointerUp);
    target.addEventListener("pointercancel", this.onPointerUp);
  }

  setEnabled(enabled: boolean): void {
    this.enabled = enabled;
    if (!enabled) this.reset();
  }

  enqueue(action: GameAction): void {
    this.queue.push(action);
  }

  drain(): GameAction[] {
    const events = this.queue;
    this.queue = [];
    return events;
  }

  reset(): void {
    this.queue = [];
    this.pointerId = null;
    this.laneArmed = true;
    this.consumedGesture = false;
  }

  dispose(): void {
    window.removeEventListener("keydown", this.onKey);
    this.target.removeEventListener("pointerdown", this.onPointerDown);
    this.target.removeEventListener("pointermove", this.onPointerMove);
    this.target.removeEventListener("pointerup", this.onPointerUp);
    this.target.removeEventListener("pointercancel", this.onPointerUp);
  }

  private onKey = (event: KeyboardEvent): void => {
    if (!this.enabled) return;
    if (event.repeat) return;
    const key = event.key.toLowerCase();
    if (["arrowleft", "a"].includes(key)) {
      event.preventDefault();
      this.enqueue("left");
    } else if (["arrowright", "d"].includes(key)) {
      event.preventDefault();
      this.enqueue("right");
    } else if (["arrowup", "w", " "].includes(key)) {
      event.preventDefault();
      this.enqueue("jump");
    } else if (["arrowdown", "s"].includes(key)) {
      event.preventDefault();
      this.enqueue("steady");
    } else if (["shift", "b", "enter"].includes(key)) {
      event.preventDefault();
      this.enqueue("boost");
    } else if (["p", "escape"].includes(key)) {
      event.preventDefault();
      this.enqueue("pause");
    }
  };

  private onPointerDown = (event: PointerEvent): void => {
    if (!this.enabled) return;
    if ((event.target as HTMLElement | null)?.closest("button, a, input")) return;
    this.pointerId = event.pointerId;
    this.startX = event.clientX;
    this.startY = event.clientY;
    this.lastX = event.clientX;
    this.lastY = event.clientY;
    this.startTime = performance.now();
    this.laneArmed = true;
    this.consumedGesture = false;
    this.target.setPointerCapture(event.pointerId);
  };

  private onPointerMove = (event: PointerEvent): void => {
    if (!this.enabled || this.pointerId !== event.pointerId) return;
    this.lastX = event.clientX;
    this.lastY = event.clientY;
    const dx = this.lastX - this.startX;
    const dy = this.lastY - this.startY;
    const absX = Math.abs(dx);
    const absY = Math.abs(dy);

    if (this.laneArmed && absX > 34 && absX > absY * 1.05) {
      this.enqueue(dx < 0 ? "left" : "right");
      this.startX = this.lastX;
      this.laneArmed = false;
      this.consumedGesture = true;
      window.setTimeout(() => {
        this.laneArmed = true;
        this.startX = this.lastX;
      }, 90);
    }

    if (!this.consumedGesture && absY > 42 && absY > absX * 1.1) {
      this.enqueue(dy < 0 ? "jump" : "steady");
      this.consumedGesture = true;
    }
  };

  private onPointerUp = (event: PointerEvent): void => {
    if (this.pointerId !== event.pointerId) return;
    const dx = event.clientX - this.startX;
    const dy = event.clientY - this.startY;
    const dist = Math.hypot(event.clientX - this.startX, event.clientY - this.startY);
    const elapsed = performance.now() - this.startTime;
    if (this.enabled && !this.consumedGesture && dist < 18 && elapsed < 280 && Math.abs(dx) < 18 && Math.abs(dy) < 18) {
      this.enqueue("boost");
    }
    this.pointerId = null;
    this.laneArmed = true;
    this.consumedGesture = false;
  };
}
