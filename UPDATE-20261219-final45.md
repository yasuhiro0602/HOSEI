# Hosei final45 (2026-12-19) — final44 + profile My Campus: Koganei added (Web master110)

Use this package only. final44 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged). Build 42
was already delivered on 2026-12-19 (afternoon). The CI build
number is max+1, so: if none of final42/43/44 was pushed,
this package produces build 43; if one of them was pushed,
build 44; if two were pushed, build 45; if all three were
pushed, build 46.

## The change vs final44

Only two files differ from final44 (full-tree diff and zip
CRC comparison confirm): index.html and this UPDATE
document. Native code (Swift, plist, config) and all other
Web assets are byte-identical to final44.

### index.html — what happened (Web master110)

Yasuhiro reported on his device (2026-12-19): the profile
edit sheet's "My Campus" (キャンパス) selector has no
Koganei. Root cause, confirmed in the actual code: the
selector is a static button list (#pf-campus) and it only
ever contained two buttons, Ichigaya and Tama. Everything
downstream is generic over the button value — the click
wiring copies data-pfcampus into the draft, the
selected-state rendering compares data-pfcampus against
the stored value, saveProfile stores the draft string
as-is, the local snapshot restore copies profile fields
key-by-key, and the cloud load accepts any non-empty
campus string. There is no value whitelist anywhere, so
the missing button was the whole defect.

Changes (additions only; no JS or CSS changes at all —
every <script> and <style> block is byte-identical to
master109):

1. Added the Koganei button to #pf-campus, after Tama:
   <button data-pfcampus="小金井">小金井</button>.
   The stored value "小金井" matches the campus notation
   used on the data side (the classroom parser's Koganei
   buildings, e.g. 西館（小金井）) and the admin
   announcement-segmentation chips, which already offered
   all three campuses.
2. Same omission on a display surface: the settings
   "Campus" sheet (sheet-set-campus) listed info cards for
   Ichigaya and Tama only. Added the Koganei card (address
   and the three faculties, text taken from the in-app
   Koganei map section). Display only; the settings row
   itself is unchanged.

Cross-checks of every other campus selector in the app:

- Map campus toggles (tab bar and map sheet): all three
  campuses already present.
- Admin announcement segmentation chips: all three
  already present.
- Onboarding sheet: has NO campus field at all by design
  (faculty / department / year only; campus defaults to
  Ichigaya and is changed in profile edit). Not the same
  omission; left unchanged.
- Academic-calendar campus toggle: a two-state switch
  that only shows/hides the Tama note; there is no
  Koganei calendar data behind it. Left unchanged.
- Course search / add filters: no campus filter exists
  (filtering is by course form), so nothing was missing.
- Registration "your affiliation" card: reads the profile,
  has no campus selector of its own.
- Auto-attendance fences / campus judgement: untouched
  (Koganei fences already exist there).

Existing users are unaffected: the change only adds an
option. A stored campus of Ichigaya or Tama behaves
exactly as before (verified), and a profile that already
carries "小金井" (e.g. set on another surface) was never
at risk — the old UI simply could not display it as
selected; the value itself was preserved on save.

master110 is deployed to preview #154; production Worker
untouched by Julian.

## Verification (desk)

- Live base re-fetched in full (base-20261219-2159) and
  confirmed byte-identical to master109 (preview #153);
  latest version re-checked as #153 immediately before
  the master110 deploy. Preview #154 served index MD5
  verified x3 = master110 (8612150e52bfa95bda8db7a280e46255).
- harness110: 26/26 PASS. On master109 it reproduces the
  gap (only 2 buttons; a stored Koganei value shows no
  selected button). On master110, running the REAL
  extracted code (click wiring, pfRenderSegs, saveProfile)
  under jsdom: Koganei click -> draft = 小金井 with the
  selected state on the Koganei button only; save ->
  profile.campus = 小金井; snapshot JSON round-trip with
  the real generic restore copy keeps 小金井; Ichigaya /
  Tama selections and round-trips unchanged.
- Native audit (final45 stage = final44 stage except
  index.html):
  - capacitor.config.ts byte-identical to final44;
    CapacitorHttp enabled: false (LOGIN GATE comment).
  - Info.plist parses; CFBundleDevelopmentRegion=ja,
    CFBundleLocalizations=[ja, en]; URL scheme matches
    REVERSED_CLIENT_ID of the real GoogleService-Info.plist.
  - project.pbxproj MARKETING_VERSION = 1.0.2.
  - CLMonitor gate unchanged (clMonitorEnabled = false);
    Swift byte-identical to final44.
- Clean-expand sync check: native/sync-www.sh run on the
  expanded zip produces a complete www (18 files);
  www/index.html, www/terms.html and www/privacy.html
  MD5s match master110.

## Carried over from final44 (still true)

- The bundled terms are the unified "A + Guideline 1.2
  clause" text (Article 13 added). Article 13 refers to
  an in-app report feature and a user block feature that
  do NOT exist in the Hosei app yet (only the general
  feedback form exists). See UPDATE-20261219-final44.md
  in the final44 package for the full note; the gap is
  unchanged by this package.

## Still pending (device gates, as before)

- Google + Apple login on the new build.
- Auto-attendance proof on a real class day.
- On-device look at the room labels (final43), the
  profile-save fix (final42), and Koganei now selectable
  in profile edit (this package).
