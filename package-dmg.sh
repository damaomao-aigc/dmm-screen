#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
"$project_dir/build.sh"

version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$project_dir/Info.plist")"
dist_dir="$project_dir/dist"
stage_dir="$(mktemp -d "$project_dir/.build/dmg-stage.XXXXXX")"
dmg_path="$dist_dir/dmm-screen-$version.dmg"
trap 'rm -rf "$stage_dir"' EXIT

mkdir -p "$dist_dir"
ditto "$project_dir/大猫猫截屏.app" "$stage_dir/大猫猫截屏.app"
ln -s /Applications "$stage_dir/Applications"

hdiutil create -quiet -ov -format UDZO \
    -volname "大猫猫截屏 $version" \
    -srcfolder "$stage_dir" \
    "$dmg_path"

hdiutil verify "$dmg_path"
shasum -a 256 "$dmg_path"
echo "Packaged: $dmg_path"
