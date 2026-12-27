#!/bin/zsh
set -euo pipefail

project_dir="${0:A:h}"
"$project_dir/build.sh"

version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$project_dir/Info.plist")"
dist_dir="$project_dir/dist"
temp_dir="$(mktemp -d "$project_dir/.build/dmg.XXXXXX")"
stage_dir="$temp_dir/stage"
mount_dir="$temp_dir/mount"
editable_dmg="$temp_dir/editable.dmg"
dmg_path="$dist_dir/Damaomao-Screenshot-$version.dmg"
mounted=0
cleanup() {
    if (( mounted )); then hdiutil detach -quiet "$mount_dir" || true; fi
    rm -rf "$temp_dir"
}
trap cleanup EXIT

mkdir -p "$dist_dir" "$stage_dir" "$mount_dir"
ditto "$project_dir/大猫猫截屏.app" "$stage_dir/大猫猫截屏.app"
ln -s /Applications "$stage_dir/Applications"
cp "$project_dir/assets/AppIcon.icns" "$stage_dir/.VolumeIcon.icns"

hdiutil create -quiet -format UDRW -fs HFS+ \
    -volname "大猫猫截屏 $version" \
    -srcfolder "$stage_dir" \
    "$editable_dmg"

hdiutil attach -quiet -nobrowse -mountpoint "$mount_dir" "$editable_dmg"
mounted=1
SetFile -a C "$mount_dir"
hdiutil detach -quiet "$mount_dir"
mounted=0

hdiutil convert -quiet -ov -format UDZO "$editable_dmg" -o "$dmg_path"

hdiutil verify "$dmg_path"
shasum -a 256 "$dmg_path"
echo "Packaged: $dmg_path"
