#!/usr/bin/env bash
# run from apps/roag; every web asset is local, including CanvasKit and fonts.
set -euo pipefail
base="${1:-/roag/}"
case "$base" in
  /*/) ;;
  *) echo 'The base path must start and end with /.' >&2; exit 2;;
esac
flutter_bin="${FLUTTER_BIN:-flutter}"
"$flutter_bin" --version --machine | python3 -c '
import json,sys
v=json.load(sys.stdin)
if v["frameworkVersion"] != "3.50.0" or not v["dartSdkVersion"].startswith("3.14."):
 raise SystemExit("This release requires Flutter 3.50.0 / Dart 3.14.x.")
'
"$flutter_bin" build web --release --base-href "$base" --no-web-resources-cdn --output build/release-web
rm -rf build/site
mkdir -p build/site/settlement
cp -a build/release-web/. build/site/
touch build/site/.nojekyll
cat > build/site/settlement/index.html <<'HTML' # old /settlement/ links redirect to the root
<!DOCTYPE html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta http-equiv="refresh" content="0;url=../"><title>ROAG</title><body><a href="../">Play ROAG</a></body></html>
HTML
printf 'Built release with base path %s in build/site/\n' "$base"
