#!/bin/zsh
# Camp Clock Developer ID 배포
#   archive → Sparkle 재서명 → 서명 검증 → DMG → 공증 → staple → Gatekeeper → SHA-256 → appcast → GitHub Release
# 사용: scripts/release.sh                (전부. 커밋·push된 깨끗한 main에서만)
#       scripts/release.sh --no-publish    (공증·staple까지, GitHub Release는 만들지 않음)
#       scripts/release.sh --no-notarize   (DMG까지만, 로컬 확인용. 커밋 안 된 변경도 허용)
# 새 버전은 project.yml의 MARKETING_VERSION·CURRENT_PROJECT_VERSION을 올리고 release-notes/<버전>.md를 쓴 뒤 실행한다.
# 절차 원본: Obsidian 1-프로젝트/binbuzz-app/launch-guide/08-Developer ID 직접 배포 가이드.md
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"

APP_NAME='CampClock'
VOLUME_NAME='Camp Clock'
SCHEME='CampClock'
PROJECT='CampClock.xcodeproj'
REPO='ydtrkdmvcs-collab/camp-clock'
TEAM_ID='D64SJ7SD3Z'
SIGN_IDENTITY='Developer ID Application: YoungWon Studio (D64SJ7SD3Z)'
NOTARY_PROFILE='notchbox-notary'
BUILD_DIR="$ROOT/build/package"
DERIVED="$BUILD_DIR/DerivedData"
ARCHIVE_PATH="$BUILD_DIR/$APP_NAME.xcarchive"
APP_PATH="$ARCHIVE_PATH/Products/Applications/$APP_NAME.app"
SPARKLE="$APP_PATH/Contents/Frameworks/Sparkle.framework"
SPARKLE_BIN="$DERIVED/SourcePackages/artifacts/sparkle/Sparkle/bin"
DIST_DIR="$ROOT/dist"

NOTARIZE=1
PUBLISH=1
case "${1:-}" in
  --no-notarize) NOTARIZE=0; PUBLISH=0 ;;
  --no-publish) PUBLISH=0 ;;
  "") ;;
  *) print "알 수 없는 옵션: $1" >&2; exit 2 ;;
esac

step() { print -P "\n%F{cyan}== $1%f"; }
fail() { print -P "%F{red}✗ $1%f" >&2; exit 1; }

step "사전 확인"
VERSION="$(awk -F'"' '/MARKETING_VERSION/ {print $2; exit}' project.yml)"
BUILD="$(awk -F'"' '/CURRENT_PROJECT_VERSION/ {print $2; exit}' project.yml)"
TAG="v$VERSION"
NOTES="$ROOT/release-notes/$VERSION.md"
print "버전 $VERSION ($BUILD)"
if (( NOTARIZE )); then
  [[ -z "$(git status --porcelain)" ]] || fail "작업 트리에 커밋하지 않은 변경이 있습니다"
fi
if (( PUBLISH )); then
  [[ "$(git rev-parse --abbrev-ref HEAD)" == main ]] || fail "main 브랜치에서만 배포합니다"
  git fetch -q origin main
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || fail "main을 먼저 push하세요"
  gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1 && fail "$TAG 릴리스가 이미 있습니다. project.yml 버전을 올리세요"
  [[ -f "$NOTES" ]] || fail "릴리스 노트가 없습니다: release-notes/$VERSION.md"
fi
security find-identity -v -p codesigning | grep -q "$SIGN_IDENTITY" || fail "Developer ID 인증서가 없습니다: $SIGN_IDENTITY"
if (( NOTARIZE )); then
  xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" --team-id "$TEAM_ID" >/dev/null \
    || fail "공증 프로필 '$NOTARY_PROFILE' 인증 실패. Apple ID나 프로필 이름을 추정하지 말고 가이드의 복구 절차를 따르세요"
