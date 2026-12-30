// figma-onboarding-art.js - replace the solid blue placeholder blocks with vector illustrations.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-onboarding-art.js "onboarding art"
//
// The three onboarding screens each carried a 150 x 120 solid #0a84ff rectangle inside a 300 x 300 tinted
// card - placeholder art that makes the entry to the prototype read as a wireframe. These are replaced
// with stroke illustrations in the same vocabulary the icon set already uses (2 px stroke, round caps,
// #0a84ff primary, #cbd5e1 secondary), sized 140 and centred in the card.
//
// Idempotent: a screen that already has a node named "Illustration" is skipped.
const APPLY = true;
const BLUE = '#0a84ff', MUTED = '#cbd5e1';
const svg = (body) => `<svg xmlns="http://www.w3.org/2000/svg" width="140" height="140" viewBox="0 0 140 140">${body}</svg>`;

const ART = {
  '02': svg(`
    <rect x="34" y="26" width="72" height="88" rx="10" fill="none" stroke="${BLUE}" stroke-width="2.4"/>
    <path d="M48 48 H92 M48 62 H92 M48 76 H76" stroke="${MUTED}" stroke-width="2.2" stroke-linecap="round"/>
    <circle cx="98" cy="98" r="22" fill="#0b1220" stroke="${BLUE}" stroke-width="2.4"/>
    <path d="M98 108 V90 M90 98 L98 90 L106 98" fill="none" stroke="${BLUE}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>`),
  '03': svg(`
    <circle cx="40" cy="40" r="15" fill="none" stroke="${BLUE}" stroke-width="2.4"/>
    <path d="M34 40 L39 45 L47 35" fill="none" stroke="${BLUE}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M55 40 H82" stroke="${MUTED}" stroke-width="2.2" stroke-linecap="round" stroke-dasharray="3 6"/>
    <rect x="82" y="26" width="28" height="28" rx="8" fill="none" stroke="${BLUE}" stroke-width="2.4"/>
    <path d="M90 40 H102 M96 34 V46" stroke="${BLUE}" stroke-width="2.4" stroke-linecap="round"/>
    <path d="M40 62 V74 H96 V62" fill="none" stroke="${MUTED}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="3 6"/>
    <rect x="58" y="88" width="76" height="30" rx="9" fill="none" stroke="${BLUE}" stroke-width="2.4"/>
    <path d="M70 103 H96 M104 103 H122" stroke="${MUTED}" stroke-width="2.2" stroke-linecap="round"/>`),
  '04': svg(`
    <path d="M70 22 L108 38 V72 C108 96 92 110 70 120 C48 110 32 96 32 72 V38 Z" fill="none" stroke="${BLUE}" stroke-width="2.6" stroke-linejoin="round"/>
    <rect x="58" y="62" width="24" height="20" rx="4" fill="none" stroke="${MUTED}" stroke-width="2.2"/>
    <path d="M63 62 V56 A7 7 0 0 1 77 56 V62" fill="none" stroke="${MUTED}" stroke-width="2.2" stroke-linecap="round"/>
    <circle cx="70" cy="72" r="2.4" fill="${MUTED}"/>`),
};

const out = [];
const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');

for (const num of ['02', '03', '04']) {
  const s = sec.children.find(n => n.type === 'FRAME' && new RegExp('^DARK_' + num + '_').test(n.name));
  if (!s) { out.push(num + ': screen not found'); continue; }
  if (s.findOne(n => n.name === 'Illustration')) { out.push(num + ': already has an illustration'); continue; }
  const sb = s.absoluteBoundingBox;

  // the placeholder: a solid block inside the tall illustration card
  const card = s.children.filter(c => c.absoluteBoundingBox && Math.round(c.absoluteBoundingBox.width) >= 290 &&
    Math.round(c.absoluteBoundingBox.height) >= 290 && Math.round(c.absoluteBoundingBox.height) <= 320)
    .sort((a, b) => a.absoluteBoundingBox.y - b.absoluteBoundingBox.y)[0];
  if (!card) { out.push(num + ': no illustration card'); continue; }
  const cb = card.absoluteBoundingBox;
  const ph = s.children.filter(c => {
    const b = c.absoluteBoundingBox;
    return b && c.type === 'RECTANGLE' && b.x >= cb.x - 1 && b.x + b.width <= cb.x + cb.width + 1 &&
      b.y >= cb.y - 1 && b.y + b.height <= cb.y + cb.height + 1 && b.width > 100;
  });

  if (!APPLY) { out.push(num + ': WOULD replace ' + ph.length + ' block(s) with art'); continue; }

  let node;
  try { node = figma.createNodeFromSvg(ART[num]); } catch (e) { out.push(num + ': svg failed ' + e.message); continue; }
  node.name = 'Illustration';
  s.appendChild(node);
  node.resize(140, 140);
  node.x = Math.round(cb.x - sb.x + (cb.width - 140) / 2);
  node.y = Math.round(cb.y - sb.y + (cb.height - 140) / 2);
  for (const p of ph) p.remove();
  out.push(num + ': art placed at ' + node.x + ',' + node.y + ', removed ' + ph.length + ' placeholder block(s)');
}
return out;
