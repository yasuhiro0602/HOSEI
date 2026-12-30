#!/usr/bin/env bash
# Refresh native/www/ from the master web build in the parent folder.
# Mirrors the asset set of the HOSEI repo root (master19), EXCEPT:
#   - sw.js is intentionally NOT copied (service workers are not used
#     inside Capacitor; see README.md).
#   - manifest.webmanifest is intentionally NOT copied (PWA manifest is
#     ignored by the native shells; see README.md).
#   - splash.jpg IS copied (since master72, 2026-12-11): the web splash
#     shows the same campus illustration as the native LaunchScreen
#     (index.html preloads splash.jpg from the bundle root). Without it
#     the splash falls back to a solid-orange screen. The native launch
#     image itself still lives in assets/splash.jpg and is regenerated
#     into the platform projects by @capacitor/assets.
#   - No leaflet/ in Hosei (the real map is new work, not a Sophia port).
#   - plan-meta.js IS copied (since master54, 2026-12-09): the course-detail
#     plan normalization loads it at runtime, so it must ship in the bundle.
#   - plan-module.js and i18n-en.js ARE copied (since master64, 2026-12-09):
#     they were extracted from index.html into deferred external files;
#     without them the course-plan module and language switch break.
#   - courses-boot.js IS copied (since master69, 2026-12-10): the boot
#     chain loads it instead of courses-light.js (index of all course
#     codes + this device's needed subset). courses-light.js is still
#     copied as well: the app loads it on demand (search / detail /
#     registration) from the bundle, so it must ship too.
set -euo pipefail

APP_DIR="$(cd "$(dirname "$0")/.." && pwd)"   # HOSEI repo root
WWW_DIR="$(cd "$(dirname "$0")" && pwd)/www"

mkdir -p "$WWW_DIR/icons"

cp "$APP_DIR/index.html"            "$WWW_DIR/index.html"
cp "$APP_DIR/terms.html"            "$WWW_DIR/terms.html"
cp "$APP_DIR/privacy.html"          "$WWW_DIR/privacy.html"
cp "$APP_DIR/courses-boot.js"       "$WWW_DIR/courses-boot.js"
cp "$APP_DIR/courses-light.js"      "$WWW_DIR/courses-light.js"
cp "$APP_DIR/courses-rich-1.js"     "$WWW_DIR/courses-rich-1.js"
cp "$APP_DIR/courses-rich-2.js"     "$WWW_DIR/courses-rich-2.js"
cp "$APP_DIR/courses-rich-3.js"     "$WWW_DIR/courses-rich-3.js"
cp "$APP_DIR/courses-rich-4.js"     "$WWW_DIR/courses-rich-4.js"
cp "$APP_DIR/courses-rich-5.js"     "$WWW_DIR/courses-rich-5.js"
cp "$APP_DIR/courses-rich-6.js"     "$WWW_DIR/courses-rich-6.js"
cp "$APP_DIR/courses-rich-7.js"     "$WWW_DIR/courses-rich-7.js"
cp "$APP_DIR/plan-meta.js"          "$WWW_DIR/plan-meta.js"
cp "$APP_DIR/plan-module.js"        "$WWW_DIR/plan-module.js"
cp "$APP_DIR/i18n-en.js"           "$WWW_DIR/i18n-en.js"
cp "$APP_DIR/splash.jpg"           "$WWW_DIR/splash.jpg"
cp "$APP_DIR/icons/icon-192.png"    "$WWW_DIR/icons/icon-192.png"
cp "$APP_DIR/icons/icon-512.png"    "$WWW_DIR/icons/icon-512.png"
cp "$APP_DIR/icons/icon-180.png"    "$WWW_DIR/icons/icon-180.png"

echo "www/ refreshed:"
ls -la "$WWW_DIR" "$WWW_DIR/icons"
md5sum "$WWW_DIR/index.html"
