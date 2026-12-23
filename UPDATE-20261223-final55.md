# Hosei update — final55 (2026-12-23)

Why this package exists: final54 compiled and archived
fine, but Apple rejected the TestFlight upload with
error 90062 — CFBundleShortVersionString [1.0.2] must be
higher than the previously approved version [1.0.2].
Version 1.0.2 passed App Review on 2026-12-22, so its
train is closed to new uploads (same as Musashino and
Ritsumeikan). This package only bumps the version;
everything else is identical to final54.

Changes vs final54:
1. MARKETING_VERSION 1.0.2 -> 1.0.3 (project.pbxproj,
   both configurations; Info.plist follows via
   $(MARKETING_VERSION)).
2. The update notice's own-version constant
   (window.__APP_VERSION) 1.0.2 -> 1.0.3 so it matches
   this build. Web content is otherwise master119,
   unchanged from the final54 reissue.

Contents (same as final54): review-sharing fix (bulk
fetch of the shared reviews on the 口コミ tab, unsynced
local reviews re-sent instead of pruned, empty-teacher
reviews accepted, teacher-filter all-dropped fallback),
Thursday on-demand dead-tap fix (detail opens with basic
data when the rich record is missing; 401 codes), in-app
update notice (Firestore announce/app-version; the doc
does not exist yet, so nothing shows until it is created
at a future release), syllabus faculty filter starts
closed (Sophia #425 port). Native is otherwise
byte-identical to final53/final54; login untouched.
