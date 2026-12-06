#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
WORKSPACE="${GACHA_IOS_WORKSPACE:-$ROOT/tmp/mobile-ios/vendor}"
OUTPUT="${GACHA_IOS_OUTPUT:-$ROOT/tmp/mobile-ios/output}"
mkdir -p "$OUTPUT"

if [[ "$(uname -s)" != Darwin ]]; then
  echo "A compilacao iOS requer o runner macOS; nenhum SDK foi instalado no Windows." >&2
  exit 2
fi

python3 tools/mobile/prepare_engine.py --workspace "$WORKSPACE"
DEPLOYMENT="$(python3 -c 'import json;print(json.load(open("mobile/ios/build-config.json"))["deployment_target"])')"
ENGINE="$WORKSPACE/engine"

COMMON=(
  -configuration Release -sdk iphoneos
  "ARCHS=arm64" "VALID_ARCHS=arm64" "ONLY_ACTIVE_ARCH=YES"
  "IPHONEOS_DEPLOYMENT_TARGET=$DEPLOYMENT"
  "CODE_SIGNING_ALLOWED=NO" "CODE_SIGNING_REQUIRED=NO" "CODE_SIGN_IDENTITY="
  "ENABLE_BITCODE=NO" "GCC_TREAT_WARNINGS_AS_ERRORS=NO"
  "CLANG_CXX_LANGUAGE_STANDARD=gnu++11" "CLANG_CXX_LIBRARY=libc++"
  "SYMROOT=$OUTPUT/build" "OBJROOT=$OUTPUT/objects"
)

xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version

build_target() {
  local project="$1" target="$2" log="$3"
  echo "Compilando: $target"
  if xcodebuild -project "$project" -target "$target" -jobs 3 "${COMMON[@]}" build > "$log" 2>&1; then
    echo "Compilacao aprovada: $target"
  else
    grep -nE 'error:|fatal error:|BUILD FAILED|Undefined symbols' "$log" | head -60 || true
    tail -20 "$log"
    return 1
  fi
}

build_target "$ENGINE/build/cocos2d_libs.xcodeproj" "libcocos2d iOS" "$OUTPUT/engine-build.log"

build_target "$ENGINE/cocos/scripting/lua-bindings/proj.ios_mac/cocos2d_lua_bindings.xcodeproj" \
  "libluacocos2d iOS" "$OUTPUT/lua-build.log"

printf 'Motor e bindings Lua compilados.\n' > "$OUTPUT/compatibility-ok.txt"
