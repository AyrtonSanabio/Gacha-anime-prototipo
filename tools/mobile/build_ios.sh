#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
WORKSPACE="${GACHA_IOS_WORKSPACE:-$ROOT/tmp/mobile-ios/vendor}"
OUTPUT="${GACHA_IOS_OUTPUT:-$ROOT/tmp/mobile-ios/output}"
MODE="${1:---all}"
if [[ "$MODE" != --all && "$MODE" != --engine-only && "$MODE" != --app-only ]]; then
  echo "Uso: build_ios.sh [--all|--engine-only|--app-only]" >&2
  exit 2
fi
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

if [[ "$MODE" != --app-only ]]; then
  if [[ "${GACHA_IOS_ENGINE_CACHED:-false}" == true &&
        -f "$OUTPUT/build/Release-iphoneos/libcocos2d iOS.a" &&
        -f "$OUTPUT/build/Release-iphoneos/libluacocos2d iOS.a" ]]; then
    echo "Motor e Lua recuperados do cache desta versao do Xcode."
  else
    build_target "$ENGINE/build/cocos2d_libs.xcodeproj" "libcocos2d iOS" "$OUTPUT/engine-build.log"

    build_target "$ENGINE/cocos/scripting/lua-bindings/proj.ios_mac/cocos2d_lua_bindings.xcodeproj" \
      "libluacocos2d iOS" "$OUTPUT/lua-build.log"
  fi
  printf 'Motor e bindings Lua compilados.\n' > "$OUTPUT/compatibility-ok.txt"
fi

if [[ "$MODE" != --engine-only ]]; then
  python3 tools/mobile/prepare_app.py --engine "$ENGINE" --output "$OUTPUT"
  build_target "$OUTPUT/app-project/GachaTeste.xcodeproj" "GachaTeste" "$OUTPUT/app-build.log"
  APP="$OUTPUT/build/Release-iphoneos/GachaTeste.app"
  xcrun lipo "$APP/GachaTeste" -verify_arch arm64
  python3 tools/mobile/artifact.py pack --app "$APP" --output "$OUTPUT/encrypted"
fi
