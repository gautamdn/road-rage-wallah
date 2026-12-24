export interface HoodControls {
  steer: number;
  throttle: number;
  brake: number;
  jump: boolean;
  steady: boolean;
  horn: boolean;
  boost: boolean;
  pause: boolean;
}

export class NeighborhoodInput {
  private keys = new Set<string>();
  private enabled = false;
  private stickX = 0;
  private stickY = 0;
  private stickPointer: number | null = null;
  private jumpQueued = false;
  private steadyQueued = false;
  private hornQueued = false;
  private boostQueued = false;
  private pauseQueued = false;
  private pedalHeld = false;
  private brakeHeld = false;

  constructor(
    private readonly stick: HTMLElement,
    private readonly knob: HTMLElement,
  ) {
    window.addEventListener("keydown", this.onKeyDown);
    window.addEventListener("keyup", this.onKeyUp);
    stick.addEventListener("pointerdown", this.onStickDown);
    stick.addEventListener("pointermove", this.onStickMove);
    stick.addEventListener("pointerup", this.onStickUp);
    stick.addEventListener("pointercancel", this.onStickUp);
  }

  setEnabled(enabled: boolean): void {
    this.enabled = enabled;
    if (!enabled) this.reset();
  }

  bindHold(button: HTMLElement, kind: "pedal" | "brake"): void {
    const start = (event: PointerEvent) => {
      if (!this.enabled) return;
      event.preventDefault();
      if (kind === "pedal") this.pedalHeld = true;
      else this.brakeHeld = true;
      button.setPointerCapture(event.pointerId);
    };
    const end = () => {
      if (kind === "pedal") this.pedalHeld = false;
      else this.brakeHeld = false;
    };
    button.addEventListener("pointerdown", start);
    button.addEventListener("pointerup", end);
    button.addEventListener("pointercancel", end);
    button.addEventListener("pointerleave", end);
  }

  bindTap(button: HTMLElement, kind: "jump" | "steady" | "horn" | "boost" | "pause"): void {
    button.addEventListener("pointerdown", (event) => {
      if (!this.enabled) return;
      event.preventDefault();
      if (kind === "jump") this.jumpQueued = true;
      if (kind === "steady") this.steadyQueued = true;
      if (kind === "horn") this.hornQueued = true;
      if (kind === "boost") this.boostQueued = true;
      if (kind === "pause") this.pauseQueued = true;
    });
  }

  sample(): HoodControls {
    const left = this.keys.has("arrowleft") || this.keys.has("a") ? 1 : 0;
    const right = this.keys.has("arrowright") || this.keys.has("d") ? 1 : 0;
    const keySteer = right - left;
    const keyThrottle = this.keys.has("arrowup") || this.keys.has("w") || this.pedalHeld ? 1 : 0;
    const keyBrake = this.keys.has("arrowdown") || this.keys.has("s") || this.brakeHeld ? 1 : 0;
    const stickThrottle = Math.max(0, -this.stickY);
    const stickBrake = Math.max(0, this.stickY);
    const controls: HoodControls = {
      steer: clampStick(keySteer !== 0 ? keySteer : this.stickX),
      throttle: Math.max(keyThrottle, stickThrottle),
      brake: Math.max(keyBrake, stickBrake),
      jump: this.jumpQueued || this.keys.has(" "),
      steady: this.steadyQueued,
      horn: this.hornQueued || this.keys.has("h"),
      boost: this.boostQueued,
      pause: this.pauseQueued,
    };
    this.jumpQueued = false;
    this.steadyQueued = false;
    this.hornQueued = false;
    this.boostQueued = false;
    this.pauseQueued = false;
    if (this.keys.has(" ")) this.keys.delete(" ");
    return controls;
  }

  queueBoost(): void {
    this.boostQueued = true;
  }

  dispose(): void {
    window.removeEventListener("keydown", this.onKeyDown);
    window.removeEventListener("keyup", this.onKeyUp);
  }

  private reset(): void {
    this.keys.clear();
    this.stickX = 0;
    this.stickY = 0;
    this.stickPointer = null;
    this.pedalHeld = false;
    this.brakeHeld = false;
    this.jumpQueued = false;
    this.steadyQueued = false;
    this.hornQueued = false;
    this.boostQueued = false;
    this.pauseQueued = false;
    this.knob.style.transform = "translate(-50%, -50%)";
  }

  private onKeyDown = (event: KeyboardEvent): void => {
    if (!this.enabled) return;
    const key = event.key.toLowerCase();
    if (["arrowleft", "arrowright", "arrowup", "arrowdown", " ", "a", "d", "w", "s", "h", "shift", "b", "p", "escape"].includes(key)) {
      event.preventDefault();
    }
    if (event.repeat) return;
    this.keys.add(key);
    if (key === "shift" || key === "b" || key === "enter") this.boostQueued = true;
    if (key === "p" || key === "escape") this.pauseQueued = true;
    if (key === "e") this.steadyQueued = true;
    if (key === "h") this.hornQueued = true;
    if (key === " ") this.jumpQueued = true;
  };

  private onKeyUp = (event: KeyboardEvent): void => {
    this.keys.delete(event.key.toLowerCase());
  };

  private onStickDown = (event: PointerEvent): void => {
    if (!this.enabled) return;
    event.preventDefault();
    this.stickPointer = event.pointerId;
    this.stick.setPointerCapture(event.pointerId);
    this.updateStick(event);
  };

  private onStickMove = (event: PointerEvent): void => {
    if (this.stickPointer !== event.pointerId) return;
    this.updateStick(event);
  };

  private onStickUp = (event: PointerEvent): void => {
    if (this.stickPointer !== event.pointerId) return;
    this.stickPointer = null;
    this.stickX = 0;
    this.stickY = 0;
    this.knob.style.transform = "translate(-50%, -50%)";
  };

  private updateStick(event: PointerEvent): void {
    const rect = this.stick.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    const dx = event.clientX - cx;
    const dy = event.clientY - cy;
    const max = rect.width * 0.38;
    const dist = Math.hypot(dx, dy) || 1;
    const scale = Math.min(1, max / dist);
    const kx = dx * scale;
    const ky = dy * scale;
    this.stickX = kx / max;
    this.stickY = ky / max;
    this.knob.style.transform = `translate(calc(-50% + ${kx}px), calc(-50% + ${ky}px))`;
  }
}

function clampStick(value: number): number {
  return Math.max(-1, Math.min(1, value));
}
