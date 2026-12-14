# Hosei final26 (2026-12-14) — ALL-IN-ONE package + Swift build fix

Use this package only. final25, final23, final22, final21, final20 and
earlier: do not push. (final24 was never built as a separate package;
its work is item (1) below, folded into this one package as instructed.)
Version stays 1.0.1 (MARKETING_VERSION unchanged).

## final26 change (ONLY change vs final25): CampusFencePlugin.swift build fix

final25 was pushed and its GitHub build FAILED in the Archive step:
SwiftCompile of CampusFencePlugin.swift failed (3 failures, exit code
65). Cause: the CLMonitor code (master89/final23) was written inline
in the plugin class, which targets iOS 15:
- the CLMonitor type was named from Task closures inside
  runtime-guarded (but not availability-annotated) plugin methods,
  and @available async methods were called from those closures;
- `record.lastEvent` was optional-bound (`if let last =
  record.lastEvent`), but lastEvent is non-optional in the iOS 17
  SDK, so the conditional binding does not compile;
- `try?` was put on `monitor.add`, which is non-throwing.
This is the same failure Sophia hit in round 55 and fixed in round
56/57. final26 applies that proven isolation to Hosei: ALL CLMonitor
API interaction now lives in a separate `@available(iOS 17.0, *)`
helper class (CampusMonitorHelper, end of the same file); the plugin
class never names the CLMonitor type, never awaits, and only hands
plain values to/from the helper. The throwing events stream is
consumed with `for try await` inside do/catch (the pattern Komazawa's
build failed on). Function and spec are IDENTICAL to final25 —
multi-condition monitoring, monitorInside/monitorOutside durable
events, and the checkMonitorStates contract are unchanged. Every
other file is byte-identical to final25. Swift compile is confirmed
by the GitHub build of this package (no local swiftc).

Everything below is included in this one package:

## (1) Auto attendance — start-time spec (NEW, master90, Web only)
Yasuhiro's confirmed definition: judgement is at each class's START
time. Inside the judgement area at that instant -> present ("a");
provably outside at that instant -> absent ("x"), auto-recorded too.
- Evidence: native CampusFence already persists fence enter/exit,
  one-shot fixes, stateInside, CLMonitor monitorInside/monitorOutside
  and SLC events with timestamps in UserDefaults (final20-23 work,
  unchanged). The Web side now mirrors every observation into a
  per-day evidence log on-device (localStorage
  hosei-mikata-geoev-v1: observation kind + timestamp only, NO
  coordinates) and reconstructs the state at each start instant:
    in    = precise fix (<=250 m) inside the judgement areas
    out   = precise fix outside / CLMonitor outside confirmation
            (outside the fence = outside the judgement areas)
    enter = fence entry (before it, the device was outside)
    exit  = fence exit (after it, the device is outside)
    sin   = stateInside / monitorInside (inside the fence then)
- Judgement runs after each period ends, on every event drain, fix,
  launch and foreground return, so sessions are settled retroactively
  even if the app was closed or in another tab at the time. If later
  evidence completes and flips a verdict, only the untouched AUTO
  record is revised (manual fixes and deletions are never overridden;
  attDel / manual-record / per-course OFF / on-demand / no-class-day /
  plan-cap guards all unchanged).
