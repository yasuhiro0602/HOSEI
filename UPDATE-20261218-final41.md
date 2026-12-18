# Hosei final41 (2026-12-18) — final40 + Web master104 (SEO / room chip / annual-course semester split)

Use this package only. final40 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged; the 1.0.2
train has not been submitted for review — the CI run produces
the next build number: build 41 is already delivered, so the
next build is expected to be 42).

## The change vs final40

Bundled Web goes from master101 to master104. Everything else
— native code (Swift, plist, config), all other Web assets,
and sw.js — is byte-identical to final40 (full-tree diff and
zip CRC comparison confirm: only index.html, terms.html,
privacy.html and this UPDATE document differ; i18n-en.js is
unchanged between master101 and master104).

master102–104 are cumulative Web-only changes, all already
live on the preview Worker (master104 = preview #148):

1. master102 (preview #145) — Web SEO maximisation, head
   only, no behaviour change. index.html: expanded title,
   description / keywords / robots / canonical, Apple Smart
   App Banner (app-id=6843894319), OGP / Twitter Card, and a
   MobileApplication JSON-LD block. privacy.html and
   terms.html: description / canonical / OGP meta added.
2. master103 (preview #147) — room chip fix (port of Sophia
   production #399). When a course has no room, the empty
   room label is no longer rendered; applied at all six
   render sites. Desk-verified: harness103-roomchip 60/60
   (master102 reproduced the empty label; master103 renders
   the grid byte-identical to before when rooms are present).
3. master104 (preview #148) — annual (通年) courses split by
   semester (port of Sophia production #400). Two courses
   (A0189 / C6745) are now handled as spring/autumn halves
   for session counts, per-date session lookup, attendance
   recording range, and plan filtering. Desk-verified:
   harness104-annual 58/58 (master103 reproduced the old
   behaviour: 28-session aggregation and autumn dates
   colliding with session 0). Regressions harness93 31/31,
   97 11/11, 98 10/10, 99 8/8, 100 6/6, 103 60/60.

## Everything from final40 / final39 / final38 is included unchanged

- final40: master101 — academic-calendar "today" now follows
  the device date (was frozen at 2026-11-17); disclaimer /
  "unofficial app" notices removed; full-timetable
  performance fix (slotWinners single-scan render,
  renderTT 1393ms -> 12.2ms in jsdom).
- final39: master100's `geoCertainlyInside` — a coarse fix
  (accuracy > 250m) whose whole error circle fits inside a
  judgement circle counts as definite "inside" evidence
  instead of timestamp-only "ev". Sophia round63 items 2
  (catalog-gated ack) and 3 (drain watchdog) were audited
  as not applicable to Hosei's shape; no code added.
- final38: final37's chain-audit fixes A/B/C(b) (native
  queue cap 100->500, judged-only evidence pruning, no
  drain while geo OFF) plus the chainfix2 fixes: accuracy
  band demotes near-circle fixes to "ev" instead of definite
  "outside"; campus-south fence radius 275 -> 330m (building
  19 seam); online-room courses (117) never auto-judged and
  false records withdrawn; drain batch hardened per event;
  guest-key evidence adopted into the account log on load;
  evidence-log per-day cap 300 -> 600.
- Native code is identical to final37 except one stale doc
  comment (queue cap wording). Login paths untouched;
  CapacitorHttp stays OFF; CLMonitor stays gated OFF.

## Not fixed (recorded honestly)

- Period start times use the Ichigaya table for all campuses
  (the app's own research note says Tama/Koganei/Saturday
  differ). No verified per-campus values exist in the app or
  its data, so the table was NOT rewritten on guesswork.
- 43 scheduled courses sit at Yaesu (no GEO circle, no fence).
  Adding one needs source-verified coordinates (standing
  rule: no fabricated coordinates).
- WhenInUse permission cannot relaunch a terminated app
  (iOS platform limit; the settings UI already warns).
- terms.html articles 3 and 6 still contain disclaimer-like
  clauses (attendance accuracy / liability). They were kept
  under the "do not change other clauses" instruction; a
  separate decision is needed if they should also go.

## Verification (desk only — NOT device proof)

- master101 -> master104 full-tree diff is index.html /
  terms.html / privacy.html only. master104 is live on the
  preview Worker as #148.
- This package vs final40: full-tree diff shows only
  index.html, terms.html, privacy.html and this UPDATE
  document differ; every native and login-related file is
  byte-identical (zip CRC comparison agrees). Stage Web
  MD5s match master104 (index 8dedd3a97b9e478c67a994e28baaddad,
  terms c3742d936c6bb8de957ab9fe97b63641,
  privacy 08f6d85e807b92c32c4f8b2ea64602ac).
- Clean-unzip sync check: native/sync-www.sh runs clean and
  the produced www/index.html, terms.html, privacy.html
  match master104 by MD5.
- Completion still requires Yasuhiro's real device on a real
  class day (present AND absent) plus Google+Apple login.
