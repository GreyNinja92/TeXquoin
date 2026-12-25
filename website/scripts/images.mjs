// Makes public/images from the apps' own screenshots and icons. Run from website/ with the
// app repositories checked out beside TeXquoin: node scripts/images.mjs
import { createHash } from "node:crypto";
import { writeFile } from "node:fs/promises";
import sharp from "sharp";
// This repository, whatever its folder is called, and the folder it is in.
const here = new URL("../../", import.meta.url).pathname.split("/").at(-2);
const root = new URL("../../../", import.meta.url).pathname, out = new URL("../public/images/", import.meta.url).pathname;
const shots = {
  texgalley: "texshop-modern/docs/screenshot.png",
  claude: "texshop-modern/docs/screenshot-claude.png",
  texibid: "bibdesk-modern/docs/screenshot.png",
  texsurd: "latexit-modern/docs/screenshot.png",
  setup: `${here}/docs/screenshot.png`,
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
  const picture = await sharp(window).webp({ quality: 86 }).toBuffer();
  await writeFile(`${out}${name}.webp`, picture);
  await sharp(window).resize(Math.round(width / 2)).webp({ quality: 84 }).toFile(`${out}${name}-small.webp`);
  // A tiny copy fills the frame until the picture is drawn, so the frame is never empty.
  const preview = await sharp(window).resize(40).webp({ quality: 50, alphaQuality: 50 }).toBuffer();
  // The version goes in the picture's address. Browsers may show a saved copy long after a deploy,
  // so a picture that changes needs a new address.
  sizes[name] = { width, height, corner: +((corner / width) * 100).toFixed(2), version: createHash("sha256").update(picture).digest("hex").slice(0, 8), preview: `data:image/webp;base64,${preview.toString("base64")}` };
  console.log(name, sizes[name].version, preview.length, "byte preview");
}
await writeFile(new URL("../lib/shots.json", import.meta.url), JSON.stringify(sizes, null, 2) + "\n");
const icon = (repo) => `${repo}/App/Assets.xcassets/AppIcon.appiconset/icon_512x512.png`;
for (const [name, file] of Object.entries({ "icon-texquoin": icon(here), "icon-texgalley": icon("texshop-modern"), "icon-texibid": icon("bibdesk-modern"), "icon-texsurd": `${here}/App/Payload/TeXsurd.png` }))
  await sharp(root + file).resize(192).webp({ quality: 90 }).toFile(`${out}${name}.webp`);

// Browser icons, and the picture shown when a page is shared.
const app = new URL("../app/", import.meta.url).pathname, source = root + icon(here);
await sharp(source).resize(96).png().toFile(app + "icon.png");
await sharp(source).resize(180).flatten({ background: "#000" }).png().toFile(app + "apple-icon.png");
const window = await sharp(out + "texgalley.webp").resize({ width: 760 }).png().toBuffer();
const words = Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" font-family="Helvetica Neue, Helvetica, Arial" fill="#fff">
  <text x="72" y="140" font-size="84" font-weight="700" letter-spacing="-4">TeXquoin</text>
  <text x="74" y="198" font-size="34" fill="#a1a1a1">LaTeX for the Mac, set up in one go</text></svg>`);
await sharp({ create: { width: 1200, height: 630, channels: 3, background: "#000" } })
  .composite([{ input: await sharp(window).extract({ left: 0, top: 0, width: 760, height: 370 }).toBuffer(), left: 368, top: 260 }, { input: words, left: 0, top: 0 }])
  .png({ palette: true }).toFile(out + "share.png");
