export class RunScoring {
  score = 0;
  combo = 1;
  bestCombo = 1;
  distance = 0;
  lunchRushActive = false;

  get multiplier(): number {
    return this.combo * (this.lunchRushActive ? 2 : 1);
  }

  reset(): void {
    this.score = 0;
    this.combo = 1;
    this.bestCombo = 1;
    this.distance = 0;
    this.lunchRushActive = false;
  }

  addDistance(meters: number): void {
    if (meters <= 0) return;
    this.distance += meters;
    this.score += Math.max(1, Math.round(meters * this.multiplier * 2));
  }

  collectPickup(): void {
    this.combo = Math.min(this.combo + 1, 20);
    this.bestCombo = Math.max(this.bestCombo, this.combo);
    this.score += 40 * this.multiplier;
  }

  resetCombo(): void {
    this.combo = 1;
  }
}
