export interface TiffinBalanceConfig {
  startingTiffins: number;
  maxTilt: number;
  spring: number;
  damping: number;
  laneImpulse: number;
  potholeImpulse: number;
  puddleImpulse: number;
  steadyTiltFactor: number;
  steadyVelocityFactor: number;
  stabilizerDampingBonus: number;
  stabilizerMaxTiltBonus: number;
  stabilizerImpulseScale: number;
}

export const DEFAULT_BALANCE: TiffinBalanceConfig = {
  startingTiffins: 4,
  maxTilt: 0.52,
  spring: 7.4,
  damping: 3.0,
  laneImpulse: 1.42,
  potholeImpulse: 1.95,
  puddleImpulse: 1.18,
  steadyTiltFactor: 0.62,
  steadyVelocityFactor: 0.22,
  stabilizerDampingBonus: 4.4,
  stabilizerMaxTiltBonus: 0.2,
  stabilizerImpulseScale: 0.32,
};

export class TiffinBalanceSystem {
  tilt = 0;
  angularVelocity = 0;
  tiffinsRemaining: number;
  droppedThisStep = false;
  stabilizerActive = false;
  config: TiffinBalanceConfig;

  constructor(config: TiffinBalanceConfig = DEFAULT_BALANCE) {
    this.config = config;
    this.tiffinsRemaining = config.startingTiffins;
  }

  get effectiveMaxTilt(): number {
    return this.config.maxTilt + (this.stabilizerActive ? this.config.stabilizerMaxTiltBonus : 0);
  }

  get normalizedWobble(): number {
    const maxTilt = Math.max(this.effectiveMaxTilt, 0.0001);
    return Math.min(1, Math.abs(this.tilt) / maxTilt);
  }

  get signedNormalizedTilt(): number {
    const maxTilt = Math.max(this.effectiveMaxTilt, 0.0001);
    return Math.max(-1, Math.min(1, this.tilt / maxTilt));
  }

  get isWipedOut(): boolean {
    return this.tiffinsRemaining <= 0;
  }

  reset(): void {
    this.tilt = 0;
    this.angularVelocity = 0;
    this.tiffinsRemaining = this.config.startingTiffins;
    this.droppedThisStep = false;
    this.stabilizerActive = false;
  }

  update(deltaTime: number): void {
    this.droppedThisStep = false;
    const dt = Math.min(Math.max(deltaTime, 0), 1 / 20);
    const damping = this.config.damping + (this.stabilizerActive ? this.config.stabilizerDampingBonus : 0);
    const acceleration = -this.config.spring * this.tilt - damping * this.angularVelocity;
    this.angularVelocity += acceleration * dt;
    this.tilt += this.angularVelocity * dt;

    if (Math.abs(this.tilt) >= this.effectiveMaxTilt && this.tiffinsRemaining > 0) {
      this.tiffinsRemaining -= 1;
      this.droppedThisStep = true;
      this.tilt = 0;
      this.angularVelocity = 0;
    }
  }

  applyLaneChange(direction: number): void {
    if (direction === 0) return;
    const sign = direction > 0 ? 1 : -1;
    this.angularVelocity += sign * this.scaledImpulse(this.config.laneImpulse);
  }

  applyTurn(steer: number, speed: number, dt: number): void {
    if (Math.abs(steer) < 0.04 || speed < 1.2) return;
    const impulse = steer * speed * 0.055 * dt;
    this.angularVelocity += this.scaledImpulse(impulse);
  }

  applyBump(strength = 1.1): void {
    const sign = this.tilt >= 0 ? 1 : -1;
    this.angularVelocity += sign * this.scaledImpulse(strength);
    this.tilt += sign * 0.05;
  }

  applyPothole(): void {
    const sign = this.angularVelocity >= 0 ? 1 : -1;
    this.angularVelocity += sign * this.scaledImpulse(this.config.potholeImpulse);
    this.tilt += sign * 0.08;
  }

  applyPuddle(): void {
    const sign = this.tilt >= 0 ? 1 : -1;
    this.angularVelocity += sign * this.scaledImpulse(this.config.puddleImpulse);
  }

  steady(): void {
    this.tilt *= this.config.steadyTiltFactor;
    this.angularVelocity *= this.config.steadyVelocityFactor;
  }

  private scaledImpulse(impulse: number): number {
    return this.stabilizerActive ? impulse * this.config.stabilizerImpulseScale : impulse;
  }
}
