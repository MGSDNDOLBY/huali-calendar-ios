#!/bin/sh
# 编译未签名 IPA：build/HuaLi.ipa
set -e
cd "$(dirname "$0")/.."
xcodegen generate -q
xcodebuild -project HuaLi.xcodeproj -scheme HuaLi -configuration Release -destination "generic/platform=iOS" \
  -derivedDataPath build/derived CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO build
rm -rf build/Payload build/HuaLi.ipa
mkdir build/Payload
cp -R build/derived/Build/Products/Release-iphoneos/HuaLi.app build/Payload/
(cd build && zip -qry HuaLi.ipa Payload && rm -r Payload)
echo "build/HuaLi.ipa"
