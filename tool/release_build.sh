#!/bin/bash
# 배포용 IPA를 만든다. --check를 주면 애플 검사까지, --upload를 주면 검사 뒤 올린다.
# 검사와 업로드는 App Store Connect에 앱이 등록돼 있어야 된다.
# 사용: tool/release_build.sh [--check|--upload]
set -euo pipefail
cd "$(dirname "$0")/.."

mode=${1:-}
case "$mode" in ''|--check|--upload) ;; *) echo "모르는 인자: $mode" >&2; exit 2 ;; esac

key_id=${ASC_KEY_ID:-$(basename "$(ls ~/.appstoreconnect/private_keys/*.p8 | head -1)" .p8 | sed 's/^[^_]*_//')}
issuer=$(cat ~/.appstoreconnect/issuer_id)
archive=build/onetap.xcarchive
ipa=build/ipa/onetap.ipa

xcodegen generate -q
rm -rf "$archive" build/ipa
# 이 API 키로는 자동 서명이 거절된다. 배포용 서명은 미리 받아 둔 프로파일(tool/ExportOptions.plist)과 이 맥의 인증서로 한다.
xcodebuild archive -quiet -project onetap.xcodeproj -scheme onetap -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$archive" -allowProvisioningUpdates
xcodebuild -exportArchive -quiet -archivePath "$archive" -exportPath build/ipa \
  -exportOptionsPlist tool/ExportOptions.plist

plist=$archive/Products/Applications/onetap.app/Info.plist
echo "빌드: $(plutil -extract CFBundleShortVersionString raw -o - "$plist") ($(plutil -extract CFBundleVersion raw -o - "$plist"))"

if [ -n "$mode" ]; then
  xcrun altool --validate-app -f "$ipa" -t ios --apiKey "$key_id" --apiIssuer "$issuer"
fi
if [ "$mode" = --upload ]; then
  xcrun altool --upload-app -f "$ipa" -t ios --apiKey "$key_id" --apiIssuer "$issuer"
fi
