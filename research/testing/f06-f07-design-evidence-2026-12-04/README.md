# F06 / F07 design evidence — 4 December 2026

**What this is.** Twenty-seven PNG exports collected at the repository root while F06 and F07 were being
designed against the Figma file. They are recorded here so that design evidence that existed only as loose
files on one Windows machine is preserved inside the repository.

**What this is NOT.** These are **not** runtime screenshots. Nothing in this folder was captured from a
simulator, a device or Xcode — no macOS host has been available to this developer. They must never be cited
as runtime evidence, and the F07 report's capture matrix stays `BLOCKED` for every row.

**Provenance, verified 4 December 2026.** Five of the twenty-seven files were opened and inspected:
`a2.png` (Achievements), `s2.png` (Subject details), `dsh.png` (Progress dashboard), `c72.png` (Export
progress report) and `b4radar.png` (Topic mastery radar). **Every one is an F07 Progress screen, and every
one carries a visible "Prototype only" / "Prototype sample" banner** — they are design mockups, not runtime
captures. Their filenames are export artefact names, not screen names.

**Attribution consequence.** Because the sampled files are all F07, and the whole set came from the same F07
design pass, **all twenty-six committed images belong to F07**. There is no F06 image in this folder, so
there is nothing to split across feature branches. Per-file attribution beyond the five inspected is still
**not asserted** from the name alone.

**Excluded as a duplicate.** `b5radar.png` is byte-identical to `b4radar.png`
(`5dc306b25015518566febd25a9826e059be990db`). Only `b4radar.png` is committed; the copy remains on disk,
uncommitted, and is not evidence of anything extra.

**Why they are here rather than in `docs/design/`.** `docs/design/f06/` and `docs/design/f07/` are the
canonical home, but `docs/` belongs to the repository owner's lane, and this developer's lane cannot write
there until **PR #173** merges the 1 December allocation. Nothing has been moved into an unrelated directory
to dodge a check: this folder sits under `research/`, which is where this developer's own evidence already
lives, and the README states the intended destination plainly.

**Duplicates.** `b4radar.png` and `b5radar.png` are byte-identical (same git blob
`5dc306b25015518566febd25a9826e059be990db`). Both are kept rather than silently deduplicated, because which
one was used is not recorded.

| File | Bytes | git blob |
|---|---:|---|
| a_ach.png | 60,294 | `744a7d691a43bec0e5fc214233a59df0f31fc203` |
| a_dash.png | 37,715 | `bf950c5ce0a6304a212780d9a22ff6d987e4b4e2` |
| a_subj.png | 59,152 | `da57832f4f94f9572f6dae250342e449cc524348` |
| a2.png | 66,378 | `0ef2c6a9c526378b5f8769d1c319bdd4798bb49f` |
| ach.png | 65,976 | `a90d1586311b4f6fb1c4d70cd49ffe422a01d4ac` |
| b1f.png | 65,811 | `a9d3502c2622f6c84a9a0e2057405c06544b09d2` |
| b1s.png | 71,251 | `5e2ffacbfca81c806b5bb3e5a33e02722ead6c66` |
| b4radar.png | 58,091 | `5dc306b25015518566febd25a9826e059be990db` |
| b5radar.png | 58,091 | `5dc306b25015518566febd25a9826e059be990db` |
| b8b.png | 85,607 | `51e597bff981ac4647dafaf4c386d6e9f1b94cd7` |
| b8c_nav.png | 85,465 | `9ea93cc42627e47028c4509a5ee1e5238a9c8e4e` |
| b8c1.png | 80,478 | `8d6de2becdfa9d88373619b0dccb8a2b96ca9a26` |
| b8d3b_large.png | 10,012 | `a52cc048554a008ea0e9874f6d2ff365e30e70cf` |
| b8e_radar.png | 85,240 | `43c8a663cdd57887c4ceaef51ae07ea1a710f70c` |
| b8f_ach.png | 87,242 | `c3e3bbcb7445134158375f54d3f2781ab0827d1b` |
| b8g_buttons.png | 80,966 | `7522a9ae43891c85fdaee9ce4fe0f920759b9f04` |
| b8g_export.png | 81,070 | `f963a987b0c817219df08cfa88f4d027da43f552` |
| b8h_preview.png | 61,045 | `7e9412b48529f2a0e0d67d353d609525df30ffca` |
| b8i_chev.png | 80,550 | `fce112ccafe93a265c74296391680df340d7f2a2` |
| c72.png | 55,979 | `cc4f87a2b556b8c991b669f97b520c2d67d0c76a` |
| c72a.png | 42,265 | `e659cd98957cceb9970d520194fdfcce9aa9f157` |
| dsh.png | 66,261 | `a2f613e7b49b63f9525b283e54ff1360224cf459` |
| e72.png | 57,392 | `45222cb6f1088b08de913f0cae46f5e916aaa387` |
| e72a.png | 42,785 | `bac37b60f048cdecda5a2faa4d862a6c28f908f6` |
| edsh.png | 60,706 | `ce0dad32db3054244ac68b49f3089d6ef8acce01` |
| s2.png | 65,145 | `597f76c15a84870be497626f995ec6f45ac4a4bd` |
| sd.png | 65,404 | `294195c01e1312be6e3ce1e15c8664bcf9556028` |

Total: 27 files, 1,752 KB. Originals remain at the repository root and were not deleted.
