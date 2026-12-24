// Makes public/images from the apps' own screenshots and icons. Run from website/ with the
// app repositories checked out beside TeXsuite: node scripts/images.mjs
import { writeFile } from "node:fs/promises";
import sharp from "sharp";
const root = new URL("../../../", import.meta.url).pathname, out = new URL("../public/images/", import.meta.url).pathname;
const shots = {
  texfolio: "texshop-modern/docs/screenshot.png",
  claude: "texshop-modern/docs/screenshot-claude.png",
  bibstudio: "bibdesk-modern/docs/screenshot.png",
  texset: "latexit-modern/docs/screenshot.png",
  setup: "texsuite/docs/screenshot.png",
};
// Cuts each window out of its screenshot, without any shadow around it, and notes how far its
// corners reach, as a share of its width, so the page can round the picture exactly there.
const sizes = {};
for (const [name, file] of Object.entries(shots)) {
  const { data, info: { width: w, height: h } } = await sharp(root + file).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const solid = (x, y) => data[(y * w + x) * 4 + 3] > 250;
  const first = (test, from, step) => { let i = from; while (!test(i)) i += step; return i; };
  const left = first((x) => solid(x, h >> 1), 0, 1), right = first((x) => solid(x, h >> 1), w - 1, -1);
  const top = first((y) => solid(w >> 1, y), 0, 1), bottom = first((y) => solid(w >> 1, y), h - 1, -1);
  const width = right - left + 1, height = bottom - top + 1;
  const corner = Math.max(first((x) => solid(x, top), left, 1) - left, right - first((x) => solid(x, top), right, -1), first((x) => solid(x, bottom), left, 1) - left, right - first((x) => solid(x, bottom), right, -1));
  const window = await sharp(root + file).extract({ left, top, width, height }).toBuffer();
  await sharp(window).webp({ quality: 86 }).toFile(`${out}${name}.webp`);
  await sharp(window).resize(Math.round(width / 2)).webp({ quality: 84 }).toFile(`${out}${name}-small.webp`);
  sizes[name] = { width, height, corner: +((corner / width) * 100).toFixed(2) };
  console.log(name, sizes[name]);
}
await writeFile(new URL("../lib/shots.json", import.meta.url), JSON.stringify(sizes, null, 2) + "\n");
const icon = (repo) => `${repo}/App/Assets.xcassets/AppIcon.appiconset/icon_512x512.png`;
for (const [name, file] of Object.entries({ "icon-texsuite": icon("texsuite"), "icon-texfolio": icon("texshop-modern"), "icon-bibstudio": icon("bibdesk-modern"), "icon-texset": "texsuite/App/Payload/TeXset.png" }))
  await sharp(root + file).resize(192).webp({ quality: 90 }).toFile(`${out}${name}.webp`);

// Browser icons, and the picture shown when a page is shared.
const app = new URL("../app/", import.meta.url).pathname, source = root + icon("texsuite");
await sharp(source).resize(96).png().toFile(app + "icon.png");
await sharp(source).resize(180).flatten({ background: "#000" }).png().toFile(app + "apple-icon.png");
const window = await sharp(out + "texfolio.webp").resize({ width: 760 }).png().toBuffer();
const words = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" font-family="Helvetica Neue, Helvetica, Arial" fill="#fff">
  <text x="72" y="140" font-size="84" font-weight="700" letter-spacing="-4">TeXsuite</text>
  <text x="74" y="198" font-size="34" fill="#a1a1a1">LaTeX for the Mac, set up in one go</text></svg>`);
await sharp({ create: { width: 1200, height: 630, channels: 3, background: "#000" } })
  .composite([{ input: await sharp(window).extract({ left: 0, top: 0, width: 760, height: 370 }).toBuffer(), left: 368, top: 260 }, { input: words, left: 0, top: 0 }])
  .png({ palette: true }).toFile(out + "share.png");
