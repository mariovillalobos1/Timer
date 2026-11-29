const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

// Artwork drawn on a 400x240 canvas (tvOS icon aspect). Kettlebell body = clock face.
const cx = 200, cy = 148, r = 62;
const bell = `
  <path d="M 156.2 104.2 L 150 66 Q 146 34 178 34 L 222 34 Q 254 34 250 66 L 243.8 104.2 A 62 62 0 1 1 156.2 104.2 Z"/>
  <path d="M 172 92.7 L 168 68 Q 166 50 184 50 L 216 50 Q 234 50 232 68 L 228 92.7 A 62 62 0 0 0 172 92.7 Z"/>`;
let ticks = '';
for (let i = 0; i < 12; i++) {
  const a = i * Math.PI / 6, major = i % 3 === 0;
  const r1 = major ? 38 : 44, r2 = 50;
  const p = rr => [cx + rr * Math.sin(a), cy - rr * Math.cos(a)].map(v => v.toFixed(2));
  const [x1, y1] = p(r1), [x2, y2] = p(r2);
  ticks += `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke-width="${major ? 5 : 3}"/>`;
}
const hand = '#FF5A1F'; // orange-red
const tip = (deg, len) => [cx + len * Math.sin(deg * Math.PI / 180), cy - len * Math.cos(deg * Math.PI / 180)].map(v => v.toFixed(2));
const [mx, my] = tip(60, 36);   // minute hand -> 2
const [hx, hy] = tip(-60, 24);  // hour hand -> 10
const hands = `
  <g stroke="${hand}">
    <line x1="${cx}" y1="${cy}" x2="${mx}" y2="${my}" stroke-width="5.5"/>
    <line x1="${cx}" y1="${cy}" x2="${hx}" y2="${hy}" stroke-width="6.5"/>
  </g>
  <circle cx="${cx}" cy="${cy}" r="5.5" fill="${hand}" stroke="none"/>`;

const layers = {
  back: '',
  middle: `<g stroke-width="7">${bell}</g>${ticks}`,
  front: hands,
};

// Place the 400x240 artwork into a canvas of w x h, scaled by `scale` and centered.
function svg(content, w, h, scale, opaque) {
  const tx = (w - 400 * scale) / 2, ty = (h - 240 * scale) / 2;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">
    ${opaque ? `<rect width="${w}" height="${h}" fill="black"/>` : ''}
    <g transform="translate(${tx} ${ty}) scale(${scale})" fill="none" stroke="white" stroke-linecap="round" stroke-linejoin="round">${content}</g>
  </svg>`;
}

async function shot(page, svgText, w, h, file, transparent) {
  await page.setViewportSize({ width: w, height: h });
  await page.setContent(`<html><body style="margin:0;background:transparent">${svgText}</body></html>`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  await page.screenshot({ path: file, omitBackground: transparent, clip: { x: 0, y: 0, width: w, height: h } });
}

(async () => {
  const out = process.argv[2];
  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 1 });
  const brand = path.join(out, 'App Icon & Top Shelf Image.brandassets');

  const stacks = [
    ['App Icon.imagestack', [[400, 240, '1x'], [800, 480, '2x']]],
    ['App Icon - App Store.imagestack', [[1280, 768, '1x']]],
  ];
  for (const [stack, sizes] of stacks) {
    for (const [name, content] of [['Front', layers.front], ['Middle', layers.middle], ['Back', layers.back]]) {
      for (const [w, h, scale] of sizes) {
        const file = path.join(brand, stack, `${name}.imagestacklayer`, 'Content.imageset', `${name.toLowerCase()}-${w}x${h}.png`);
        await shot(page, svg(content, w, h, w / 400, name === 'Back'), w, h, file, name !== 'Back');
      }
    }
  }
  // Top shelf: flat, opaque, mark centered at a modest size.
  const shelves = [
    ['Top Shelf Image.imageset', [[1920, 720], [3840, 1440]]],
    ['Top Shelf Image Wide.imageset', [[2320, 720], [4640, 1440]]],
  ];
  for (const [set, sizes] of shelves) {
    for (const [w, h] of sizes) {
      const file = path.join(brand, set, `topshelf-${w}x${h}.png`);
      await shot(page, svg(layers.middle + layers.front, w, h, h / 240 * 0.8, true), w, h, file, false);
    }
  }
  // Preview for review.
  await shot(page, svg(layers.middle + layers.front, 800, 480, 2, true), 800, 480, path.join(process.argv[3], 'preview.png'), false);
  // Top Shelf cards (16:9), one per workout type, written to the extension's folder.
  const cardsDir = process.argv[4];
  if (cardsDir) {
    const kinds = { amrap: 'AMRAP', emom: 'EMOM', intervals: 'INTERVALS', forTime: 'FOR TIME', rest: 'REST' };
    for (const [kind, label] of Object.entries(kinds)) {
      for (const [w, h, suffix] of [[548, 308, '1x'], [1096, 616, '2x']]) {
        const k = w / 548;
        // Mark on the left: kettlebell center (200,122) placed at (150,154), 1.2x size.
        const card = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 548 308">
          <defs><radialGradient id="g" cx="0.28" cy="0.5" r="0.8">
            <stop offset="0" stop-color="#1c1c1e"/><stop offset="1" stop-color="#000"/></radialGradient></defs>
          <rect width="548" height="308" fill="url(#g)"/>
          <g transform="translate(150 154) scale(1.2) translate(-200 -122)" fill="none" stroke="white"
             stroke-linecap="round" stroke-linejoin="round">${layers.middle}${layers.front}</g>
          <text x="262" y="166" fill="white" font-family="Inter Display" font-weight="900"
                font-size="${label.length > 6 ? 40 : 52}" letter-spacing="1">${label}</text>
          <rect x="264" y="184" width="56" height="6" rx="3" fill="${hand}"/>
        </svg>`;
        await shot(page, card, w, h, path.join(cardsDir, `card-${kind}-${suffix}.png`), false);
      }
    }
  }

  await browser.close();
})();
