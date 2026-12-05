// figma-invisible-text.js - text painted the same colour as what is behind it.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-invisible-text.js "invisible text audit"
//
// WHY THIS EXISTS. On 14 Nov 2026 a UI review reported a "blank blue action button" on the Moderation log
// screen. There was no button: the footnote "Append-only - nothing here can be rewritten" was painted
// #0a84ff on an #0a84ff pill, so it was 1:1 against its own backdrop and simply could not be seen.
// `tools/figma-contrast-pass.js` did not catch it because it only re-colours text already using one of the
// two tertiary tokens (#64748b / #94a3b8); accent-on-accent is outside its palette by design. This audit
// makes no assumption about which colour is wrong - it only asks whether a reader could see the text.
//
// HOW. Same paint-order rule as the contrast pass: walk the screen depth-first, and for each text take the
// last opaque solid shape painted BEFORE it whose bounds contain the text's centre - the real backdrop,
// since many fields and buttons are sibling shapes rather than ancestors. Falls back to the screen's fill.
//
// THRESHOLDS. 1.0-2.0:1 = INVISIBLE (report always); 2.0-3.0:1 = LOW (reported, not a failure).
const PAGES = [
  { id: '83:2', label: 'Dark', surface: '#0b1220' },
  { id: '1:4', label: 'Light', surface: '#ffffff' }
];
const hexOf = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const rgbOf = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const lin = v => (v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
const lum = c => 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
const ratio = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };
const solid = n => (Array.isArray(n.fills) ? n.fills : []).find(f => f.type === 'SOLID' && f.visible !== false && (f.opacity === undefined || f.opacity >= 0.9));

const invisible = [], low = [];
let screens = 0, texts = 0;

for (const cfg of PAGES) {
  const page = await figma.getNodeByIdAsync(cfg.id);
  await figma.setCurrentPageAsync(page);
  const surface = rgbOf(cfg.surface);
  for (const s of page.findAll(n => n.type === 'FRAME' && n.absoluteBoundingBox && Math.round(n.width) === 390)) {
    screens++;
    const order = [];
    const walk = n => { if (n.visible === false) return; order.push(n); if (n.children) for (const c of n.children) walk(c); };
    walk(s);
    const idx = new Map(order.map((n, i) => [n, i]));
    const paints = order.filter(n => n.type !== 'TEXT' && solid(n) && n.absoluteBoundingBox)
      .map(n => ({ b: n.absoluteBoundingBox, i: idx.get(n), c: solid(n).color }));
    const screenFill = solid(s);
    for (const t of order) {
      if (t.type !== 'TEXT') continue;
      if (!(t.characters || '').trim()) continue;
      // a TEXT node with per-character colour returns figma.mixed here, which has no .find
      const fillArr = Array.isArray(t.fills) ? t.fills : [];
      const f = fillArr.find(x => x.type === 'SOLID' && x.visible !== false);
      const b = t.absoluteBoundingBox;
      if (!f || !b) continue;
      texts++;
      const cx = b.x + b.width / 2, cy = b.y + b.height / 2, ti = idx.get(t);
      let bg = null;
      for (let k = paints.length - 1; k >= 0; k--) {
        const p = paints[k];
        if (p.i >= ti) continue;
        if (p.b.x <= cx && cx <= p.b.x + p.b.width && p.b.y <= cy && cy <= p.b.y + p.b.height) { bg = p.c; break; }
      }
      if (!bg) bg = screenFill ? screenFill.color : surface;
      const r = ratio(f.color, bg);
      const row = cfg.label + ' ' + s.name.replace(/_(Saleh|Mohammed|Tasbeeh|Shahad|Fatema)_\d+$/, '').slice(0, 30) +
        ' :: "' + t.characters.trim().slice(0, 34) + '" ' + hexOf(f.color) + ' on ' + hexOf(bg) + ' = ' + Math.round(r * 100) / 100 + ':1';
      if (r < 2) invisible.push(row);
      else if (r < 3) low.push(row);
    }
  }
}
return {
  screens, textsChecked: texts,
  invisibleCount: invisible.length, invisible: invisible.slice(0, 25),
  lowCount: low.length, low: low.slice(0, 15)
};
