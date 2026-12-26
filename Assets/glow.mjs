const {abs, exp, hypot, max, min, PI, atan2, floor, round} = Math

const gaussian = (d, w) => exp(-(d * d) / (w * w))
const fract = n => n - floor(n)
const alpha = x => round(255 * max(0, min(1, x)))

function contour(x, y, r) {
  const a = abs(x) - 48 + r
  const b = abs(y) - 48 + r
  return hypot(max(0, a), max(0, b)) + min(0, max(a, b)) - r
}

function halo(d) {
  const mist = gaussian(d, d > 0 ? 9.4 : 5.8)
  return .44 * mist + .32 * gaussian(d, 4.3) + .59 * gaussian(d, 1.5) + .16 * gaussian(d + 4.6, .95)
}

function comet(phase, d) {
  const p = fract(phase * 2)
  const arc = p > .8 ? p - 1 : p
  const tail = gaussian(arc, arc < 0 ? .044 : .226)
  const beam = gaussian(arc, arc < 0 ? .022 : .103)
  const core = gaussian(d, 1.6)
  const head = gaussian(arc, .029)
  return .25 * halo(d) + (.83 * tail + .73 * beam) * core +
    .63 * tail * gaussian(d, 5.6) + .46 * head * gaussian(d, 7.4)
}

function gleam(x, y) {
  return .69 * gaussian(x, 34) * gaussian(y, 19) + .57 * gaussian(x, 24) * gaussian(y, 4)
}

function march(phase, d, hard) {
  const q = abs(fract(phase) - .5)
  const dash = max(0, min(1, (.28 - q) * 16)) * max(0, min(1, 2 - abs(d)))
  return hard ? dash : dash + .25 * gaussian(d, 4) * gaussian(q, .3)
}

function pattern(x, y) {
  if (y >= 256) {
    const band = floor((y - 256) / 64)
    const d = (y % 64 - 32) / 2
    if (band === 0) return halo(d)
    if (band === 1) return comet(-3 * x / 1024, d)
    return march(x / 16, d, band === 3)
  }
  const tile = floor(y / 128) * 8 + floor(x / 128)
  const dx = x % 128 - 64
  const dy = y % 128 - 64
  if (tile < 13) return halo(contour(dx, dy, tile * 4))
  if (tile === 13) return comet(atan2(dy, dx) / (2 * PI), hypot(dx, dy) - 48)
  if (tile === 14) return gleam(dx, dy)
  return march(24 * atan2(dy, dx) / (2 * PI), (hypot(dx, dy) - 48) * .67, false)
}

function loop(x, y) {
  const frame = floor(x / 64) + 8 * floor(y / 64)
  const dx = (x % 64 - 32) * 2
  const dy = (y % 64 - 32) * 2
  const angle = atan2(dy, dx) / (2 * PI)
  const d = contour(dx, dy, 20)
  return comet(frame / 64 - angle, d * .84) * min(1, max(0, (14 - d) / 3))
}

function dashSheet(hard) {
  return (x,y) => {
    const frame = floor(x / 64) + 4 * floor(y / 64)
    x = (x % 64 - 32) * 2
    y = (y % 64 - 32) * 2
    const bend = 28
    const ax = abs(x), ay = abs(y)
    const arc = 10 * PI
    const near = ax < bend ? ax : ay < bend ? bend + arc + bend - ay :
      bend + 20 * atan2(ax - bend, ay - bend)
    const quarter = bend * 2 + arc
    const phase = (x * y >= 0 ? near : -near) * 6 / quarter
    return march(phase + frame/16, contour(x,y,20)*.68, hard)
  }
}

function raster(width, height, paint, samples) {
  const pixels = Buffer.alloc(width * height * 4, 255)
  for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
    let sum = 0
    for (let i = 0; i < samples; i++) for (let j = 0; j < samples; j++)
      sum += min(1, paint(x + (i + .5) / samples, y + (j + .5) / samples))
    pixels[(y * width + x) * 4 + 3] = alpha(sum / (samples * samples))
  }
  return pixels
}

export function glow(tga) {
  tga("glow", 1024, 512, raster(1024, 512, pattern, 2))
  tga("glow-loop", 512, 256, raster(512, 256, loop, 3))
  tga("glow-ant", 256, 256, raster(256, 256, dashSheet(false), 3))
  tga("glow-pixel", 256, 256, raster(256, 256, dashSheet(true), 3))
}
