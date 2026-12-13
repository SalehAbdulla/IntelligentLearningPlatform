// figma-onboarding-backfix.js - repair the back controls created moments ago.
//
// The first version took the chevron colour from the screen's primary BUTTON label, which is the wrong
// reference: on DARK_04 that label is dark ink on a light button, and on 04_Light it is white on a
// coloured button, so two of the six chevrons were invisible against their screen. This recolours every
// "Icon · chevron-left" on 02–04 to the theme's primary ink and verifies each hit area's destination
// resolves on the SAME page (a cross-page link would be inert, the exact bug fixed earlier today).
const InK = { Dark: '#f1f5f9', Light: '#0f172a' };
const rgbOf = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
const hexOf = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');

const out = { fixed: [], verified: [], problems: [] };

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_(0[2-4])/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^(0[2-4])[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  for (const s of sec.children) {
    if (s.type !== 'FRAME' || !cfg.re.test(s.name)) continue;
    for (const ic of s.findAll(n => n.type === 'FRAME' && n.name === 'Icon · chevron-left')) {
      const before = [];
      for (const v of ic.findAll(x => x.type === 'VECTOR')) {
        for (const key of ['strokes', 'fills']) {
          const arr = v[key] || [];
          if (!arr.length) continue;
          before.push(arr.map(f => f.color ? hexOf(f.color) : '?').join(','));
          v[key] = arr.map(p => Object.assign({}, p, { color: rgbOf(InK[cfg.label]) }));
        }
      }
      out.fixed.push(cfg.label + ' ' + s.name.slice(0, 14) + ' chevron ' + (before.join('|') || 'none') + ' -> ' + InK[cfg.label]);
    }
    const hit = s.findOne(n => n.name === 'Hit area · Back');
    if (!hit) { continue; }
    const a = (hit.reactions || [])[0] && hit.reactions[0].actions && hit.reactions[0].actions[0];
    let dest = null;
    try { dest = a && a.destinationId ? await figma.getNodeByIdAsync(a.destinationId) : null; } catch (e) { dest = null; }
    if (!dest) { out.problems.push(cfg.label + ' ' + s.name.slice(0, 14) + ' back has no destination'); continue; }
    let p = dest;
    while (p && p.type !== 'PAGE') p = p.parent;
    const samePage = p && p.id === page.id;
    if (!samePage) out.problems.push(cfg.label + ' ' + s.name.slice(0, 14) + ' back points to another page: ' + dest.name);
    out.verified.push(cfg.label + ' ' + s.name.slice(0, 14) + ' back -> ' + dest.name.replace(/^DARK_/, '').slice(0, 22) + ' (' + (samePage ? 'same page' : 'CROSS-PAGE') + ')');
  }
}
return out;
