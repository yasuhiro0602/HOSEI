# Hosei final43 (2026-12-19) — final42 + Web master107 (room displays: one line + ellipsis)

Use this package only. final42 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged). Build 42
was already delivered on 2026-12-19 (afternoon), so if final42
was not pushed, the CI run from this package is expected to
produce build 43; if final42 was also pushed, build 44.

## The change vs final42

Bundled Web goes from master106 to master107. The only file
that differs from final42 is index.html (plus this UPDATE
document): native code (Swift, plist, config), all other Web
assets, and sw.js are byte-identical to final42 (full-tree
diff and zip CRC comparison confirm).

master107 (preview #151) carries two instructions from
Yasuhiro (via the hub, 2026-12-19), folded into this single
package:

1. Grading colours, unified plan v3 — checked, no change:
   SEGCOLORS first five are already
   #00B8A9 / #8358F5 / #F0408C / #FF9F1C / #34A853 in this
   order (they arrived with the team deploy #149 / master105),
   colours 6+ are untouched, and the grading-legend % text
   carries no inline colour (the dot keeps its colour).
   Verified on the actual master106 values; nothing to change.

2. Room labels in cells: one line, ellipsis, never overflow:
   On device (Tama campus) a room label such as
   "経済204（情報実習室）" wrapped onto two lines and spilled
   out of its timetable cell. Cause: the rm-f3/rm-f4 width
   classes deliberately wrapped long labels
   (white-space:normal + overflow-wrap:anywhere +
   word-break:break-all). master107 adds one style block
   (#room-oneline, right after #room-fit) that gives every
   room display nowrap + overflow:hidden +
   text-overflow:ellipsis and overrides the rm-f3/rm-f4
   wrap rules to nowrap. Covered surfaces: timetable grid
   (normal and on-demand cells), the credit-review grid
   (#review-body), the friend timetable, the admin user
   timetable, the timeline sub-line (.tl-ev-sub) and the
   day-list sub-line (.dl-sub, where combined entries such
   as "teacher ・ room" also collapse to one line + "…").
   The rm-f2/f3/f4 font sizes and the room-fit max-width
   (calc(100% - 10px)) are unchanged. Course detail keeps
   showing the full room text, as before. No JavaScript
   changes: the diff vs master106 is this single CSS block.

## Verification (desk)

- harness107 (new): 140/140 PASS — SEGCOLORS v3 values and
  legend checks; jsdom computed-style cascade for every
  room surface x width class (nowrap / hidden / ellipsis,
  max-width kept, font sizes unchanged vs master106);
  master106 reproduces the wrap behaviour (A/B); a width
  model using the app's own roomCls metrics shows the real
  example (87px of text vs ~44px available in a 62px cell)
  needed 2 lines on master106 and is one line + ellipsis
  on master107. jsdom does no layout, so the final visual
  check is on device.
- Regression on master107: harness93 31/31, harness97
  11/11, harness98 10/10, harness99 8/8, harness100 6/6,
  harness103 room-chip 60/60, harness104 annual suite
  53/53, harness106 (profile-save / room-fit / #402) 23/23.
  (harness104 also shows the same 3 known A/B-baseline
  notes as the final42 run: the master105 baseline already
  contains the annual fix, so the "old bug" expectations
  fail on the baseline side — not master107 failures.)
- Inline-script syntax: same result as master106
  (26 scripts, no new errors).
- Preview served bytes match master107 (index MD5 x3);
  production Worker untouched.

## Still pending (device gates, as before)

- Google + Apple login on the new build.
- Auto-attendance proof on a real class day.
- On-device look at the room labels (long room names on
  the Tama grid staying on one line) and the profile-save
  fix from final42.
