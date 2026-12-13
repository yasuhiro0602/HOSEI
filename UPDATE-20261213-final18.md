# Hosei final18 (2026-12-13)

Use this package only. final17 and earlier: do not push.
(final16/final17 were never pushed; everything in them is included here.)

- Web: master84 (preview #127). Includes master83 (consultation
  desk-info fixes, external-service block), master80 location
  coarse-fix, master79 grading split, master78 splash native hold,
  plus NEW in master84:
  * "設定を開く" (open Settings) button on the map tab when location
    is denied / not obtained yet, and permanently in My Page geo
    settings next to the permission-status label. Not on the
    timetable home. Native app only (hidden on web).
  * When-In-Use -> Always upgrade: explanation card on the map tab
    (reason first); the iOS upgrade prompt is requested only after
    the user taps "常に許可にする". "あとで" suppresses the card for
    14 days without consuming the one-time prompt; once prompted,
    the card never returns (Settings button remains).
- Native: permission dialogs in Japanese (ja localization from
  final17). CampusFence plugin gains openAppSettings and
  requestAlwaysAuthorization (Swift compile NOT verified here;
  verified by the GitHub build). CapacitorHttp enabled: false
  unchanged (login gate, do not re-enable). Firebase config/plist
  untouched. MARKETING_VERSION still 1.0.
- sw.js stamped 9b7500f29e.

Real-device checks after build: Google + Apple login first, then
location/camera permission dialogs in Japanese (fresh install or
reset permission), map at home with location ON (out-of-range, not
"position not obtained"), denied state -> "設定を開く" opens this
app's Settings page, When-In-Use -> map -> explanation card ->
upgrade prompt -> Always, My Page geo settings status label +
button, illustration -> instant timetable with no solid orange,
timetable unchanged across repeated launches.
