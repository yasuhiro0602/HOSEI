# Hosei final42 (2026-12-19) — final41 + Web master106 (team #149 palette / profile-save fix / room-chip margins)

Use this package only. final41 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged; the 1.0.2
train has not been submitted for review). Build 41 is already
delivered, so the CI run is expected to produce build 42.

## The change vs final41

Bundled Web goes from master104 to master106. The only file
that differs from final41 is index.html (plus this UPDATE
document): native code (Swift, plist, config), all other Web
assets, and sw.js are byte-identical to final41 (full-tree
diff and zip CRC comparison confirm).

master105–106 are cumulative Web-only changes, live on the
preview Worker (master106 = preview #150):

1. master105 (preview #149, team deploy) — grading palette:
   SEGCOLORS first five colours changed to
   #00B8A9 / #8358F5 / #F0408C / #FF9F1C / #34A853 and the
   grading-legend % text no longer carries an inline segment
   colour (the dot keeps its colour). This is the same change
   as Sophia production #402; it reached Hosei via the team's
   own deploy and is included here unchanged.
2. master106 (preview #150) — two fixes:
   - Profile save: the @ID format check now runs only when
     the @ID was actually edited (same shape as Ritsumeikan
     v89). Accounts whose stored @ID is empty or outside the
     current format can again save other fields (name, photo,
     etc.); an untouched @ID is kept exactly as stored. Saving
     with no @ID set shows a short notice toast instead of
     blocking the save. Changing the @ID still validates the
     new value.
   - Room chip margins: the room-fit max-width rule
     (calc(100% - 10px), the Sophia #401 shape) now also
     covers the credit-review grid (#review-body), the one
     timetable-style grid it was missing from. The main grid,
     friend sheet and admin view were already covered; the
     rm-f2/f3/f4 width classes are unchanged.

## Verification (desk)

- harness106 (new): 23/23 PASS — profile-save cases (empty
  @ID, invalid-format stored @ID, changed-to-invalid still
  rejected, changed-to-valid, normal account, clearing the
  @ID) against master105 (bug reproduced) and master106;
  room-fit coverage and #402 palette/legend checks.
- Regression on master106 extractions: harness93 31/31,
  harness97 11/11, harness98 10/10, harness99 8/8,
  harness100 6/6, harness103 room-chip 60/60,
  harness104 annual suite 53/53.
- Inline-script syntax: same result as master105
  (26 scripts, no new errors).
- Preview served bytes match master106 (index MD5 x3).

## Still pending (device gates, as before)

- Google + Apple login on the new build.
- Auto-attendance proof on a real class day.
- On-device look at the profile-save fix (an account with an
  unset/invalid @ID saving other fields) and the review-grid
  room chips.
