// Centre each footer hit area on the label it belongs to (labels are at centre 795; the Skip targets were
// at 793 and Dark 03's Next target at 794). One rule: a tap target centres on the thing it taps.
const out = [];
for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_(0[2-3])/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^(0[2-3])[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  for (const s of sec.children) {
    if (s.type !== 'FRAME' || !cfg.re.test(s.name)) continue;
    for (const which of ['Skip', 'Next']) {
      const label = s.findAll(n => n.type === 'TEXT' && n.characters.trim() === which)[0];
      const hit = s.findAll(n => n.name === 'Hit area · ' + which)[0];
      if (!label || !hit) continue;
      const lb = label.absoluteBoundingBox;
      const centre = lb.y + lb.height / 2;
      const want = Math.round(centre - hit.height / 2 - s.absoluteBoundingBox.y);
      if (Math.abs(hit.y - want) < 0.6) continue;
      const before = Math.round(hit.y);
      hit.y = want;
      out.push(cfg.label + ' ' + s.name.slice(0, 12) + ' "' + which + '" target ' + before + ' -> ' + want + ' (label centre ' + Math.round(centre - s.absoluteBoundingBox.y) + ')');
    }
  }
}
return out.length ? out : 'all footer targets already centred on their labels';
