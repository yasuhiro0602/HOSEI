# Hosei final54 (2026-12-22) — Web master119: reviews are now actually shared (reviews tab bulk fetch from the server + unsynced-review backfill + empty-teacher reviews no longer dropped) + dead-tap fix for courses whose detail data is missing (incl. the Thursday on-demand course) (supersedes final53)

Use this package only. final53 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged).
final53 was pushed and its workflow succeeded (build 53),
so this package produces build 54 if it is the next one pushed.

## The change vs final53

Web: index.html only (master118 -> master119). Every other
Web asset is byte-identical to final53.
Native: NO changes at all. Every native file is
byte-identical to final53 (plugin Swift, capacitor.config,
Info.plist, project files). CapacitorHttp stays OFF,
MARKETING_VERSION stays 1.0.2, the CLMonitor gate stays
closed (clMonitorEnabled = false), login paths untouched.
Deployed to preview (version for master119 first cut was
#165, 69ee4744-d2c8-4c86-8876-47f6d3eb21d0, then refreshed
the same day with the round-82 fallback below; served index
MD5 dc9dbefac79a8afd4a20d0c45b2b35a8; rollback = preview
#164, version 6be32a11-f74d-4ab8-99f8-b492249140dc).
Production Worker untouched (preview only, as always).

## Background (device report, via Sophia)

Review counts differed per account (a friend saw 72, Yasuhiro
saw 2, another user saw 4), and with a different account some
courses showed zero comments. The 2026-12-22 code audit of
master118 (review-sharing-audit-20261222.md) confirmed for
Hosei: reviews ARE saved to the shared Firestore `reviews`
collection, but the surfaces that READ them were account-bound:

1. The reviews tab built its whole list from a per-account,
   per-device localStorage cache (own posts + courses that
   account happened to open + tab searches). There was NO
   bulk fetch for the tab, so every account saw a different
   total — exactly the reported symptom.
2. A local review whose Firestore write failed was silently
   kept only on the author's device, and the reconciliation
   in crevReconcileMine later DELETED it (unsynced + 5 min)
   instead of retrying. It never reached other accounts.
3. The per-course loader filtered fetched reviews by exact
   canonical-teacher match, silently dropping reviews stored
   with an empty teacher string. The author still saw them
   (local copy); everyone else did not.

## The fix (master119, index.html only)

1. Reviews tab bulk fetch: new bridge function
   `__fbLoadReviewsTabAll` reads the shared `reviews`
   collection (limit 1000, no server-side orderBy — orderBy
   on clientTs silently excludes documents without it) and
   hands the list to the tab, which ingests it per course
   with the existing reconcile (server-deleted items are
   pruned per course, unsynced local items are kept).
   Triggered when the account resolves and when the tab is
   opened (60 s throttle). The per-account cache remains
   only as a fast first paint.
2. Backfill: `crevReconcileMine` no longer prunes a local
   review that the server has never confirmed; it re-sends
   it once per session via `crevSyncToFirestore` and keeps
   it. Server-confirmed reviews keep the previous prune
   behaviour (cross-device deletes still propagate). The tab
   does the same for its `local_` cache items on bulk load.
3. Empty-teacher reviews are accepted by the per-course
   loader (a genuinely different teacher is still filtered).
4. Sophia round-82 port (hub relay, same day): if the
   teacher filter drops EVERY review for a course, the
   per-course loader falls back to the unfiltered result,
   so a course whose stored teacher strings all differ from
   the catalog still shows its reviews to everyone.
5. Dead-tap fix (device report 2026-12-22, added before this
   package was delivered): 401 course codes are listed in
   the detail-file map but have no entry in the rich data
   files (mostly graduate courses). Tapping one loaded the
   file, found nothing, and silently did nothing — e.g. the
   Thursday on-demand 商法論文指導Ⅱ (X4152, 伊藤 雄司).
   openCourse now opens the detail with the basic data
   (title / teacher / room / credits) when the rich detail
   never arrives. Courses with rich data are unchanged.
6. In-app update notice (hub instruction 2026-12-23, folded
   in before the push): on launch (native app only) the app
   reads the version info in Firestore announce/app-version
   ({ latest, min }; the existing announce rules already let
   signed-in users read it, admins write it — no rules
   change) and compares it with this package's version
   (window.__APP_VERSION = "1.0.2"). If a newer version
   exists, a dialog appears: title 「アップデートのお知らせ」,
   the approved body text, 「アップデートする」 (opens the
   App Store page) and 「後で」. If the current version is
   below min, the dialog is forced (no 「後で」). Pressing
   either button snoozes that version for 24 hours
   (localStorage mikata-update-snooze-v1 — aligned with
   Sophia round82b; storage differs from Sophia's
   version.json because Hosei production is frozen and the
   app reads Firestore, per the hub's "storage that fits
   Hosei's existing setup"). Login/native auth untouched.
   Until the announce/app-version document is created
   (Firebase console, fields latest/min as strings),
   nothing shows.
7. Syllabus faculty filter starts closed (Sophia #425
   round82c port, 2026-12-23, folded in before the push):
   the 学部で絞り込む filter on the syllabus search now
   starts collapsed (facOpen initial value false, one line);
   tapping the header opens it, choosing a faculty closes
   it again — same as before. Verified against a master118
   control (starts open there).

## Desk verification (verify119-20261222/, device-shaped seeds)

- T1: fresh account (empty cache, no own reviews) — after
  bulk load the tab lists the other user's courses, and the
  A4356 detail shows 2 reviews. Control on master118 with
  the same seeds: 0 rows (defect reproduced).
- T2: unsynced local review + per-course fetch without it —
  master119 re-sends it and keeps it. Control on master118:
  not re-sent and pruned (defect reproduced).
- T3 (bridge extraction, real code): a review with an empty
  teacher is now included; a different teacher's is not.
  Control on master118: the empty-teacher review is dropped.
  Fallback scenario: when every stored review has a
  different teacher, master119 returns all of them via the
  fallback; master118 returns an empty list.
- Update notice (harness upd119.js): optional mode shows
  the dialog with both buttons and 「後で」 snoozes the same
  version for 24 h; forced mode (current < min) shows no
  「後で」; same/older latest shows nothing; master118
  control has no such hook. The Firestore read itself uses
  the same getDoc pattern as announce/current.
- Regressions: harness 103 60/60, 104 58/58, 106 23/23,
  114 24/24; 110 25/27 and 112 79/80 with FAIL sets identical
  to master118 (pre-existing only). Review-edit harness
  R1-R4 all pass, same as master118.

## NOT proven on a real device yet

Build 54 on Yasuhiro's device: Google + Apple login, the
reviews tab showing the same totals on different accounts,
My Page marker "Web master119", friend grid, review edit,
auto-attendance on a real class day. Desk evidence only —
do not call this fixed until the device shows it.

Known bound: the tab bulk fetch caps at 1000 reviews
(unordered). Beyond that, per-course fetches still fill in
any course that is opened.
