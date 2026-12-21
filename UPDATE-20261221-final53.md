# Hosei final53 (2026-12-21) — Web master118: friend timetable grid geometry heal + friend grid colors from the owner's payload + review edit for remote-only reviews in all three entries (supersedes final52)

Use this package only. final52 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged).
final52 was pushed and delivered as build 52 (TestFlight,
confirmed 2026-12-21), so this package produces build 53
if it is the next one pushed.

## The change vs final52

Web: index.html only (master117 -> master118). Every other
Web asset is byte-identical to final52.
Native: NO changes at all. Every native file is
byte-identical to final52 (plugin Swift, capacitor.config,
Info.plist, project files). CapacitorHttp stays OFF,
MARKETING_VERSION stays 1.0.2, the CLMonitor gate stays
closed (clMonitorEnabled = false), login paths untouched.
Deployed to preview as #164 (version
6be32a11-f74d-4ab8-99f8-b492249140dc; rollback = preview
#163, version 0ff94955-1739-4124-b0d8-0db96f5a6f54).
Production Worker untouched (preview only, as always).

## 1. Friend timetable grid: cells too long (device report)

Yasuhiro's report (via the Komazawa chat): on the real
device, a friend's timetable grid renders with cells far
longer than his own grid.

Root cause (reproduced on master117 in a real browser at
440x956, his device condition): the friend grid copies
its row heights from window.__ttGeom, a geometry record
written by renderTT. During startup the layout passes
through transient states (top strip 16px -> 37.11px,
fill height 1044 -> 874); the last startup renderTT ran
while the grid was still 864.5px tall and recorded
cell = 145.39px (correct settled value: 125.95px). That
stale record was never refreshed, so for the whole
session every friend grid was drawn +15.4% too tall.
Measured on master117: own cells 125.95px vs friend
cells 145.39px in the poisoned state; with a fresh
record both are 125.95px — which is why desk checks
that visited the timetable tab first never saw it.

Fix (master118, index.html):
- The geometry computation is factored out as
  __measureTTGeom(). renderTT now records through
  __recordTTGeom(), which also schedules settle
  re-measures at 700ms / 2200ms / 4500ms; if the layout
  has settled by then, the record is corrected.
  Verified: the transient 145.39 record self-heals to
  125.96 within ~2s of boot with no user interaction.
- friendWeekGridHTML additionally prefers a live
  measurement of the own grid at draw time and only
  falls back to the stored record when the own grid is
  not laid out.

Verified at 440x956 (top bar visible, 5 periods + OD):
own grid cells 125.95px, friend grid cells 125.95px —
identical. Friend grid total height 681.8px = own grid
774.5px minus the OD row (90.69px) and one gap: the
friend payload carries no on-demand courses, so the
friend grid has no OD row by design (same as before).
No text overflow observed in the friend cells.

## 2. Friend grid colors

Komazawa's cause (per-code hash coloring) does NOT
exist in Hosei: hueForCode has returned the fixed
Hosei orange index since 2026-12-07 (user request), and
all 9 measured friend cells on master117 were
rgb(230,126,0) = #E67E00. No rainbow in Hosei itself.

But the shared payload carried only
{code, name, day, period, room} — a friend's own color
choices could not be reflected at all. Following the
Komazawa fix shape, master118 now:
- buildSharedCalPayload includes the owner's hueIdx
  and density per course (falling back to hueForCode /
  "deep" when unset);
- the friend grid honors the payload's hueIdx/density
  when present, and falls back to the university
  default (Hosei orange #E67E00, deep) when absent
  (e.g. friends still on older builds).

Verified: payload entries with hueIdx 0/deep render
#981339, hueIdx 1/light renders #F5DDCE, hueIdx 5/std
renders its std color, and an entry without color
fields renders #E67E00.

## 3. Review edit still broken for remote-only reviews

final52 (master117) fixed the my-reviews-list entry.
Re-testing every entry on master117 in a logged-in
state with the user's review present ONLY remotely
(Firestore / __fbSetMyReviews / __fbSetReviews)
reproduced three broken paths:

R1. My-reviews list, review known only via
    __fbSetMyReviews, course in the catalog: edit
    opened a BLANK form (0 stars, empty comment,
    "post" label, submit disabled). crevMineFor never
    searched crevRemoteMine, and the in-catalog branch
    dropped the record it already had.
R2. Course hub: after the remote review arrived, the
    button correctly switched to "edit your review",
    but tapping it rendered the stale pre-arrival form
    — blank again. __fbSetReviews re-rendered the
    section without rebuilding the form state, and the
    click handler rendered the stale form directly.
R3. Reviews tab (口コミ): no edit path existed at all.
    The button always said "write a review", the form
    was always blank, and submitting created a second
    local item next to the user's remote review
    (list went 1 -> 2 items).

Fix (master118, index.html):
- crevMineFor also searches crevRemoteMine.
- openCreview adopts the resolved remote record into
  myReviews, so the editor's submit updates and
  persists that same record (no duplicate).
- The my-reviews edit handler passes its record in
  both the in-catalog and the post-load branches.
- The hub write button now re-opens through
  openCreview (fresh resolution) instead of rendering
  a possibly stale form.
- The reviews-tab detail now detects the user's own
  review in its store (by local id or uid), switches
  the button to the edit label, prefills the form
  (stars, tags, one-liner, grade, comment), and on
  submit replaces that item in place (other local_
  duplicates are folded in), so the count stays 1.

Verified on master118 with the same harnesses:
R1 prefilled (5/4 stars, fail-risk 2, test-diff 1,
remote comment), submit label is the update label,
and the SAME record id is updated (count unchanged).
R2 prefilled (4/5, remote comment), same record
updated. R3 button shows the edit label, form
prefilled, after submit the detail still shows
exactly 1 item with the new values. The local-review
control path (R4) behaves exactly as before, and the
final52 ghost/off-catalog cases still pass.

## Regression harnesses (master118, desk / real browser)

103: 60/60, 104: 58/58, 106: 23/23, 114: 24/24 —
112: 79/80 and 110: 25/27, with failure sets identical
to a same-environment rerun against master117 (only
the pre-existing known failures). OD-row migration
scenarios (5) and the snapshot version-gate check pass
with only the expected master118 version strings.

## Device proof still required (not done by this package)

Install the build from TestFlight, then on the real
device: Google AND Apple login; open a friend's
timetable and compare cell size with your own grid;
friend grid colors match the friend's own colors;
edit your review from each entry (my-reviews list,
course page, reviews tab) when the review was posted
from another device; the "Web master118" marker in
My Page; auto-attendance on a real class day. Nothing
is "fixed" until the device shows it.
