// figma-onboarding-finish.js - scale 02's art up for its panel, and replace 04's "⚿" glyph with a vector.
//
// The glyph sweep earlier missed "⚿" because it was not in the character set it knew. It is a lock/shield
// character being used as an icon on the AI-privacy screen, which §3.3 makes a definition-of-done failure.
const BLUE = '#0a84ff', MUTED = '#cbd5e1';
const out = [];
const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');

// 1. 02 - the art has room to breathe in a 300 px panel
const s2 = sec.children.find(n => n.type === 'FRAME' && /^DARK_02_/.test(n.name));
const art = s2 && s2.findOne(n => n.name === 'Illustration');
if (art) {
  const before = Math.round(art.width);
  art.resize(180, 180);
  art.x = 45 + Math.round((300 - 180) / 2);
  art.y = 150 + Math.round((300 - 180) / 2);
  out.push('02 art ' + before + ' -> 180px at ' + art.x + ',' + art.y);
}

// 2. 04 - the "⚿" character becomes a shield-and-lock vector inside its tile
const s4 = sec.children.find(n => n.type === 'FRAME' && /^DARK_04_/.test(n.name));
const glyph = s4 && s4.findAll(n => n.type === 'TEXT' && n.characters.trim() === '⚿')[0];
if (glyph) {
  const gb = glyph.absoluteBoundingBox;
  const sb = s4.absoluteBoundingBox;
  // the tile behind it: a small square rectangle containing the glyph
  const tile = s4.children.filter(c => c.type === 'RECTANGLE' && c.absoluteBoundingBox &&
    c.absoluteBoundingBox.width <= 90 && c.absoluteBoundingBox.height <= 90 &&
    c.absoluteBoundingBox.x <= gb.x && c.absoluteBoundingBox.x + c.absoluteBoundingBox.width >= gb.x + gb.width &&
    c.absoluteBoundingBox.y <= gb.y && c.absoluteBoundingBox.y + c.absoluteBoundingBox.height >= gb.y + gb.height)[0];
  const size = 30;
  const cx = tile ? tile.absoluteBoundingBox.x + tile.width / 2 : gb.x + gb.width / 2;
  const cy = tile ? tile.absoluteBoundingBox.y + tile.height / 2 : gb.y + gb.height / 2;
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 30 30">
    <path d="M15 3 L26 8 V16 C26 22 21 26 15 28 C9 26 4 22 4 16 V8 Z" fill="none" stroke="${BLUE}" stroke-width="1.9" stroke-linejoin="round"/>
    <rect x="11" y="14" width="8" height="6.5" rx="1.6" fill="none" stroke="${MUTED}" stroke-width="1.5"/>
    <path d="M12.6 14 V12.4 A2.4 2.4 0 0 1 17.4 12.4 V14" fill="none" stroke="${MUTED}" stroke-width="1.5"/>
  </svg>`;
  let node;
  try { node = figma.createNodeFromSvg(svg); } catch (e) { out.push('04 svg failed: ' + e.message); }
  if (node) {
    node.name = 'Icon · privacy-shield';
    s4.appendChild(node);
    node.resize(size, size);
    node.x = Math.round(cx - sb.x - size / 2);
    node.y = Math.round(cy - sb.y - size / 2);
    glyph.remove();
    out.push('04 "⚿" replaced with a ' + size + 'px shield at ' + node.x + ',' + node.y + (tile ? ' (tile ' + Math.round(tile.width) + 'px)' : ' (no tile found)'));
  }
} else out.push('04: no "⚿" found (already fixed?)');

return out;
