#!/bin/bash
# Run in laituri09/ after extracting the macOS cross-build.
set -euo pipefail
[[ $(uname -m) == arm64 ]]
version=${TAG:-v0.0.0}
version=${version#v}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
bundle="build/package/Laituri 09.app"
contents="$bundle/Contents"
mkdir -p "$contents/MacOS" "$contents/Frameworks" "$contents/Resources"
ln -s ../Frameworks "$contents/MacOS/Frameworks"
cp README.md "$contents/Resources/"
cat > "$contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Laituri 09</string>
<key>CFBundleExecutable</key><string>laituri09</string>
<key>CFBundleIdentifier</key><string>local.gameslop.laituri09</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>${GITHUB_RUN_NUMBER:-1}</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
plutil -lint "$contents/Info.plist"

framework() (
    name=$1 repo=$2 ver=$3 hash=$4
    dmg="build/$name-$ver.dmg"
    if [[ ! -f $dmg ]]; then
        curl -fsSL --retry 3 "https://github.com/libsdl-org/$repo/releases/download/release-$ver/$name-$ver.dmg" -o "$dmg"
    fi
    echo "$hash  $dmg" | shasum -a 256 -c -
    volume=$(mktemp -d)
    hdiutil attach -nobrowse -readonly -mountpoint "$volume" "$dmg"
    trap 'hdiutil detach "$volume"' EXIT
    ditto "$volume/$name.framework" "$contents/Frameworks/$name.framework"
    for file in "$volume"/*.txt; do
        if [[ -f $file ]]; then cp "$file" "$contents/Resources/$name-$(basename "$file")"; fi
    done
)
framework SDL2 SDL 2.32.10 4a7ac31640d70214e848f994be8a12849c0f97918a7e6c2e27a40036166d1a7f
framework SDL2_ttf SDL_ttf 2.24.0 677404e23a1a5f6efcbe64697471c5161283e4af5a6403dcb92235d7d83805cd

bridge="$contents/Frameworks/FlexMetal.dylib"
clang++ -std=c++17 -arch arm64 -O3 -fobjc-arc -dynamiclib -framework Foundation \
    -framework Metal -Wl,-sectcreate,__TEXT,__scene,macos/Scene.metal \
    -install_name @rpath/FlexMetal.dylib macos/FlexMetal.mm -o "$bridge"
codesign --force --sign - "$bridge"
compile() {
    clang++ -arch arm64 -std=c++17 -iquote flexscript -O2 -fno-fast-math -ffp-contract=off \
        -Wl,-rpath,@executable_path/Frameworks "build/$1.cpp" -o "$2"
}
game="$contents/MacOS/laituri09"
compile laituri09 "$game"
codesign --force --sign - "$bundle"
codesign --verify --deep --strict "$bundle"

for test in match versus navigation bots fields network capture; do
    compile "$test" "build/$test"
    if [[ $test != capture ]]; then (cd build && "./$test"); fi
done
# Hosted runners may have no Metal device. Exercise the packaged SDL libraries.
"$game" --software --capture build/satama.png
"$game" --software --menu --capture build/menu.png
build/capture build/satama.png build/menu.png
ditto -c -k --keepParent "$bundle" Laituri09-macos-arm64.zip
