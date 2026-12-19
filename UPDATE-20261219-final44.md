# Hosei final44 (2026-12-19) — final43 + terms unified to "A + Guideline 1.2 clause" (Web master109)

Use this package only. final43 and earlier: do not push.
Version stays 1.0.2 (MARKETING_VERSION unchanged). Build 42
was already delivered on 2026-12-19 (afternoon). The CI build
number is max+1, so: if neither final42 nor final43 was
pushed, this package produces build 43; if one of them was
pushed, build 44; if both were pushed, build 45.

## The change vs final43

Only two files differ from final43 (full-tree diff and zip
CRC comparison confirm): terms.html and this UPDATE
document. Native code (Swift, plist, config), index.html
and all other Web assets are byte-identical to final43.

### terms.html — what happened

- On 2026-12-19 20:29 JST the team deployed a full rewrite
  of the terms to the live Web (preview #152, also on
  production): the old short version (7 items, 4,867 B)
  became the formal "A" text — Articles 1-12, enacted
  2026-11-30, revised 2026-12-19, 17,610 B. final43 still
  bundled the OLD short terms; this package bundles the
  new A text, so the in-app terms now match the live Web.
- On top of A, per Yasuhiro's decision to unify the terms
  across all universities as "A + Guideline 1.2 clause",
  ONE article was ADDED (addition only — the A body text
  is untouched, no renumbering): Article 13
  (Inappropriate-content response), placed after Article 12
  and before the contact section. Its text is reused from
  the moderation section of Kwansei master29's terms:
  * The operator takes a no-tolerance stance toward
    objectionable content and abusive behaviour.
  * Users can report a post via the in-app "report"
    feature, and can "block" a user so that user's posts
    no longer appear on their screen.
  * Reports are reviewed in principle within 24 hours;
    violating posts may be removed and the poster's
    account suspended or terminated without prior notice.
  * Repeat or malicious violators may be suspended or
    terminated immediately.
- App name ("法政生のミカタ"), the Hosei theme colour
  (#012169) and the enacted/revised dates were already the
  Hosei values in A and are unchanged.

master109 (this Web) is deployed to preview #153;
production Worker untouched by Julian.

## Important gap to know (features vs terms text)

Article 13 refers to an in-app per-post "report" feature
and a user "block" feature. Checked against the actual
Hosei code (master108/master109 index.html) on 2026-12-19:

- There is NO per-post report feature in the app today:
  the string for it does not appear in index.html, and
  nothing sets the leftover `crevReported` state. The
  i18n dictionary still carries the translation key
  "レビューを通報" (Report review), but no UI uses it.
- There is NO user-block feature either (no block UI or
  blocked-user storage anywhere in the code).
- What does exist is the general feedback form
  (運営への連絡・要望: bug report / request / wrong
  classroom name / other), which is not a per-post report.

So the terms now promise two features the app does not
yet have. The clause was added as decided; closing this
gap needs the report/block features to be built (or the
clause revisited). Flagging here so it is not discovered
by a reviewer first.

## Verification (desk)

- Live base re-fetched in full (base-20261219-2105) and
  confirmed byte-identical to master108 (preview #152);
  latest version re-checked as #152 immediately before
  the master109 deploy.
- master109 vs master108: terms.html only, and inside it
  only the added Article 13 block (7 lines added, 0 lines
  changed or removed).
- Preview #153 served bytes verified x3: terms.html MD5
  matches master109, index.html MD5 unchanged
  (b291f220a55da32e5affc94b86864216), sw.js unchanged.
- Native audit (final44 stage = final43 stage except
  terms.html):
  - capacitor.config.ts byte-identical to final43;
    CapacitorHttp enabled: false (LOGIN GATE comment).
  - Info.plist parses; CFBundleDevelopmentRegion=ja,
    CFBundleLocalizations=[ja, en]; URL scheme matches
    REVERSED_CLIENT_ID of the real GoogleService-Info.plist
    (PROJECT_ID hosei-no-mikata, BUNDLE_ID com.yotuya.hosei).
  - project.pbxproj MARKETING_VERSION = 1.0.2.
  - CLMonitor gate unchanged (clMonitorEnabled = false);
    Swift byte-identical to final43.
- Clean-expand sync check: native/sync-www.sh run on the
  expanded zip produces a complete www (18 files);
  www/terms.html, www/index.html and www/privacy.html MD5s
  match master109.

## Still pending (device gates, as before)

- Google + Apple login on the new build.
- Auto-attendance proof on a real class day.
- On-device look at the room labels (final43) and the
  profile-save fix (final42).
