# Hosei final27 (2026-12-14) — crash fix + round58 alignment

Use this package only. final26 and earlier: do not push.
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## (1) Crash fix — CampusFencePlugin.swift (native, ONLY native change)
Real-device crash (all four universities) audit, most likely cause:
a data race in the CLMonitor helper added in final23/final26 —
start() and reconcile() spawned separate unstructured Tasks that
raced into ensureMonitor(), creating CLMonitor twice and writing
the monitor property concurrently; the event-stream catch block
also raced with start()/stop(). Fixed version (crashfix-20261214):
- All helper state changes serialized with NSLock; monitor creation
  goes through a single shared Task (obtainMonitor()); double
  creation and concurrent writes eliminated.
- Stream-start guard (streamActive) is set synchronously before the
  Task starts; the catch cleanup only clears its own stream.
- Emergency kill switch: if UserDefaults
  "campusFence.monitor.disabled.v1" is true, only the CLMonitor
  path stops (geofences + SLC keep working).
- The diff against final26's Swift is exactly the crashfix.patch
  scope (verified). Cause is the leading candidate, not proven —
  no crash log (.ips) has been obtained yet. Swift compile is NOT
  verified here (no swiftc); the GitHub build is the check.
Note: final26 itself was delivered successfully (Build 29, Apple
mail 2026-12-14 19:40 JST) — the problem is runtime only.

## (2) Task color field removed (master95, Web only)
Aligned with Sophia production #390 round58: the color row and
renderTaskColorPicker are removed from the task sheet entirely.
Saved colors still drive card rendering (TASK_COLORS kept for
display); editing a task writes back its saved color unchanged,
and new tasks use the standard color. Course (subject) color UI
is untouched.
Note: this goes beyond the original Hosei instruction (edit
screen only) — it follows the later round58-alignment order.
Existing colored tasks keep their colors and rendering.

## (3) Usage time: measurement + admin display (master95, Web only)
Investigation first: the only pre-existing record was the daily
activity doc {ts} (opened-that-day flag) — NO duration data
existed anywhere, so measurement is implemented from scratch:
- Client: startUsageTimer(user) at login; 5 s tick counts only
  visible deltas of <= 15 s (sleep/throttle gaps excluded);
  pending seconds flush at >= 30 s, on visibility hidden, and on
  pagehide, as { sec: increment(sec) } with merge into
  users/{uid}/activity/{YYYY-MM-DD}. Write failures carry over.
  recordDailyActivity now writes {ts} with merge too, so ts and
  sec coexist. Foreground-visible time only — background time is
  NOT counted; this is an approximation by design. Guests are not
  recorded. (Hosei guard: stopUsageTimer on logout.)
- Dashboard (利用状況): usage section in round58 form — today's
  total across all users, per-day average over recorded days in
  the last 14 days, measurement-start note; daily detail rows
  include per-day usage time. Admin user detail gains a 使用時間
  section (today / last 7 days / last 30 days / total + last
  recorded day), loaded admin-only; permission-denied shows the
  "Firestore rules v11 required" hint.
- Honest data policy: measurement starts with final27. There is
  no past data and none is fabricated; empty periods show a
  "no records yet" note.
- Firestore rules: the app-side read/write paths are the same
  activity docs the published v10 rules were built for (owner
  write / admin read, same as the existing DAU features). A v11
  rules draft that makes the activity match explicit is kept at
  ~/workspace/hosei-no-mikata/firestore.rules.v11-draft (NOT in
  this package, following the established practice). If the
  dashboard shows the rules hint, publish v11 per the steps in
  that file. Rules publication was NOT performed here.

## Package facts
- Web: master95 = preview #138 (version
  af593deb-743d-4efb-83ed-99303d23690c; index MD5
  7858db9b29ee49370554aaa55479c949). Lineage: master93 (final25/26
  web) -> master94 (first form of items 2/3, preview #137) ->
  master95 (round58 alignment). No auth/login lines in the
  master93 -> master95 diff. sw.js stamped with the index MD5.
- Native: byte-identical to final26 EXCEPT
  CampusFencePlugin.swift (item 1). capacitor.config.ts
  byte-identical (CapacitorHttp enabled: false — login gate).
- Verified: harness95a 13/13 (round58 tracker: 5 s tick, <=15 s
  rule, 30 s flush, hidden/pagehide flush, failure carry-over);
  harness95b 20/20 (jsdom full load: color row gone, edit keeps
  saved color, create = standard color; dashboard usage totals;
  user-detail usage + v11 denied hint); harness94a 23/23 and
  harness94b 14/14 for the first form; all 25 inline scripts and
  the module script pass syntax checks; live preview serves
  master95 (index MD5 match x3, sw.js stamp match); production
  untouched (master80).

## Real-device checks after build
Google + Apple login first (completion gate). Then:
1. Crash: launch the app repeatedly (incl. after force-quit and
   on campus entry) — the launch-time crash should be gone.
2. Task: edit an existing colored task -> color unchanged;
   create a task -> standard color; cards render saved colors.
3. Admin: dashboard shows the usage section (numbers appear only
   after final27 clients have recorded); user detail shows the
   usage section; if the v11 hint appears, publish the v11 rules
   draft (owner task) and re-check.
