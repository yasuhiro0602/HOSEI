# Hosei final40 (2026-12-18) — final39 + Web master101 (calendar today fix / disclaimer removal / full-timetable performance)

Use this package only. final39 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged; the 1.0.2
train has not been submitted for review — the CI run produces
the next build number: build 40 is already delivered, so the
next build is expected to be 41).

## The change vs final39

Bundled Web goes from master100 to master101. Everything else
— native code (Swift, plist, config), all other Web assets,
and sw.js — is byte-identical to final39 (full-tree diff and
zip CRC comparison confirm: only index.html, terms.html,
i18n-en.js and this UPDATE document differ).

master101 carries Yasuhiro's bulk request of 2026-12-18
(2 shared items + 1 Hosei-specific item), all Web-only:

1. Academic calendar "today" was frozen at 2026-11-17.
   Three hardcoded spots (initial selection, the today cell
   marker, and the detail label "(今日・シナリオ日)") now all
   read one source, `calTodayStr()` = the device's local
   date. The initial displayed month also follows today's
   month when it is inside the calendar range. Verified with
   the clock pinned at 2026-12-18 and 2027-01-05 (7/7 PASS
   each); master100 fails 5 of the same checks.
2. Disclaimer / "unofficial app" notices removed everywhere.
   index.html: the login-screen and My Page disclaimer
   paragraphs are gone, the six campus-map notes keep their
   campus text but lose the "本アプリは非公式サービスです"
   span, and the about text is now a plain feature
   description. terms.html article 1 matches that wording
   (articles 3 and 6 were left untouched — they are terms
   clauses, not the flagged paragraph; flagged in the work
   notes for a separate decision). i18n-en.js: the 18
   disclaimer translation entries (3 keys x 6 languages)
   were removed. privacy.html had no such text. Syllabus
   course data was NOT touched. After the change, "非公式"
   appears 0 times in the shipped Web files.
3. Full-timetable performance (Hosei-specific). With every
   slot filled (COURSES 18,411 records after arrival), each
   cell lookup scanned the whole catalog and built a string
   key per record; renderTT and the snapshot completeness
   gate each repeated that for all 42 cells, chaining a
   snapshot save after every render — seconds of main-thread
   work per render, so taps queued behind it. Now
   `slotWinners()` scans the catalog once per render (same
   winner rule as the old courseAt), and the snapshot's
   overlay collection goes through an ekey2 index
   (`__coursesByEkey2()`, same scan order / overwrite rule).
   jsdom medians: renderTT 1393.0ms -> 12.2ms,
   __ttExpectedCodes 1493.5ms -> 4.9ms, __save 93.6ms ->
   7.8ms, cell tap -> detail (different course) 110.4ms ->
   26.5ms. Equivalence: the rendered grid HTML is
   byte-identical to master100, expectedCodes match (36),
   and the saved state differs only in the ttAdded
   timestamp.

## Everything from final39 / final38 is included unchanged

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

- Regressions on master101: harness93 31/31, harness97
  11/11, harness98 10/10, harness99 8/8, harness100 6/6.
  harness-startup71: 106 PASS / 6 FAIL, identical to
  master100 (pre-existing stale expectations only).
- Calendar harness: 7/7 PASS at both pinned dates.
- master100 -> master101 diff is index.html / terms.html /
  i18n-en.js only. master101 is live on the preview Worker
  as #144 (served MD5 matches x3).
- This package vs final39: full-tree diff shows only
  index.html, terms.html, i18n-en.js and this UPDATE
  document differ; every native and login-related file is
  byte-identical (zip CRC comparison agrees).
- Completion still requires Yasuhiro's real device on a real
  class day (present AND absent) plus Google+Apple login.
