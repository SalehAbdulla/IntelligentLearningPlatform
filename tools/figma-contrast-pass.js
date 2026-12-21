// figma-contrast-pass.js - repaint tertiary text that fails its AA ratio, against its REAL backdrop.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-contrast-pass.js "dry run"
//
// Set APPLY = true to write. Dry run returns what it would change and touches nothing.
//
// WHY IT IS NOT A FIND-AND-REPLACE. Two colours are the defect - `#64748b` on the dark screens and
// `#94a3b8` on the light ones - and they are the wrong way round: measured against the dark card
// `#94a3b8` is 7.3:1 and `#64748b` is 3.9:1; on white it reverses (4.76:1 and 2.6:1). But a text node's
// backdrop cannot be assumed from the page: many fields and buttons are drawn as SIBLING shapes, so
// walking ancestors reports the wrong colour. This walks the screen in paint order and takes the last
// opaque solid shape painted before the text whose bounds contain the text's centre - the actual thing
// behind it - then steps the colour along the existing palette until it clears 4.5:1 (3:1 at 18 pt).
// Only text already using one of the two tertiary values is touched, so brand and CTA colours are safe.
// Dry-run by default: the sweep on 13 Nov 2026 already ran. Set APPLY = true to write.
const APPLY = false;

const PALETTE = ['#94a3b8', '#64748b', '#475569', '#0f172a']; // textTertiary(dark), textTertiary(light), textSecondary, textPrimary
const SOURCE = ['#64748b', '#94a3b8'];

const hexOf = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const rgbOf = h => ({
  r: parseInt(h.slice(1, 3), 16) / 255,
  g: parseInt(h.slice(3, 5), 16) / 255,
  b: parseInt(h.slice(5, 7), 16) / 255,
});
const lin = v => (v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
const lum = c => 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
const ratio = (a, b) => {
  const x = lum(a), y = lum(b);
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
};
const solid = n => (n.fills || []).find(f => f.type === 'SOLID' && f.visible !== false && (f.opacity === undefined || f.opacity >= 0.9));

const out = [];

for (const cfg of [{ page: '83:2', sec: '524:2', dark: true, label: 'Dark', surface: '#0b1220' }, { page: '1:4', sec: '212:2', dark: false, label: 'Light', surface: '#ffffff' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  const NAMED = cfg.dark ? /^DARK_\d{2,3}/ : /^\d{2,3}[a-z]?_/;
  const screens = sec.children.filter(n => n.type === 'FRAME' && NAMED.test(n.name));

  const report = { theme: cfg.label, screensSeen: screens.length, nodesChanged: 0, screensChanged: 0, failures: 0, approx: 0, samples: [], changedScreens: [], warnings: [] };

  for (const s of screens) {
    // paint order: depth-first, earlier = further back
    const order = [];
    const walk = n => { order.push(n); if (n.children) for (const c of n.children) walk(c); };
    walk(s);
    const idx = new Map(order.map((n, i) => [n, i]));
    // a backdrop is a shape, never another text node: text has a solid fill too, and using it makes a
    // chevron "sit on" the label beside it (measured 6.96:1 against #0f172a) and skip the fix
    const paints = order.filter(n => n.type !== 'TEXT' && solid(n) && n.absoluteBoundingBox).map(n => ({ n, b: n.absoluteBoundingBox, i: idx.get(n) }));
    const screenFill = solid(s);

    let touched = 0;
    for (const t of order) {
      if (t.type !== 'TEXT') continue;
      const chars = t.characters.trim();
      if (!chars) continue;
      const f = (t.fills || []).find(x => x.type === 'SOLID' && x.visible !== false);
      if (!f) continue;
      const cur = hexOf(f.color);
      if (SOURCE.indexOf(cur) < 0) continue;

      const b = t.absoluteBoundingBox;
      if (!b) continue;
      const cx = b.x + b.width / 2, cy = b.y + b.height / 2;
      const ti = idx.get(t);

      let bg = null;
      for (let k = paints.length - 1; k >= 0; k--) {
        const p = paints[k];
        if (p.i >= ti) continue;
        if (p.b.x <= cx && cx <= p.b.x + p.b.width && p.b.y <= cy && cy <= p.b.y + p.b.height) { bg = p.n.fills.find(x => x.type === 'SOLID' && x.visible !== false && (x.opacity === undefined || x.opacity >= 0.9)).color; break; }
      }
      if (!bg && screenFill) bg = screenFill.color;
      // glass cards and gradient screens have no opaque fill to find; the page surface is the closest
      // honest approximation, and it is only reached when nothing containing the text was painted.
      if (!bg) { bg = rgbOf(cfg.surface); report.approx++; }

      const min = t.fontSize >= 18 ? 3 : 4.5;
      if (ratio(f.color, bg) >= min) continue;
      report.failures++;

      // smallest palette step that clears the bar; otherwise the best available
      let pick = null;
      for (const cand of PALETTE) {
        if (cand === cur) continue;
        if (ratio(rgbOf(cand), bg) >= min) { pick = cand; break; }
      }
      if (!pick) {
        let best = null, bestR = ratio(f.color, bg);
        for (const cand of PALETTE) {
          const r = ratio(rgbOf(cand), bg);
          if (r > bestR) { best = cand; bestR = r; }
        }
        pick = best;
      }
      if (!pick) continue;

      report.nodesChanged++;
      touched++;
      if (report.samples.length < 12) report.samples.push(s.name.replace(/^DARK_/, '').slice(0, 20) + ' "' + chars.slice(0, 14) + '" ' + cur + '->' + pick + ' on ' + hexOf(bg) + ' ' + ratio(f.color, bg).toFixed(1) + '->' + ratio(rgbOf(pick), bg).toFixed(1));
      if (APPLY) {
        try {
          t.fills = [{ type: 'SOLID', color: rgbOf(pick), opacity: f.opacity === undefined ? 1 : f.opacity }];
        } catch (e) { report.warnings.push('locked ' + t.id); }
      }
    }
    if (touched) { report.screensChanged++; if (report.changedScreens.length < 200) report.changedScreens.push(s.name + ' (' + touched + ')'); }
  }
  out.push(report);
}
return { applied: APPLY, out };
