// figma-review-lane.js - gather one member's frames into a review lane beside the board.
//
//   node tools/figma-cli.js script uzTHnydXGeZSmImS5k2cLv tools/figma-review-lane.js "M1 review lane"
//
// The board is organised by FEATURE, which is right for the marker and wrong for reviewing your own work.
// This moves every frame whose name ends with the member suffix into a lane to the RIGHT of the board
// (still inside the same section, so the audits and counts are unaffected), sorted by screen number,
// 8 columns at the 430 px pitch, with a label at the top.
//
// NOT ONE-WAY: `tools/figma-organise-blocks.js` rebuilds the feature blocks exactly as they were. Run it
// before the freeze, or whenever the board is what you want to look at.
const APPLY = true;
const SUFFIX = '_Saleh_202300540';
const LANE_X = 6020;      // 430 x 14 - clear of the 12-column board (12 x 430 = 5160) and on the pitch
const COLS = 8;
const PITCH = 430;
const ROW_GAP = 56;
const HEADER = 200;       // clears the heading (y 10–120) and its caption (126–160)

const page = await figma.getNodeByIdAsync('83:2');
await figma.setCurrentPageAsync(page);
const sec = await figma.getNodeByIdAsync('524:2');

const mine = sec.children.filter(n => n.type === 'FRAME' && n.name.endsWith(SUFFIX));
const out = { found: mine.length, moved: 0, lane: '', problems: [] };

// sort by screen number so the review reads in order
mine.sort((a, b) => {
  const na = parseInt((a.name.match(/^DARK_(\d{2,3})/) || [0, 0])[1], 10);
  const nb = parseInt((b.name.match(/^DARK_(\d{2,3})/) || [0, 0])[1], 10);
  return na - nb || a.name.localeCompare(b.name);
});

// the lane heading and its caption
const HEAD_TXT = 'SALEH SCREENS';
const SUB_TXT = mine.length + ' screens · M1 (202300540) · review lane · '
  + 'run tools/figma-organise-blocks.js to put them back on the feature board';

let head = sec.children.find(n => n.type === 'TEXT' && n.name === 'LANE M1');
if (!head && APPLY) {
  await figma.loadFontAsync({ family: 'Inter', style: 'Bold' });
  head = figma.createText();
  head.name = 'LANE M1';
  head.fontName = { family: 'Inter', style: 'Bold' };
  sec.appendChild(head);
}
if (head && APPLY) {
  await figma.loadFontAsync({ family: 'Inter', style: 'Bold' });
  sec.insertChild(0, head);
  head.fontName = { family: 'Inter', style: 'Bold' };
  head.fontSize = 96;
  head.letterSpacing = { unit: 'PIXELS', value: 2 };
  head.fills = [{ type: 'SOLID', color: { r: 0.965, g: 0.616, b: 0.043 } }];
  head.textAutoResize = 'NONE';
  head.characters = HEAD_TXT;
  head.resize(3300, 110);
  head.x = LANE_X;
  head.y = 10;
}

let sub = sec.children.find(n => n.type === 'TEXT' && n.name === 'LANE M1 sub');
if (!sub && APPLY) {
  await figma.loadFontAsync({ family: 'Inter', style: 'Medium' });
  sub = figma.createText();
  sub.name = 'LANE M1 sub';
  sub.fontName = { family: 'Inter', style: 'Medium' };
  sec.appendChild(sub);
}
if (sub && APPLY) {
  await figma.loadFontAsync({ family: 'Inter', style: 'Medium' });
  sub.fontSize = 26;
  sub.fills = [{ type: 'SOLID', color: { r: 0.796, g: 0.835, b: 0.882 } }];
  sub.textAutoResize = 'NONE';
  sub.characters = SUB_TXT;
  sub.resize(3300, 34);
  sub.x = LANE_X;
  sub.y = 126;
}

// lay the frames out
let y = HEADER;
for (let i = 0; i < mine.length; i += COLS) {
  const row = mine.slice(i, i + COLS);
  let rowH = 0;
  for (let c = 0; c < row.length; c++) {
    const f = row[c];
    const x = LANE_X + c * PITCH;
    if (APPLY) {
      try { f.x = x; f.y = y; out.moved++; }
      catch (e) { out.problems.push(f.name.slice(0, 24) + ': ' + e.message); }
    }
    rowH = Math.max(rowH, f.height);
  }
  y += rowH + ROW_GAP;
}

// grow the section so the lane is inside it
const needW = LANE_X + COLS * PITCH + 100;
if (APPLY && sec.width < needW) sec.resizeWithoutConstraints(needW, sec.height);
out.lane = LANE_X + '..' + (LANE_X + COLS * PITCH) + ', y 20..' + Math.round(y);
out.section = Math.round(sec.width) + 'x' + Math.round(sec.height);

// verify: everything of his is now in the lane band
const inLane = mine.filter(f => f.x >= LANE_X - 2).length;
out.inLane = inLane;
if (inLane !== mine.length) out.problems.push('only ' + inLane + ' of ' + mine.length + ' landed in the lane');
out.heading = head ? '"' + head.characters + '" ' + head.fontSize + 'pt at ' + head.x + ',' + head.y : 'none';
out.caption = sub ? Math.round(sub.width) + 'px at ' + sub.x + ',' + sub.y : 'none';
return out;
