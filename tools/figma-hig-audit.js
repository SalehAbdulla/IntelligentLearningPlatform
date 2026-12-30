// figma-hig-audit.js - read-only iOS-HIG audit of both prototype pages.
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-hig-audit.js "HIG audit"
// Reports, per theme: true small touch targets (a wired control under 44 that no wired >=44 sibling
// already covers - the naive count double-counts icon labels inside a larger tap shape), glyph-icons
// still set as text, text under 11 pt, and solid-fill text below its WCAG ratio on the page surface.
// It writes nothing, so it is safe to run while someone else has the file open.
function lum(c) {
  const f = v => (v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}
function ratio(a, b) {
  const l1 = lum(a), l2 = lum(b);
  const hi = Math.max(l1, l2), lo = Math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}
const hex = c => '#' + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
const DARK_SURFACE = { r: 0.043, g: 0.071, b: 0.125 };
const LIGHT_SURFACE = { r: 1, g: 1, b: 1 };
const GLYPHS = ['›', '←', '→', '✓', '✔', '✕', '×', '−', '⋮', '↑', '↗', '≡', '⤓', '⚙'];

function coveredByWiredSibling(n) {
  const p = n.parent;
  if (!p || !p.children) return false;
  for (const c of p.children) {
    if (c === n) continue;
    if (c.type !== 'RECTANGLE' && c.type !== 'FRAME') continue;
    if (!(c.reactions && c.reactions.length)) continue;
    if (c.width < 44 || c.height < 44) continue;
    if (n.x >= c.x - 2 && n.x + n.width <= c.x + c.width + 2 && n.y >= c.y - 2 && n.y + n.height <= c.y + c.height + 2) return true;
  }
  return false;
}

// The background a text node actually sits on: the nearest ancestor with an opaque solid fill,
// searched only inside the screen. Walking further would reach the section's own white fill and
// report every dark-theme label as white-on-white; gradient or glass fills fall back to the surface.
function bgOf(n, screen) {
  let p = n.parent;
  while (p && p !== screen && p.type !== 'PAGE' && p.type !== 'DOCUMENT') {
    const f = (p.fills || []).find(x => x.type === 'SOLID' && x.visible !== false && (x.opacity === undefined || x.opacity >= 0.9));
    if (f) return f.color;
    p = p.parent;
  }
  const own = (screen.fills || []).find(x => x.type === 'SOLID' && x.visible !== false && (x.opacity === undefined || x.opacity >= 0.9));
  return own ? own.color : null;
}

const out = [];
for (const cfg of [{ id: '83:2', sec: '524:2', dark: true, label: 'Dark' }, { id: '1:4', sec: '212:2', dark: false, label: 'Light' }]) {
  const page = await figma.getNodeByIdAsync(cfg.id);
  await figma.setCurrentPageAsync(page);
  const sec = await figma.getNodeByIdAsync(cfg.sec);
  const screens = sec.children.filter(n => n.type === 'FRAME' && (cfg.dark ? /^DARK_\d/.test(n.name) : /^\d{2,3}[a-z]?_/.test(n.name)));
  const surface = cfg.dark ? DARK_SURFACE : LIGHT_SURFACE;

  let trueSmall = 0;
  const smallList = [];
  let under11 = 0;
  const tinyList = [];
  let glyphs = 0;
  const glyphByChar = {};
  let contrastFail = 0;
  const contrastList = [];

  for (const s of screens) {
    for (const n of s.findAll(() => true)) {
      if (n.reactions && n.reactions.length && (n.width < 44 || n.height < 44)) {
        if (!coveredByWiredSibling(n)) {
          trueSmall++;
          if (smallList.length < 10) smallList.push(s.name.replace(/^DARK_/, '').slice(0, 22) + ' | ' + (n.type === 'TEXT' ? '"' + n.characters.slice(0, 18) + '"' : n.name.slice(0, 18)) + ' ' + Math.round(n.width) + 'x' + Math.round(n.height));
        }
      }
      if (n.type === 'TEXT') {
        const chars = n.characters.trim();
        if (!chars) continue;
        if (n.fontSize < 11) { under11++; if (tinyList.length < 8) tinyList.push(s.name.replace(/^DARK_/, '').slice(0, 20) + ' "' + chars.slice(0, 16) + '" ' + n.fontSize + 'pt'); }
        if (GLYPHS.indexOf(chars) >= 0) { glyphs++; glyphByChar[chars] = (glyphByChar[chars] || 0) + 1; }
        if (n.fills && n.fills.length && n.fills[0].type === 'SOLID') {
          const fg = n.fills[0].color;
          // measure against the surface the label actually sits on, not the page behind the card
          const bg = bgOf(n, s) || surface;
          const r = ratio(fg, bg);
          const min = n.fontSize >= 18 ? 3 : 4.5;
          // compare the hex values, not the colour objects: two identical colours are distinct objects
          if (r < min && hex(fg) !== hex(bg)) {
            contrastFail++;
            if (contrastList.length < 10) contrastList.push(s.name.replace(/^DARK_/, '').slice(0, 20) + ' "' + chars.slice(0, 14) + '" ' + n.fontSize + 'pt ' + hex(fg) + ' on ' + hex(bg) + ' ' + r.toFixed(1) + ':1');
          }
        }
      }
    }
  }
  out.push({ theme: cfg.label, screens: screens.length, trueSmallTargets: trueSmall, smallList, textUnder11: under11, tinyList, glyphIcons: glyphs, glyphByChar, lowContrastOnSurface: contrastFail, contrastList });
}
return out;