- ALIGNED WITH SOPHIA ROUND55 (master93, #389): the judgement now
  works on stay intervals built from the observations (opened by
  in / enter / sin, closed by out / exit). A stay interval that
  contains the start instant T records present. An interval with
  no recorded exit stays valid until lastInside + 60 minutes
  (never extrapolated beyond that).
- ABSENCE LINE = geoAbsentTrustOK (the confirmed rule, replacing
  the master90 proof-based line): an absence is written ONLY when
  the location permission is "Always" AND presence evidence
  exists at or before T that day — or a stay starts after T but
  before the period ends (late entry, including stays started by
  a fix or a monitor confirmation). With no data, or without the
  Always permission, NEITHER present nor absent is written.
  Coarse fixes (>250 m) now leave an "ev" timestamp: never proof
  of inside/outside, but they count as presence evidence for the
  trust check (same as Sophia's evidenceTimes).
- Judging hygiene (master93): target courses' details are loaded
  via __ensureDetail before judging (the plan-cap guard needs
  plan data); drains are batched so judging runs once on the
  complete evidence, not per event; an auto record whose basis
  is later removed by completing evidence is withdrawn (manual
  records and user deletions are never touched). The evidence
  log is keyed per account (auth uid), so observations from
  another account on the same device never judge — CLMonitor
  confirmations flow into the same log and are account-separated
  the same way.
- Differences vs the master85-89 stay-overlap model: arriving
  after the start records ABSENT instead of present; a stay that
  starts during the period (fix or monitor confirmation, no
  entry event) is a late entry and records ABSENT; a lone entry
  now records present when T falls within entry + 60 minutes.
- Display: auto absences show as 欠席（自動） with the absence chip
  colour; the plan-list note now reads 位置情報の記録で埋まった回.
- No native change for this item: CampusFencePlugin.swift is
  byte-identical to final23. No "keep the app alive" wording anywhere.

## (2) Admin dashboard — user detail (master86, in lineage)
The dashboard's 新しいユーザー rows are tappable buttons; tapping one
opens the admin user-detail panel for that user (admuOpenUser).
Verified present in the final25 index.html (data-dash-user rows +
dashboard click handler + detail panel).

## (3) Admin dashboard — period switch (master86, in lineage)
Aggregate period chips 今週／今月／全期間 (dashPeriod week/month/all,
dashPeriodSegHTML) switch the dashboard aggregates. Verified present
in the final25 index.html.

## (4) Course-add category filter (master87, in lineage)
Hosei has no curriculum-category field in its syllabus data, so the
filter uses the real 授業形態 (form) values: filter chips on the
add-course screen (addFormFilter / data-aform / addFormKey) with
per-card form badges. Verified present in the final25 index.html.

## (5) Timetable weekbar removed (NEW, master90, Hosei only)
Removed display element: #tt-weekbar — the bar at the top-left of the
timetable screen that showed 第N週 (pill .tt-week-pill) plus the
Mon-Sat date range (.tt-week-dates), filled by renderTT(). The HTML
element and the renderTT fill block are removed. Display only:
curWeekFor week calculation, the course-detail week badge
(〜週目 / weekpill), the 今週 highlight, and meeting indexing are
untouched. Leftover .tt-weekbar CSS rules and the snapshot
save/restore weekbar fields remain but are inert (element absent,
all accesses null-guarded).

## (6) Sharing-OFF visibility (NEW, master91)
Spec: sharing OFF means "do not show to other general users" only;
data saving/syncing is maintained and admins are the exception.
- Current OFF behaviour before this change: the master switch OFF
  deleted the sharedCal field from the user's own users doc (so the
  timetable was hidden), but the user's profile was still returned
  by the general friend search — there was no way to distinguish
  "explicitly OFF" from "never published yet".
- Now: OFF also writes shareOff: true on the user's own users doc
  (ON clears it). sharedCal is still deleted on OFF, because the
  users doc is readable by any signed-in user — keeping the
  timetable in it would leak at the data level.
- General discovery paths exclude shareOff users: friend search
  (filterGeneralSearchUsers), the 友達かも suggestions (bridge-side
  skip), and the QR-code lookup (same filter; the QR lookup is a
  search over the same index, so it follows the same rule).
- Admin paths are NOT filtered: admin user search still finds
  share-OFF users, and the admin detail shows them — profile, plus
  the timetable via the existing admin-only fallback that reads the
  user's device-sync data (users/{uid}/private/state, placement
  only, labelled 運営のみ). The detail summary now labels the state
  オフ（本人が共有を切っています）.
- Data saving is maintained: the device-to-device state sync
  (private/state) runs independently of the share setting, so the
  admin fallback keeps working while sharing is OFF.
- Firestore rules: NO change is needed and none is included.
  shareOff lives on the owner's own users doc (owner-writable under
  the current rules), and the admin read of private/state is
  already granted by the published rules (v9 addition, live in
  v10). If those rules were ever rolled back, the admin detail
  falls back to the existing "rules v9 required" hint; no separate
  publication step is part of this package.
- Existing friends are unaffected (they are an established
  relationship, not a discovery path); a share-OFF user's timetable
  still does not show to them because sharedCal is absent.

