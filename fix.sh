#!/bin/bash
set -e
cd /home/runner/workspace
R=https://raw.githubusercontent.com/bigperro305-lab/bigperro-christmas-deploy/main
curl -sL $R/hotfix.b64 | base64 -d > /tmp/xmas-hotfix.tar.gz
echo '92c1de32beb55e62245184c3548052f2ef3b0ad7da848df0d4e60fb4ca38a4e0  /tmp/xmas-hotfix.tar.gz' | sha256sum -c
rm -rf /tmp/xmas-hotfix && mkdir -p /tmp/xmas-hotfix && tar -xzf /tmp/xmas-hotfix.tar.gz -C /tmp/xmas-hotfix
cp -a /tmp/xmas-hotfix/public/. artifacts/bigperro/public/
python3 - <<'PY'
p = "artifacts/bigperro/src/pages/LandingPage.tsx"
s = open(p).read()
s2 = s.replace('href="/christmas/"', 'href="/christmas/index.html"')
if s2 != s:
    open(p, "w").write(s2)
    print("PATCHED_LANDING")
else:
    print("LANDING_ALREADY_OK")

h = "artifacts/bigperro/index.html"
hs = open(h).read()
marker = "XMAS-REDIRECT-2026"
snip = '<script>/*XMAS-REDIRECT-2026*/(function(){var p=location.pathname;if(/^\\/christmas(\\/[a-z0-9-]*)?\\/?$/.test(p)){var t=p.replace(/\\/?$/,"")+"/index.html";location.replace(t+location.search+location.hash);}})();</script>'
if marker not in hs and "<head>" in hs:
    open(h, "w").write(hs.replace("<head>", "<head>\n    " + snip, 1))
    print("PATCHED_INDEX_REDIRECT")
else:
    print("INDEX_ALREADY_OK")
PY
PORT=20469 BASE_PATH=/ pnpm --filter @workspace/bigperro run build > /tmp/xmas-fix-build.log 2>&1
grep -q '/christmas/index.html' artifacts/bigperro/dist/public/sitemap.xml && grep -q 'XMAS-REDIRECT-2026' artifacts/bigperro/dist/public/index.html && echo XMAS_FIX_OK
