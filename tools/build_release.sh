#!/usr/bin/env bash
# Builds the release-signed Android App Bundle (for Play) and APK (for direct
# download). The site links to them on the GitHub release (Pages caps files
# at 100 MB, and the APK is bigger).
#   bash tools/build_release.sh
# Reads ignored local signing settings from .env, prompting for a password only
# when KEYSTORE_PASSWORD and GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD are unset.
set -euo pipefail
# Run from PowerShell, bash may put Windows System32 (whose find.exe differs)
# ahead of its own tools; prefer the Unix ones.
export PATH="/usr/bin:/bin:$PATH"
cd "$(dirname "$0")/.."

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

GODOT="${GODOT:-$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
KEYSTORE="${KEYSTORE:-}"
if [[ -z "$KEYSTORE" ]]; then
  for k in "$HOME/keystores/cracked-release.keystore" /c/msys64/home/"$USERNAME"/keystores/cracked-release.keystore; do
    [[ -f "$k" ]] && KEYSTORE="$k" && break
  done
fi
[[ -f "$KEYSTORE" ]] || { echo "Release keystore not found. Re-run with KEYSTORE=/path/to/cracked-release.keystore"; exit 1; }
[[ -f "$GODOT" ]] || { echo "Godot not found. Re-run with GODOT=/path/to/Godot_console.exe"; exit 1; }

KEY_ALIAS="${KEY_ALIAS:-cracked}"
PASS="${KEYSTORE_PASSWORD:-${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}}"
if [[ -z "$PASS" ]]; then
  read -rsp "Release keystore password: " PASS; echo
fi
keytool -list -keystore "$KEYSTORE" -alias "$KEY_ALIAS" -storepass "$PASS" >/dev/null 2>&1 \
  || { echo "Wrong password or alias '$KEY_ALIAS' is not present in the selected keystore."; exit 1; }

export GODOT_ANDROID_KEYSTORE_RELEASE_PATH; GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(cygpath -m "$KEYSTORE")"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$KEY_ALIAS"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$PASS"
# A Gradle daemon outlives the export and holds Godot's output pipe open, so
# `| tail` below never sees EOF and the script hangs after the first export.
export GRADLE_OPTS="${GRADLE_OPTS:-} -Dorg.gradle.daemon=false"

mkdir -p build
VERSION="$(grep -m1 '^version/name=' export_presets.cfg | cut -d'"' -f2)"
AAB_PATH="build/cracked-${VERSION}.aab"
APK_PATH="build/cracked-${VERSION}.apk"
echo "Building $AAB_PATH ..."
"$GODOT" --headless --path . --export-release "Android AAB" "$AAB_PATH" 2>&1 | tail -n 5
echo "Building $APK_PATH ..."
"$GODOT" --headless --path . --export-release "Android" "$APK_PATH" 2>&1 | tail -n 5
[[ -f "$AAB_PATH" && -f "$APK_PATH" ]] || { echo "Export failed; see above."; exit 1; }

ls -la "$AAB_PATH" "$APK_PATH"
echo "Done. Upload $AAB_PATH in Play Console (Production, or Internal testing first)."
echo "Publish both for the website download buttons:"
echo "  gh release create v$VERSION $APK_PATH $AAB_PATH --prerelease --title \"Cracked $VERSION\" --notes \"Test build\""
echo "  (or, for an existing release: gh release upload v$VERSION $APK_PATH $AAB_PATH --clobber)"