## (7) Stored-presence recollection at fence registration
(AUTO-PORT of Sophia production #388 round54, master92 -> master93)
Audit of the Hosei code first: at fence-registration completion an
immediate recollection already ran (drainPendingFenceFixes pulls
the persistent event queue and runs the judgement), but the
state/monitor reconciliations (checkRegionStates /
checkMonitorStates) were not fired at that timing, and there was
no second pass - the asynchronously arriving stateInside /
monitorInside confirmations were only picked up at the next
launch or foreground return. master92 added the immediate full
drain (drainNativeGeoEvents) at registration completion plus a
one-shot +6 s pass. master93 then replaced that one-shot timer
with Sophia round55's concrete form, presenceLateRetries: when a
drain comes back empty, the full drain is rescheduled up to 3
times (first after 6 s, then every 10 s), and the counter resets
whenever a drain returns events. The registration-completion
drain feeds this chain, so the round54 recollection (#388) is
satisfied by it — immediate pass plus the 6 s first retry.

## Package facts
- Web: master93 = preview #136 (version
  855958f3-2627-46ae-93f9-c24191597e71, deployment
  d11a6f32-eaa1-413e-a3b8-d9f2f7707300; index MD5
  6bec5e13e3ae30f567f0123c783574fa). Lineage: master90 (attendance
  start-time spec + weekbar removal) -> master91 (sharing-OFF
  visibility, 33 diff lines, sharing code only) -> master92
  (item (7) first form, 17 diff lines) -> master93 (round55
  alignment, 238 diff lines, attendance/drain code only).
  No Firebase/Auth/CapacitorHttp lines in any of these diffs.
  sw.js is the stamped template (stamp = index MD5 prefix).
- Native: byte-identical to final23 (whole native/ tree compared).
  capacitor.config.ts byte-identical (CapacitorHttp enabled: false —
  login gate). Firebase config/plist untouched.
- Verified: node harness93 31/31 (round55 matrix: covered stay ->
  present; left before start / morning outside evidence -> absent
  only under Always, nothing under WhenInUse; late entry by entry,
  fix or monitor confirmation -> absent; 60-minute cap and its
  refresh by a later in-fix; coarse fix = trust evidence only;
  account separation of the evidence log; revision flip and
  withdrawal of a baseless auto record; guards: no-class day,
  per-course OFF, manual priority, attDel, dedupe, future dates);
  sharing filter harness 5/5 and source assertions 8/8;
  round55 source assertions 13/13; all 25 inline scripts pass
  node --check; live preview serves master93 (index MD5 matches);
  production untouched (master80).
- Swift compile is NOT verified here (no swiftc); the GitHub build
  is the compile check, as with final20-23 (native is unchanged
  since final23 anyway).

## Real-device checks after build
Google + Apple login first (completion gate). Then:
Absence checks (2, 3) assume location permission is set to
   常に許可 (Always): under the trust rule, absences are
   intentionally NOT recorded when the permission is 使用中のみ.
1. Enter campus before a class, stay through it, leave, open the
   app later -> that session shows 出席 (auto).
2. Arrive on campus only AFTER a class has started (fence entry
   after the start) -> that session shows 欠席 (auto).
3. Be on campus early but leave before the class starts -> 欠席
   (auto).
4. Stay home all day with the app never opened -> no auto records
   (unknown line; nothing is fabricated).
5. Timetable screen: no 第N週 bar at the top-left; course detail
   still shows the week badge and 今週 highlight.
6. Admin account: dashboard period chips switch aggregates; tapping
   a 新しいユーザー row opens that user's detail.
7. Add-course screen: form filter chips filter the list; cards show
   form badges.
8. iOS 17+ force-quit cases from final23 still apply (retroactive
   pickup limits are unchanged and honestly bounded).
9. Sharing: with a test account, turn sharing OFF -> the account no
   longer appears in another account's friend search, suggestions
   or QR lookup; the admin account still finds it in admin user
   search and its detail shows the timetable (from sync data,
   labelled 運営のみ）. Turn sharing back ON -> it appears again
   and the shared timetable shows as before.
10. After (re)enabling location or a fresh install's first launch
    on campus, pending sessions settle without another relaunch
    (the registration-completion recollection, incl. the +6 s pass).
