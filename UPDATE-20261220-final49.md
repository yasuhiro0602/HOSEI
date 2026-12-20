# Hosei final49 (2026-12-20) — Web master114: top bar shows period + room only (supersedes final48)

Use this package only. final48 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged). Build 42
was already delivered on 2026-12-19 (afternoon). The CI build
number is max+1, so: if none of final42–48 was pushed, this
package produces build 43; add +1 for each of them that was
pushed (all seven pushed -> build 50).

## The change vs final48

Web: index.html only (master113 -> master114). Every other
Web asset is byte-identical to final48, and native code
(Swift, plist, config) is byte-identical to final48.
Deployed to preview as #159 (rollback = preview #158,
version fba38674-ba89-4101-84a7-d5a953641639).

### Top bar (next-class strip): period + room number only

Yasuhiro's all-university instruction: the bar above the
timetable no longer writes anything it used to write — no
course name, no weekday/time, no location chip
("キャンパス内" / "キャンパス外"). It now shows only the
target class's period ("○限") and its room number.

- Target selection is unchanged in shape: while a class is
  in session, that class; during breaks (and before/after
  classes) the NEXT class — so in break time the bar shows
  the next class's period and room (Yasuhiro's follow-up
  instruction, 2026-12-20). Next-class search still skips
  cancelled classes.
- One adjustment forced by the new format: if the class in
  session is cancelled that day, it is no longer the target
  (the old bar showed its name with "（休講）"; a bare
  period + room would point at a room for a class that is
  not held). The bar falls through to the next class.
- Room text uses the same cellRoom form as the grid cells
  (e.g. 市BT‐0805, 経済115). Placeholder rooms ("未定" etc.,
  via the existing roomNoneCls test) and long guidance
  strings that are not room numbers ("…で確認" / "…を参照",
  display width > 13 by the roomCls measure) are not shown;
  the bar then shows the period only.
- No target (Sunday, or no class today / any more in the
  next 6 days): the old text messages ("今日の授業は
  ありません" / "今日の授業は終わりました") are gone too;
  the bar hides itself, matching the bar's existing
  no-class empty state.
- The geo-chip element was removed from the bar (it lived
  only there), so the on-campus chip no longer appears on
  the timetable screen. Location-based auto-recording and
  the settings screens are unchanged; renderGeoChip simply
  no-ops without the element.
- Tap behaviour kept: tapping the bar still opens the
  target course's detail (setNsTarget wiring untouched).
  Tooltips (title attributes) carry only the displayed
  text, never the course name.

## Verification (desk)

- New functional harness (verify114-20261220/
  harness114-nextstrip.js), 24/24: extracts the real
  renderNextStrip / findNext / periodNow / cellRoom /
  roomNoneCls / nsRoomText from master114 and runs them
  against a fixed clock and fixture timetable — in-class
  (1限 + 市BT‐0805), break time 10:35 and lunch 12:30
  (next class 3限 + 経済115), in-class 3限, no-room class
  (period only), guidance-string room (period only),
  after-hours (next day 2限 + room), cancelled current
  class (falls through to next), Sunday (bar hidden);
  and across all cases the output contains no course
  title, no campus text, no weekday, no clock time.
  Static checks: no id="geo-chip" element remains;
  renderNextStrip references no title rendering.
- Regression harnesses on master114: harness104 58/58,
  harness103 60/60, harness106 23/23, harness112 79/80
  (the one failure asserts the removed "anyToday" line of
  the old strip text logic is unchanged from master111 —
  that line existed only inside the old "今日の授業は
  終わりました" branch that this change intentionally
  replaces with hiding the bar; all five-period checks
  themselves pass).
- Diff master113 -> master114 is confined to index.html:
  the strip HTML line, the strip spec comment,
  nsRoomText, and renderNextStrip. All other files
  byte-identical.
- Live preview #159: served index MD5 matches master114
  three times in a row (6b0b56a3c86d7ff843aaca90c33b9cc7);
  sw.js VERSION = 6b0b56a3c8. Production untouched.
- Native audit: capacitor.config.ts CapacitorHttp
  enabled:false (byte-identical to final48), Info.plist
  region ja / localizations [ja, en], URL scheme matches
  GoogleService-Info.plist REVERSED_CLIENT_ID,
  MARKETING_VERSION 1.0.2, CLMonitor gate off.

## Still device-gated (unchanged)

Google + Apple login on the new build; real-class-day
auto-attendance proof; the new top bar on a real device.
