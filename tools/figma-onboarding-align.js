// figma-onboarding-align.js - P6-2 findings 1 and 2, in their visible form.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-onboarding-align.js "align"
//
// 1. SPLASH: the monogram is already centred horizontally (x 159..231, centre 195 = screen centre), so
//    what reads as "not centred" is vertical - the brand block (tile, wordmark, tagline) occupies
//    y 300..461, i.e. its centre is 41 px above the 422 screen centre. Centre the block as a unit,
//    preserving the spacing between its three parts.
// 2. FOOTER: on 02 and 03 the "Next" label sits at y786 while "Skip" sits at y782 - 4 px apart - and
//    Next is 2.5 px low inside its 48 px pill. Put both labels on the pill's vertical centre.
const APPLY = true;
const out = { splash: [], footer: [], skipped: [] };

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_(0[1-4])/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^(0[1-4])[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  const byNum = {};
  for (const s of sec.children) {
    if (s.type !== 'FRAME') continue;
    const m = s.name.match(cfg.re);
    if (m && !byNum[m[1]]) byNum[m[1]] = s;
  }

  // 1. splash brand block
  const s1 = byNum['01'];
  if (s1) {
    const sb = s1.absoluteBoundingBox;
    const brand = s1.children.filter(c => {
      const b = c.absoluteBoundingBox;
      if (!b) return false;
      const n = c.type === 'TEXT' ? c.characters : c.name;
      return /^(SF|StudyForge|Turn any material)/i.test(n.trim()) || /^Rectangle$/.test(c.name) && Math.round(b.height) === 72;
    });
    if (brand.length) {
      const top = Math.min(...brand.map(c => c.absoluteBoundingBox.y));
      const bottom = Math.max(...brand.map(c => c.absoluteBoundingBox.y + c.absoluteBoundingBox.height));
      const centre = (top + bottom) / 2 - sb.y;
      const delta = Math.round(sb.height / 2 - centre);
      if (Math.abs(delta) <= 1) out.skipped.push(cfg.label + ' 01 already centred (delta ' + delta + ')');
      else {
        if (APPLY) for (const c of brand) c.y = Math.round(c.y + delta);
        out.splash.push(cfg.label + ' 01 brand block ' + Math.round(top - sb.y) + '..' + Math.round(bottom - sb.y) + ' (centre ' + Math.round(centre) + ') moved ' + delta + 'px to centre 422');
      }
    }
  }

  // 2. footer labels on 02 and 03
  for (const num of ['02', '03']) {
    const s = byNum[num];
    if (!s) continue;
    const pill = s.findAll(n => n.type === 'RECTANGLE' && n.width >= 100 && n.width <= 130 && n.height >= 40 && n.height <= 56 && n.y > 700)
      .sort((a, b) => b.y - a.y)[0];
    if (!pill) { out.skipped.push(cfg.label + ' ' + num + ' no pill found'); continue; }
    const target = pill.y + pill.height / 2;
    const labels = s.findAll(n => n.type === 'TEXT' && /^(Next|Skip)$/.test(n.characters.trim()));
    const moved = [];
    for (const t of labels) {
      const want = Math.round(target - t.height / 2);
      if (Math.abs(t.y - want) <= 1) { out.skipped.push(cfg.label + ' ' + num + ' "' + t.characters.trim() + '" already on the centre'); continue; }
      if (APPLY) t.y = want;
      moved.push('"' + t.characters.trim() + '" ' + Math.round(t.y) + '->' + want);
    }
    if (moved.length) out.footer.push(cfg.label + ' ' + num + ' pill centre ' + Math.round(target) + ': ' + moved.join(', '));
  }
}
return out;
