// figma-copy-fix.js - replace emoji and glyph-as-icon copy with words, on both pages.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-copy-fix.js "copy fixes"
//
// §3.3 bans emoji and characters used as icons. Three strings still break it, and one of them is the
// Light twin of a screen W3 already rebuilt:
//   "👍  👎  ⧉ copy"        -> "Helpful · Not helpful · Copy"   (three actions, said as words)
//   "🔍  trees"             -> "trees"                          (a decorative magnifier in a field label)
//   "≡ Page 4 / 22 ‹ ›"     -> "Page 4 of 22"                   (the Dark scrubber's fix, on Light at last)
// Fonts are loaded before writing, and anything that does not match exactly is left alone.
const FIXES = [
  ['👍  👎  ⧉ copy', 'Helpful · Not helpful · Copy'],
  ['🔍  trees', 'trees'],
  ['≡ Page 4 / 22  ‹  ›', 'Page 4 of 22'],
  ['≡ Page 4 / 22 ‹ ›', 'Page 4 of 22'],
];
const APPLY = true;

const out = { changed: [], leftovers: [], legend: [] };

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_\d{2,3}/, label: 'Dark' }, { page: '1:4', sec: '212:2', re: /^\d{2,3}[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  for (const s of sec.children.filter(n => n.type === 'FRAME' && cfg.re.test(n.name))) {
    for (const t of s.findAll(n => n.type === 'TEXT')) {
      const norm = t.characters.replace(/\s+/g, ' ').trim();
      const hit = FIXES.find(([from]) => from.replace(/\s+/g, ' ').trim() === norm);
      if (hit) {
        if (APPLY) {
          try { await figma.loadFontAsync(t.fontName); t.characters = hit[1]; } catch (e) { out.changed.push('FAILED ' + t.id + ' ' + e.message.slice(0, 30)); continue; }
        }
        out.changed.push(cfg.label + ' ' + s.name.slice(0, 18) + ' "' + norm.slice(0, 26) + '" -> "' + hit[1] + '"');
      }
      // anything still using a glyph or emoji as an icon
      if (/[👍👎🔍⧉×✕‹›≡⋮⤓⚙↑↗✓✔−]/.test(t.characters)) {
        out.leftovers.push(cfg.label + ' ' + s.name.slice(0, 18) + ' "' + t.characters.replace(/\n/g, ' ').slice(0, 34) + '"');
      }
    }
  }
}

const p = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(p);
const sec2 = await figma.getNodeByIdAsync('524:2');
const legend = sec2.children.find(n => n.type === 'FRAME' && /^DARK_188_/.test(n.name));
if (legend) {
  for (const t of legend.findAll(n => n.type === 'TEXT')) {
    if (/\b(87|98|117)\b/.test(t.characters)) out.legend.push(t.characters.replace(/\n/g, ' ').slice(0, 150));
  }
}
out.leftoverCount = out.leftovers.length;
out.leftovers = out.leftovers.slice(0, 12);
return out;
