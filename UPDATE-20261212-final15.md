# Hosei final15 (2026-12-12)

Use this package only. final14 and earlier: do not push.

- Web: master79 (preview live). Includes master78 splash native hold
  (illustration instant -> timetable, no minimum display, no solid
  orange) plus grading split display (__splitGrading, team deploy
  2026-12-12 03:34 JST).
- Native: identical to final14. @capacitor/splash-screen hold,
  CapacitorHttp enabled: false (login gate, do not re-enable).
- sw.js stamped 8e5424efc9.

Real-device checks after build: Google + Apple login first,
illustration -> instant timetable with no solid orange, timetable
unchanged across repeated launches, task tab, search typing.
