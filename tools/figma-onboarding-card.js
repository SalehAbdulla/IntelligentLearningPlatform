// figma-onboarding-card.js - put back the illustration panel I removed by accident, centre the dots.
//
// The placeholder replacement filtered "rectangles inside the card", and the card itself satisfies that
// test (a shape is inside its own bounds), so both went. Light 02 still has its card: 300 x 300, radius 24,
// fill #e1f0ff - a blue-tinted panel. The Dark counterpart is the same hue at low alpha over the dark
// surface, #0a84ff @ 0.10, which is what the glass cards in this file use.
//
// Also: the page dots sit at x 165..217, centre 191, while the screen centre is 195 - the dots of a page
// indicator should be centred on the page.
const APPLY = true;
const out = [];

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');
const s = sec.children.find(n => n.type === 'FRAME' && /^DARK_02_/.test(n.name));
const sb = s.absoluteBoundingBox;

// 1. the panel
const art = s.findOne(n => n.name === 'Illustration');
const existing = s.children.find(c => c.type === 'RECTANGLE' && c.absoluteBoundingBox &&
  Math.round(c.absoluteBoundingBox.width) === 300 && Math.round(c.absoluteBoundingBox.height) === 300);
if (existing) out.push('panel already present: ' + existing.name);
else if (APPLY) {
  const card = figma.createRectangle();
  card.name = 'Illustration panel';
  card.fills = [{ type: 'SOLID', color: { r: 0x0a / 255, g: 0x84 / 255, b: 0xff / 255 }, opacity: 0.10 }];
  card.cornerRadius = 24;
  s.appendChild(card);
  card.resize(300, 300);
  card.x = 45;
  card.y = 150;
  const artIdx = art ? s.children.indexOf(art) : 0;
  s.insertChild(Math.max(0, artIdx), card);
  out.push('panel created 300x300 r24 at 45,150 behind the art');
}

// 2. the dots
const dots = s.children.filter(c => c.type === 'RECTANGLE' && c.absoluteBoundingBox &&
  Math.round(c.absoluteBoundingBox.y - sb.y) === 760 && c.absoluteBoundingBox.width <= 20);
if (dots.length === 3) {
  const left = Math.min(...dots.map(d => d.absoluteBoundingBox.x - sb.x));
  const right = Math.max(...dots.map(d => d.absoluteBoundingBox.x + d.absoluteBoundingBox.width - sb.x));
  const centre = (left + right) / 2;
  const shift = Math.round(sb.width / 2 - centre);
  if (Math.abs(shift) > 0) {
    if (APPLY) for (const d of dots) d.x = Math.round(d.x + shift);
    out.push('dots span ' + Math.round(left) + '..' + Math.round(right) + ' centre ' + Math.round(centre) + ' -> moved ' + shift + 'px');
  } else out.push('dots already centred');
} else out.push('expected 3 dots, found ' + dots.length);

return out;
