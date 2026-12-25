/*
  What stands behind the UI in our pictures. The 3D world isn't GUI and isn't in the dump, so the
  screens are drawn over a plain graphite ground: a wall, a floor and a soft light, no city (the
  owner took the old painted one out). For a real place behind a screen give shoot.js a --scene.
    GuiBackdrop.draw(canvas, width, height, dpr, kind)   kind: "plain" (default) | "dark" | "none"
*/
(function () {
  "use strict";
  function plain(ctx, W, H, top, low, floor) {
    const line = H * 0.62;
    const wall = ctx.createLinearGradient(0, 0, 0, line);
    wall.addColorStop(0, top); wall.addColorStop(1, low);
    ctx.fillStyle = wall; ctx.fillRect(0, 0, W, line + 1);
    const ground = ctx.createLinearGradient(0, line, 0, H);
    ground.addColorStop(0, floor); ground.addColorStop(1, top);
    ctx.fillStyle = ground; ctx.fillRect(0, line, W, H - line);
    const light = ctx.createRadialGradient(W / 2, line, 0, W / 2, line, Math.max(W, H) * 0.55);
    light.addColorStop(0, "rgba(190,205,225,.10)"); light.addColorStop(1, "rgba(190,205,225,0)");
    ctx.fillStyle = light; ctx.fillRect(0, 0, W, H);
  }

  function draw(canvas, W, H, dpr, kind) {
    dpr = dpr || 1;
    canvas.width = Math.round(W * dpr);
    canvas.height = Math.round(H * dpr);
    canvas.style.width = W + "px";
    canvas.style.height = H + "px";
    const ctx = canvas.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    if (kind === "none") { ctx.clearRect(0, 0, W, H); return; }
    if (kind === "dark") { plain(ctx, W, H, "#0a0c12", "#10131a", "#0d0f15"); return; }
    plain(ctx, W, H, "#23272f", "#343a45", "#2a2f38");
  }

  window.GuiBackdrop = { draw };
})();
