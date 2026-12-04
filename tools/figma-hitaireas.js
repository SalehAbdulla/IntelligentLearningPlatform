// figma-hitaireas.js - hit areas should be invisible and non-duplicated.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-hitaireas.js "hit areas"
//
// FOUND BY LOOKING AT AN EXPORT, not by measuring: every "invisible" tap target carries a 1 % white
// fill, which is invisible once but not when two of them stack. Home had `Bell hit area` and
// `Hit area · Bell` at identical bounds, and the doubled 2 % white read as a pale rectangle around the
// bell in the PNG. The fix is to remove the paint entirely (Figma keeps the node and its reaction; a
// transparent rectangle is still a tap target) and to delete a duplicate only when both are wired to
// the same destination, so no link can be lost.
const APPLY = true;
const out = { depainted: 0, deduped: [], groups: [] };

for (const cfg of [{ page: '83:2', sec: '524:2', re: /^DARK_\d{2,3}/, label: 'Dark' },
                   { page: '1:4', sec: '212:2', re: /^\d{2,3}[a-z]?_/, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.page);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  for (const s of sec.children) {
    if (s.type !== 'FRAME' || !cfg.re.test(s.name)) continue;

    const hits = s.findAll(n => n.name && /hit area/i.test(n.name));

    // paint off
    for (const h of hits) {
      if (!(h.fills || []).length) continue;
      if (APPLY) { try { h.fills = []; } catch (e) { continue; } }
      out.depainted++;
    }

    // exact duplicates sharing a destination
    const seen = {};
    for (const h of hits) {
      const b = h.absoluteBoundingBox;
      if (!b) continue;
      const key = Math.round(b.x) + ':' + Math.round(b.y) + ':' + Math.round(b.width) + ':' + Math.round(b.height);
      const dest = (h.reactions && h.reactions[0] && h.reactions[0].actions && h.reactions[0].actions[0] && h.reactions[0].actions[0].destinationId) || 'none';
      if (!seen[key]) { seen[key] = [{ h, dest }]; continue; }
      const twin = seen[key].find(x => x.dest === dest);
      if (!twin) { seen[key].push({ h, dest }); continue; }
      // keep the conventionally named one ("Hit area · X"), drop the ad-hoc one
      const keep = /^Hit area · /.test(twin.h.name) ? twin.h : (/^Hit area · /.test(h.name) ? h : twin.h);
      const drop = keep === twin.h ? h : twin.h;
      if (APPLY) { try { drop.remove(); } catch (e) { continue; } }
      out.deduped.push(cfg.label + ' ' + s.name.slice(0, 14) + ' removed "' + drop.name + '" (kept "' + keep.name + '")');
    }
    if (hits.length > 1) out.groups.push(cfg.label + ' ' + s.name.slice(0, 14) + ': ' + hits.length + ' hit areas');
  }
}
out.groups = out.groups.slice(0, 8);
return out;