fi
node --test tests/*.test.mjs >/dev/null || fail "무대 로직 테스트 실패"

step "프로젝트 생성과 테스트"
xcodegen generate --quiet
xcodebuild test -project "$PROJECT" -scheme "$SCHEME" -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath "$DERIVED" -quiet || fail "Swift 테스트 실패"

step "Release archive"
rm -rf "$BUILD_DIR/dmg-root" "$BUILD_DIR/updates" "$ARCHIVE_PATH"
mkdir -p "$BUILD_DIR" "$DIST_DIR"
xcodebuild archive \
  -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
  -destination 'generic/platform=macOS' -archivePath "$ARCHIVE_PATH" -derivedDataPath "$DERIVED" \
  CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_IDENTITY="$SIGN_IDENTITY" \
  ENABLE_HARDENED_RUNTIME=YES OTHER_CODE_SIGN_FLAGS=--timestamp SKIP_INSTALL=NO -quiet
[[ -d "$APP_PATH" ]] || fail "archive에 앱이 없습니다"

# Sparkle의 내부 실행 파일은 임시 서명으로 들어온다. 공증을 받으려면 안쪽부터 Developer ID로 다시 서명한다.
# 다운로드는 앱이 network.client 권한으로 직접 하므로 쓰지 않는 Downloader 서비스는 뺀다.
step "Sparkle 재서명"
APP_ENTITLEMENTS="$BUILD_DIR/app.entitlements"
codesign -d --entitlements - --xml "$APP_PATH" > "$APP_ENTITLEMENTS" 2>/dev/null
rm -rf "$SPARKLE/Versions/B/XPCServices/Downloader.xpc"
for nested in "$SPARKLE/Versions/B/XPCServices/Installer.xpc" "$SPARKLE/Versions/B/Autoupdate" \
              "$SPARKLE/Versions/B/Updater.app" "$SPARKLE"; do
  codesign --force --timestamp --options runtime --sign "$SIGN_IDENTITY" "$nested"
done
codesign --force --timestamp --options runtime --sign "$SIGN_IDENTITY" --entitlements "$APP_ENTITLEMENTS" "$APP_PATH"

step "앱 서명·권한·리소스 검증"
for f in stage.html stage.css stage.js stage-logic.js flowers.js desk-clocks.js img/sheet.png img/flowers/spring-1.png img/flowers/summer-1.png \
         img/scenery-spring.png img/scenery-summer.png img/scenery-autumn.png img/scenery-winter.png; do
  [[ -f "$APP_PATH/Contents/Resources/stage/$f" ]] || fail "무대 리소스 누락: $f"
done
codesign --verify --deep --strict --verbose=2 "$APP_PATH"
for code in "$APP_PATH" "$SPARKLE" "$SPARKLE/Versions/B/XPCServices/Installer.xpc" \
            "$SPARKLE/Versions/B/Autoupdate" "$SPARKLE/Versions/B/Updater.app"; do
  SIGNATURE="$(codesign -dv --verbose=4 "$code" 2>&1)"
  grep -q "Authority=$SIGN_IDENTITY" <<<"$SIGNATURE" || fail "Developer ID 서명이 아닙니다: $code"
  grep -q "TeamIdentifier=$TEAM_ID" <<<"$SIGNATURE" || fail "Team ID가 다릅니다: $code"
  grep -q "Timestamp=" <<<"$SIGNATURE" || fail "secure timestamp가 없습니다: $code"
  grep -q "flags=.*runtime" <<<"$SIGNATURE" || fail "Hardened Runtime이 꺼져 있습니다: $code"
done
ENTITLEMENTS="$(codesign -d --entitlements - --xml "$APP_PATH" 2>/dev/null)"
grep -q "get-task-allow" <<<"$ENTITLEMENTS" && fail "Release에 get-task-allow가 들어 있습니다"
grep -q "com.apple.security.app-sandbox" <<<"$ENTITLEMENTS" || fail "App Sandbox가 꺼져 있습니다"
grep -q "com.youngwonstudio.CampClock-spki" <<<"$ENTITLEMENTS" || fail "Sparkle 설치 서비스 권한이 없습니다"
INFO="$APP_PATH/Contents/Info.plist"
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$INFO")" == "$VERSION" ]] || fail "앱 버전이 project.yml과 다릅니다"
/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' "$INFO" >/dev/null || fail "SUPublicEDKey가 없습니다"

step "DMG 생성과 서명"
DMG_NAME="$APP_NAME-$VERSION-$BUILD.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"
DMG_ROOT="$BUILD_DIR/dmg-root"
mkdir -p "$DMG_ROOT"
ditto "$APP_PATH" "$DMG_ROOT/$APP_NAME.app"
ln -s /Applications "$DMG_ROOT/Applications"
hdiutil create -volname "$VOLUME_NAME" -srcfolder "$DMG_ROOT" -ov -format UDZO "$DMG_PATH" -quiet
codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG_PATH"
codesign --verify --verbose=2 "$DMG_PATH"
hdiutil verify "$DMG_PATH" -quiet

if (( ! NOTARIZE )); then
  step "공증 생략 (--no-notarize): $DMG_PATH"
  exit 0
fi

step "공증 제출 (몇 분 걸립니다)"
xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --team-id "$TEAM_ID" --wait \
  | tee "$BUILD_DIR/notary.txt"
grep -q "status: Accepted" "$BUILD_DIR/notary.txt" || fail "공증이 Accepted가 아닙니다. 위 submission ID로 'xcrun notarytool log'를 확인하세요"

step "staple과 Gatekeeper 확인"
xcrun stapler staple "$DMG_PATH"
xcrun stapler validate "$DMG_PATH"
spctl -a -vvv -t open --context context:primary-signature "$DMG_PATH" 2>&1 | tee "$BUILD_DIR/spctl.txt"
grep -q "source=Notarized Developer ID" "$BUILD_DIR/spctl.txt" || fail "Gatekeeper가 공증된 Developer ID로 보지 않습니다"
MOUNT="$(hdiutil attach "$DMG_PATH" -nobrowse -readonly | awk -F'\t' '/\/Volumes\// {print $NF}')"
codesign --verify --deep --strict --verbose=2 "$MOUNT/$APP_NAME.app"
spctl -a -vvv -t exec "$MOUNT/$APP_NAME.app"
hdiutil detach "$MOUNT" -quiet
SHA="$(shasum -a 256 "$DMG_PATH" | cut -d' ' -f1)"
print "$SHA  $DMG_NAME" > "$DMG_PATH.sha256"
print "SHA-256: $SHA"

if (( ! PUBLISH )); then
  step "완료 (--no-publish): $DMG_PATH"
  exit 0
fi

# appcast는 가장 최근 릴리스에 올린 것을 받아 새 버전을 더한다. 예전 항목은 그 버전의 릴리스 주소를 그대로 가리킨다.
step "appcast 생성"
UPDATES="$BUILD_DIR/updates"
mkdir -p "$UPDATES"
gh release download --repo "$REPO" --pattern appcast.xml --dir "$UPDATES" 2>/dev/null || print "기존 appcast 없음(첫 릴리스)"
cp "$DMG_PATH" "$UPDATES/"
cp "$NOTES" "$UPDATES/${DMG_NAME%.dmg}.md"
"$SPARKLE_BIN/generate_appcast" --download-url-prefix "https://github.com/$REPO/releases/download/$TAG/" \
  --embed-release-notes --maximum-versions 0 "$UPDATES"
grep -q "<sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>" "$UPDATES/appcast.xml" || fail "appcast에 $VERSION 항목이 없습니다"
grep -q 'sparkle:edSignature=' "$UPDATES/appcast.xml" || fail "appcast에 EdDSA 서명이 없습니다"

step "GitHub Release $TAG"
gh release create "$TAG" --repo "$REPO" --target "$(git rev-parse HEAD)" \
  --title "Camp Clock $VERSION" --notes-file "$NOTES" \
  "$DMG_PATH" "$DMG_PATH.sha256" "$UPDATES/appcast.xml"
curl -fsSL "https://github.com/$REPO/releases/latest/download/appcast.xml" | grep -q "<sparkle:shortVersionString>$VERSION<" \
  || fail "공개 appcast에서 $VERSION을 찾지 못했습니다"
step "완료: https://github.com/$REPO/releases/tag/$TAG"
