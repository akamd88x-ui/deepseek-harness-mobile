#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p out
app="$tmp/Payload/Harness.app"
mkdir -p "$app"
xcrun --sdk iphoneos swiftc -swift-version 5 -parse-as-library -O -target arm64-apple-ios16.0 -sdk "$(xcrun --sdk iphoneos --show-sdk-path)" ios/Main.swift -o "$app/Harness"
cp ios/Info.plist "$app/"
plutil -lint "$app/Info.plist"
xcrun lipo -verify_arch arm64 "$app/Harness"
dest="$PWD/out/Harness-unsigned.ipa"
rm -f "$dest"
(cd "$tmp"; zip -qry "$dest" Payload)
unzip -t "$dest"
