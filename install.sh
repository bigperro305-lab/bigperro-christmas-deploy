#!/bin/bash
set -e
cd /home/runner/workspace
R=https://raw.githubusercontent.com/bigperro305-lab/bigperro-christmas-deploy/main
curl -sL $R/bundle.b64 | base64 -d > /tmp/christmas-site-bundle.tar.gz
echo 'd32df89d6856d61e8830195bcd3c4230a3a6cab9c3e174e86e1352d33d3e06d5  /tmp/christmas-site-bundle.tar.gz' | sha256sum -c
TS=$(date +%Y%m%d-%H%M%S); echo $TS > /tmp/xmas.ts; mkdir -p /tmp/xmas-backup
tar -czf /tmp/xmas-backup/public-$TS.tar.gz -C artifacts/bigperro public
cp artifacts/bigperro/src/pages/LandingPage.tsx /tmp/xmas-backup/LandingPage.tsx.$TS
rm -rf /tmp/xmas-stage && mkdir /tmp/xmas-stage && tar -xzf /tmp/christmas-site-bundle.tar.gz -C /tmp/xmas-stage
OV=$(cd /tmp/xmas-stage/public && for f in $(find . -type f | sort); do [ -e /home/runner/workspace/artifacts/bigperro/public/$f ] && echo $f; done | grep -v -e '^./sitemap.xml$' -e '^./robots.txt$' || true)
if [ -n "$OV" ]; then echo "XMAS_STOP unexpected overwrite: $OV"; exit 1; fi
cp -a /tmp/xmas-stage/public/. artifacts/bigperro/public/
echo FILES_OK
if python3 /tmp/xmas-stage/tools/apply_homepage_christmas_banner.py --root /home/runner/workspace --dry-run | grep -q 'DRY RUN OK'; then
  python3 /tmp/xmas-stage/tools/apply_homepage_christmas_banner.py --root /home/runner/workspace
  rm -f artifacts/bigperro/src/pages/LandingPage.tsx.bak-xmas*
  echo "RIBBON_COUNT $(grep -c XMAS-2026 artifacts/bigperro/src/pages/LandingPage.tsx)"
else echo RIBBON_SKIPPED; fi
if PORT=20469 BASE_PATH=/ pnpm --filter @workspace/bigperro run build > /tmp/xmas-build.log 2>&1; then
  test -f artifacts/bigperro/dist/public/christmas/index.html && test -f artifacts/bigperro/dist/public/music/gods-winner.html && grep -q 'bigperro.com/christmas/' artifacts/bigperro/dist/public/sitemap.xml && echo XMAS_BUILD_OK
else
  tail -20 /tmp/xmas-build.log; echo XMAS_BUILD_FAILED_ROLLING_BACK
  python3 /tmp/xmas-stage/tools/apply_homepage_christmas_banner.py --root /home/runner/workspace --revert || cp /tmp/xmas-backup/LandingPage.tsx.$TS artifacts/bigperro/src/pages/LandingPage.tsx
  PORT=20469 BASE_PATH=/ pnpm --filter @workspace/bigperro run build > /tmp/xmas-build2.log 2>&1 && echo XMAS_BUILD_OK_PAGES_ONLY || echo XMAS_BUILD_FAILED
fi
