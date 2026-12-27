#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h:h}"
app_dir="$project_dir/.build/store-local/大猫猫截屏.app"
build_dir="$project_dir/.build/store-local"

mkdir -p "$build_dir" "$app_dir/Contents/MacOS" "$app_dir/Contents/Resources"
cp "$project_dir/store/Info.plist" "$app_dir/Contents/Info.plist"
cp "$project_dir/assets/AppIcon.icns" "$app_dir/Contents/Resources/AppIcon.icns"
cp "$project_dir/assets/DamaomaoLogo.png" "$app_dir/Contents/Resources/DamaomaoLogo.png"

for arch in arm64 x86_64; do
    swiftc -parse-as-library -O -target "$arch-apple-macos15.2" \
        "$project_dir/store/StoreApp.swift" \
        -o "$build_dir/DamaomaoScreenshot-$arch" \
        -framework AppKit -framework Carbon -framework ScreenCaptureKit
done

lipo -create "$build_dir/DamaomaoScreenshot-arm64" "$build_dir/DamaomaoScreenshot-x86_64" \
    -output "$app_dir/Contents/MacOS/DamaomaoScreenshot"
codesign --force --deep --sign - --entitlements "$project_dir/store/Store.entitlements" "$app_dir"
echo "Built: $app_dir"
