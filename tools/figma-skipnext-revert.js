// figma-skipnext-revert.js - undo the misfire from figma-skipnext.js and apply only the real fix.
//
// What went wrong: the "pill" lookup matched the widest 90-130 x 40-60 box on the screen rather than the
// footer button, so labels were moved to that box's centre - y 908 on Dark (off-screen) and 748 on Light.
// In Dark 03 the Next label's y is relative to its parent frame (Button · Next), and writing a
// screen-absolute 908 into a 48 px frame put it at 1678.
//
// This restores measured originals (labels 784, Skip hit areas 771, the nested Next 14 inside its button)
// and then sets Dark 03's Skip to 784, which is the only real defect: its centre was 793 against Next's 795.
const APPLY = true;
const out = [];

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_(0[2-4])/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^(0[2-4])[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  for (const s of sec.children) {
    if (s.type !== 'FRAME' || !cfg.re.test(s.name)) continue;
    const tag = cfg.label + ' ' + s.name.replace(/^DARK_/, '').slice(0, 10);

    for (const t of s.findAll(n => n.type === 'TEXT' && /^(Skip|Next)$/.test(n.characters.trim()))) {
      const parent = t.parent;
      const isNested = parent && /^Button · Next$/.test(parent.name);
      // the only deliberate offset: Dark 03's Skip joins Next on 784 (Next sits at 784 via 14 in its frame)
      let want = 784;
      if (isNested) want = 14;
      if (isNested && cfg.label !== 'Dark') want = 14;
      if (Math.abs(t.y - want) < 0.6) continue;
      const before = Math.round(t.y);
      if (APPLY) t.y = want;
      out.push(tag + ' "' + t.characters.trim() + '"' + (isNested ? ' (nested)' : '') + ' ' + before + ' -> ' + want);
    }

    for (const h of s.findAll(n => n.name === 'Hit area · Skip')) {
      if (Math.abs(h.y - 771) < 0.6) continue;
      const before = Math.round(h.y);
      if (APPLY) h.y = 771;
      out.push(tag + ' "Hit area · Skip" ' + before + ' -> 771');
    }
  }
}
return out;
