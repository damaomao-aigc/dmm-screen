#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
app_dir="$project_dir/大猫猫截屏.app"
build_dir="$project_dir/.build"

mkdir -p "$build_dir" "$app_dir/Contents/MacOS" "$app_dir/Contents/Resources"
cp "$project_dir/Info.plist" "$app_dir/Contents/Info.plist"
cp "$project_dir/assets/AppIcon.icns" "$app_dir/Contents/Resources/AppIcon.icns"
cp "$project_dir/assets/DamaomaoLogo.png" "$app_dir/Contents/Resources/DamaomaoLogo.png"

for arch in arm64 x86_64; do
    swiftc -parse-as-library -O -target "$arch-apple-macos12.0" \
        "$project_dir/main.swift" \
        -o "$build_dir/DamaomaoScreenshot-$arch" \
        -framework AppKit -framework Carbon
done

lipo -create \
    "$build_dir/DamaomaoScreenshot-arm64" \
    "$build_dir/DamaomaoScreenshot-x86_64" \
    -output "$app_dir/Contents/MacOS/DamaomaoScreenshot"

codesign --force --deep --sign - "$app_dir"
echo "Built: $app_dir"
