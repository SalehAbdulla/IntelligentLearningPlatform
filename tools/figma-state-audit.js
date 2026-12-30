// figma-state-audit.js - read-only re-measurement of the prototype's structural claims.
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-state-audit.js "state audit"
//
// Reports, per screen page: screen count, block labels, off-pitch frames (x offset not a multiple of
// the 430 px column pitch), overlapping frame pairs, frames that are not 390x844, screens with no
// outgoing reaction anywhere in their subtree ("dead"), and the total reaction count.
// Plus the page's flow starting points. It writes nothing.
const out = { pages: [], flowStarts: null };

const CONFIGS = [
  { page: '83:2', sec: '524:2', dark: true },
  { page: '1:4', sec: '212:2', dark: false },
];

for (const cfg of CONFIGS) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  // `66b_…` variants are legitimate Light screens: the letter suffix marks a sibling state, so the
  // pattern must admit it or the audit silently skips three real screens.
  const NAMED = cfg.dark ? /^DARK_\d{2,3}/ : /^\d{2,3}[a-z]?_/;

  const frames = sec.children.filter(n => n.type === 'FRAME');
  const screens = frames.filter(n => NAMED.test(n.name));
  const labels = sec.children.filter(n => n.type === 'TEXT' && /^GROUP /.test(n.name));

  const secBox = sec.absoluteBoundingBox;
  let offPitch = 0, overlaps = 0, reactions = 0, dead = 0, wrongSize = 0, unnamedOwner = 0;
  const deadNames = [], offPitchNames = [], wrongSizeNames = [], unnamed = [];

  const boxes = [];
  for (const s of screens) {
    const b = s.absoluteBoundingBox;
    if (!b) continue;
    boxes.push({ s, b });
    if (Math.round(b.x - secBox.x) % 430 !== 0) {
      offPitch++;
      if (offPitchNames.length < 6) offPitchNames.push(s.name);
    }
    if (Math.round(b.width) !== 390 || Math.round(b.height) !== 844) {
      wrongSize++;
      if (wrongSizeNames.length < 6) wrongSizeNames.push(s.name + ' ' + Math.round(b.width) + 'x' + Math.round(b.height));
    }
    if (!/_(Saleh|Tasbeeh|Shahad|Fatema|Mohammed)_/i.test(s.name)) {
      unnamedOwner++;
      if (unnamed.length < 6) unnamed.push(s.name);
    }

    let n = 0;
    if (s.reactions && s.reactions.length) n += s.reactions.length;
    for (const d of s.findAll(() => true)) if (d.reactions && d.reactions.length) n += d.reactions.length;
    reactions += n;
    if (n === 0) {
      dead++;
      if (deadNames.length < 12) deadNames.push(s.name);
    }
  }

  for (let i = 0; i < boxes.length; i++) {
    for (let j = i + 1; j < boxes.length; j++) {
      const a = boxes[i].b, c = boxes[j].b;
      const ox = Math.min(a.x + a.width, c.x + c.width) - Math.max(a.x, c.x);
      const oy = Math.min(a.y + a.height, c.y + c.height) - Math.max(a.y, c.y);
      if (ox > 2 && oy > 2) overlaps++;
    }
  }

  out.pages.push({
    page: page.name,
    screens: screens.length,
    blockLabels: labels.length,
    section: Math.round(sec.width) + 'x' + Math.round(sec.height),
    offPitch, offPitchNames,
    overlappingPairs: overlaps,
    not390x844: wrongSize, wrongSizeNames,
    reactions,
    deadScreens: dead, deadNames,
    namesWithoutOwnerSuffix: unnamedOwner, unnamed,
    framesInSectionNotNamedConvention: frames.length - screens.length,
  });

  if (cfg.dark) {
    out.flowStarts = page.flowStartingPoints.map(f => f.name);
  }
}

return out;
