import { BUILDINGS, DELIVERIES, STREETS, WORLD_MAX, WORLD_MIN } from "./layout";

export function drawMinimap(
  canvas: HTMLCanvasElement,
  playerX: number,
  playerZ: number,
  heading: number,
  activeId: string | null,
  delivered: Set<string>,
): void {
  const ctx = canvas.getContext("2d");
  if (!ctx) return;
  const size = canvas.width;
  ctx.clearRect(0, 0, size, size);
  ctx.fillStyle = "rgba(18,24,58,0.78)";
  ctx.fillRect(0, 0, size, size);

  const span = WORLD_MAX - WORLD_MIN;
  const to = (x: number, z: number) => ({
    x: ((x - WORLD_MIN) / span) * (size - 10) + 5,
    y: ((z - WORLD_MIN) / span) * (size - 10) + 5,
  });

  ctx.fillStyle = "rgba(90, 78, 62, 0.9)";
  for (const box of BUILDINGS) {
    const a = to(box.minX, box.minZ);
    const b = to(box.maxX, box.maxZ);
    ctx.fillRect(a.x, a.y, b.x - a.x, b.y - a.y);
  }

  ctx.strokeStyle = "#d9c7a4";
  ctx.lineWidth = 3;
  for (const street of STREETS) {
    ctx.beginPath();
    if (street.axis === "ns") {
      const a = to(street.center, street.from);
      const b = to(street.center, street.to);
      ctx.moveTo(a.x, a.y);
      ctx.lineTo(b.x, b.y);
    } else {
      const a = to(street.from, street.center);
      const b = to(street.to, street.center);
      ctx.moveTo(a.x, a.y);
      ctx.lineTo(b.x, b.y);
    }
    ctx.strokeStyle = street.gully ? "#f0c27a" : "#cfc6b4";
    ctx.lineWidth = street.gully ? 2 : 3.4;
    ctx.stroke();
  }

  for (const stop of DELIVERIES) {
    const p = to(stop.x, stop.z);
    ctx.beginPath();
    ctx.fillStyle = delivered.has(stop.id) ? "#3ddc84" : stop.id === activeId ? "#f59e2d" : "#fff4d8";
    ctx.arc(p.x, p.y, stop.id === activeId ? 4.2 : 3.1, 0, Math.PI * 2);
    ctx.fill();
  }

  const me = to(playerX, playerZ);
  ctx.save();
  ctx.translate(me.x, me.y);
  ctx.rotate(-heading);
  ctx.fillStyle = "#7ed0ff";
  ctx.beginPath();
  ctx.moveTo(0, -6);
  ctx.lineTo(4, 5);
  ctx.lineTo(-4, 5);
  ctx.closePath();
  ctx.fill();
  ctx.restore();
}
