import * as THREE from "three";
import { hexCss, Palette, SHOP_NAMES } from "./constants";

const cache = new Map<string, THREE.CanvasTexture>();

function canvasTexture(key: string, width: number, height: number, draw: (ctx: CanvasRenderingContext2D) => void): THREE.CanvasTexture {
  const existing = cache.get(key);
  if (existing) return existing;
  const canvas = document.createElement("canvas");
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext("2d");
  if (!ctx) throw new Error("Canvas 2D is unavailable");
  draw(ctx);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.anisotropy = 4;
  cache.set(key, texture);
  return texture;
}

export function shopTexture(name: string, fill: number): THREE.CanvasTexture {
  return canvasTexture(`shop-${name}-${fill}`, 512, 160, (ctx) => {
    ctx.fillStyle = hexCss(fill);
    ctx.fillRect(0, 0, 512, 160);
    ctx.fillStyle = "rgba(20,16,12,0.9)";
    ctx.fillRect(10, 18, 492, 124);
    ctx.strokeStyle = hexCss(Palette.chaiGlow);
    ctx.lineWidth = 8;
    ctx.strokeRect(16, 24, 480, 112);
    ctx.fillStyle = "#FFF4D8";
    ctx.font = `900 ${name.length > 12 ? 48 : 58}px "Trebuchet MS", sans-serif`;
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.fillText(name, 256, 82);
  });
}

export function taxiPlateTexture(): THREE.CanvasTexture {
  return canvasTexture("taxi-plate", 256, 96, (ctx) => {
    ctx.fillStyle = hexCss(Palette.taxiYellow);
    ctx.fillRect(0, 0, 256, 96);
    ctx.strokeStyle = "#111";
    ctx.lineWidth = 6;
    ctx.strokeRect(6, 6, 244, 84);
    ctx.fillStyle = "#111";
    ctx.font = "900 42px ui-monospace, monospace";
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.fillText("MH01", 128, 50);
  });
}

export function taxiTopperTexture(): THREE.CanvasTexture {
  return canvasTexture("taxi-topper", 256, 64, (ctx) => {
    ctx.fillStyle = hexCss(Palette.taxiYellow);
    ctx.fillRect(0, 0, 256, 64);
    ctx.fillStyle = "#111";
    ctx.font = "900 36px sans-serif";
    ctx.textAlign = "center";
    ctx.textBaseline = "middle";
    ctx.fillText("TAXI", 128, 34);
  });
}

export function skyTexture(): THREE.CanvasTexture {
  return canvasTexture("sky", 16, 512, (ctx) => {
    const gradient = ctx.createLinearGradient(0, 0, 0, 512);
    gradient.addColorStop(0, "#3D9BE0");
    gradient.addColorStop(0.62, "#6EC4F5");
    gradient.addColorStop(1, "#F3D48A");
    ctx.fillStyle = gradient;
    ctx.fillRect(0, 0, 16, 512);
  });
}

export function nextShopName(cursor: number): { name: string; next: number } {
  const name = SHOP_NAMES[cursor % SHOP_NAMES.length]!;
  return { name, next: cursor + 1 };
}
