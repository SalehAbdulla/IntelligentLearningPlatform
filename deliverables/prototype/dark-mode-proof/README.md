# Dark-mode proof screenshots

Rendered evidence for **P9-12 dark-mode frame variants** (`docs/TODOLIST.md` section 5). The
variants themselves live in Figma on page `6 · Screens (dark, default)`; these two PNGs
exist so the work can be checked without opening Figma.

| File | Frame | What it proves |
|---|---|---|
| `dark-15-home-dashboard.png` | `DARK_15_Home_Dashboard_Student_Saleh_202300540` | The student home in dark mode: dark canvas, light text, dark glass cards, the orange due-cards call to action, the Continue card, and the 358 pt floating glass pill whose refraction edge is clipped to its 24 pt radius |
| `dark-124-payment-processing.png` | `DARK_124_Payment_Processing_Tasbeeh_202305409` | The payment processing screen in dark mode: dark canvas, white body copy, dark glass note card |

**How they were produced.** Each dark variant was cloned from its light screen, given the
`Dark` mode of the `Color` variable collection explicitly, and rendered with the Figma MCP
screenshot tool at 900 px on the long edge. The payment proof was captured 8 October 2026.
The Home proof was **re-captured on 14 November 2026** from the floating-nav revision,
because the bar, the scroll clearance and the Continue card had all changed since the
October export.

**The Home proof's edge line.** The bottom bar is now one instance of the `B2 / Floating Bottom Nav`
component: 358x82 at x 16, y 742, with the glass on a rectangle inside the component. Its rim
light is a 1 pt white-25% vector that follows the 24 pt top corners, so it cannot leave the pill;
in the 390x844 render no row is bright across the full width. A full-width 390 pt rule (`85:274`)
would hang 16 pt over each corner and was removed. `tools/figma-nav-audit.js` and
`tools/figma-nav-edge.js` re-check the master and all twelve instances.

**Full set.** All 119 variants were created and verified programmatically; the counts are
recorded in `../figma-audit.md` (119 variants, 119 with the dark mode set). Re-capture these
two screenshots if the screens change, so the proof matches the file.
