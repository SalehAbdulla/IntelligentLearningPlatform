// figma-nav-edge.js - keep the floating nav pill's rim light inside the pill.
//
// THE BUG THIS PREVENTS
//   The nav pill is 358 pt wide at x 16. A full-width (390 pt) rule over a 358 pt pill leaves
//   16 pt of bright line hanging over the canvas on each side, where the 24 pt corner turns
//   away, so the pill stops reading as a floating object. Two further traps are checked:
//     · a straight 358 pt rule has square ends outside the rounded corner, so a straight rule
//       may only span the flat top (358 - 2 x 24 = 310 pt);
//     · Figma's individual-side stroke draws the top side as a straight CHORD across the
//       corners, so an edge built that way is not compliant even at 358 pt wide.
//   An arc-following VECTOR (what `B2 / Floating Bottom Nav` uses) is compliant up to the
//   pill's own width, because its path turns with the radius.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-nav-edge.js "nav edge"
const APPLY = true;
const out = [];
let pills = 0;
let offenders = 0;

function bbox(n) { try { return n.absoluteBoundingBox; } catch (e) { return null; } }
function radius(n) { try { return n.topLeftRadius || 0; } catch (e) { return 0; } }

for (const page of figma.root.children) {
  await page.loadAsync();
  await figma.setCurrentPageAsync(page);

  const screens = page.findAll(n => {
    const b = bbox(n);
    return n.type === 'FRAME' && b && Math.round(b.width) === 390 && b.height > 600;
  });

  for (const screen of screens) {
    const sb = bbox(screen);
    if (!sb) continue;

    const found = screen.findAll(n => {
      const b = bbox(n);
      if (!b || n.id === screen.id) return false;
      if (b.width < 340 || b.width > 366) return false;
      if (b.height < 40 || b.height > 90) return false;
      if (b.y - sb.y < 600) return false;               // bottom nav only
      return radius(n) >= 18;                            // a capsule, not a rectangle bar
    });

    for (const pill of found) {
      const pb = bbox(pill);
      pills++;
      const r = radius(pill);
      const flat = Math.round(pb.width - 2 * r);
      const top = pb.y;
      const bandLo = top - 6;
      const bandHi = top + 3;

      const edgeLayers = screen.findAll(n => {
        if (n.id === pill.id) return false;
        const b = bbox(n);
        if (!b) return false;
        if (b.height > 30) return false;                   // an edge is a rule, not a panel
        if (b.y + b.height < bandLo || b.y > bandHi) return false;
        if (b.width < 40) return false;
        const light = (n.fills || []).some(f => f.visible !== false &&
          ((f.type === 'SOLID' && f.color.r > 0.75 && f.color.g > 0.75 && f.color.b > 0.75) ||
            f.type.indexOf('GRADIENT') === 0));
        const ghost = (n.strokes || []).some(f => f.visible !== false &&
          (f.type === 'SOLID' && f.color.r > 0.75 && f.color.g > 0.75 && f.color.b > 0.75));
        return light || ghost;
      });

      if (!edgeLayers.length) {
        out.push('PASS  ' + screen.name + ' - pill ' + Math.round(pb.width) + ' pt @ x' +
          Math.round(pb.x - sb.x) + ', no separate edge rule (flat top ' + flat + ' pt, r' + r + ')');
        continue;
      }

      for (const edge of edgeLayers) {
        const eb = bbox(edge);
        const overhangL = Math.round((pb.x - eb.x) * 10) / 10;
        const overhangR = Math.round((eb.x + eb.width - (pb.x + pb.width)) * 10) / 10;
        const isVector = edge.type === 'VECTOR';
        const limit = isVector ? Math.round(pb.width) : flat;
        const tooWide = Math.round(eb.width) > limit + 1;
        const perSideStroke = !isVector && (typeof edge.strokeTopWeight !== 'number' ||
          edge.strokeTopWeight !== edge.strokeWeight || edge.strokeBottomWeight === 0);
        if (overhangL <= 0 && overhangR <= 0 && !tooWide && !perSideStroke) {
          out.push('PASS  ' + screen.name + ' - edge ' + edge.id + ' ' + edge.type + ' ' +
            Math.round(eb.width) + ' pt inside pill and inside the radius');
          continue;
        }
        offenders++;
        const targetW = Math.min(Math.round(eb.width), limit);
        const targetX = Math.round(pb.x + (pb.width - targetW) / 2 - sb.x);
        const why = tooWide ? 'wider than ' + (isVector ? pb.width : flat) + ' pt' :
          (perSideStroke ? 'individual-side stroke draws a chord across the corners' : 'outside the pill');
        if (APPLY && !isVector) {
          edge.x = targetX;
          edge.resize(targetW, edge.height);
        }
        out.push(((APPLY && !isVector) ? 'FIXED ' : 'FAIL  ') + screen.name + ' - edge ' + edge.id +
          ' ' + JSON.stringify(edge.name) + ' ' + Math.round(eb.width) + ' pt @ x' +
          Math.round(eb.x - sb.x) + ' (' + why + ')' +
          ((APPLY && !isVector) ? ' -> ' + targetW + ' pt @ x' + targetX : ''));
      }
    }
  }
}

out.push('SUMMARY pills=' + pills + ' offenders=' + offenders + (APPLY ? ' applied' : ' dry-run'));
out.push('NOTE  full-width tab bars (390 pt, no radius) keep a 390 pt rule by design.');
return out.join('\n');
