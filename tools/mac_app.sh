#!/bin/sh
# Run by mac.sh from the assembled lane on the MacBook. Only shared packs stay linked.
set -eu
app="$HOME/Applications/Novino.app"
base="$HOME/novino-run/base"
test -x "/Applications/Godot 4.7.2.app/Contents/MacOS/Godot"
test -s data/town/town.json && test -s data/finish/finish.json && test -s assets/bikes/veryfast_e200/body.glb.bin || {
    echo "Incomplete town. Run sh tools/mac.sh base first." >&2; exit 1
}
for dir in "$HOME/novino-run" "$HOME/Applications" "$app" "$app/Contents"; do
    [ ! -L "$dir" ] || { echo "Refusing linked directory $dir" >&2; exit 1; }
done
if [ -e "$app" ] && { [ ! -f "$app/Contents/Resources/game/project.godot" ] ||
    ! grep -Fq '<string>world.atum.novino</string>' "$app/Contents/Info.plist"; }; then
    echo "Another application already has the name $app." >&2; exit 1
fi
if pgrep -f "Godot --path $app/Contents/Resources/game " >/dev/null; then
    echo "Quit Novino before updating it." >&2; exit 1
fi

work=$(mktemp -d "$HOME/novino-run/app.XXXXXX")
trap 'find "$work" -depth -delete' EXIT
contents="$work/Contents"
resources="$contents/Resources"
project="$resources/game"
mkdir -p "$contents/MacOS" "$project/assets" "$project/data" "$project/.godot"
cp -R main.gd main.tscn web.gd project.godot place ui story addons "$project/"
for file in data/* assets/*; do
    case $file in assets/altered.txt) continue ;; assets/cars|assets/bikes)
        # Novino's own vehicles and other makers', each a link of its own. None of the engine's that bear a real badge.
        mkdir -p "$project/$file"
        for one in "$file"/*; do
            case $one in */vinfast_*|*/toyota_vios|*/hyundai_grand_i10|*/kia_morning|*/mazda_cx5|*/model_y|*/honda_wave_alpha|*/honda_vision) echo "An unaltered vehicle: $one" >&2; exit 1 ;; esac
            ln -s "$(cd "$one" && pwd -P)" "$project/$one"
        done
        continue ;;
    esac
    if [ -L "$file" ]; then
        test -e "$base/$file"
        ln -s "$base/$file" "$project/$file"
    else
        cp -R "$file" "$project/$file"
    fi
done
# The names and plates that the parody replaced do not go into the app (OR-23).
python3 brands.py clean "$project"
ln -s "$base/godot/imported" "$project/.godot/imported"
# Which folder beside the base holds the private people. Only its name goes into the bundle.
if [ -n "${ATUM_HUMANS:-}" ]; then basename "$ATUM_HUMANS" >"$resources/private"; fi

cat >"$contents/MacOS/Novino" <<'LAUNCH'
#!/bin/sh
set -eu
cd "$(dirname "$0")/../Resources/game"
unset ATUM_HUMANS
if [ -f ../private ]; then export ATUM_HUMANS="$HOME/novino-run/$(cat ../private)"; fi
exec "/Applications/Godot 4.7.2.app/Contents/MacOS/Godot" --path "$PWD" --windowed -- --play --middle "$@"
LAUNCH
chmod +x "$contents/MacOS/Novino"
cat >"$contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>world.atum.novino</string>
    <key>CFBundleName</key><string>Novino</string>
    <key>CFBundleExecutable</key><string>Novino</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>Novino.icns</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
# The senior on the pier in the public title frame (1280 x 720).
icons="$work/Novino.iconset"
mkdir "$icons"
sips -c 480 480 --cropOffset 226 704 ui/pier.png --out "$work/icon.png" >/dev/null
for size in 16 32 128 256 512; do
    sips -Z "$size" "$work/icon.png" --out "$icons/icon_${size}x${size}.png" >/dev/null
    sips -Z "$((size * 2))" "$work/icon.png" --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$resources/Novino.icns"
mkdir -p "$app"
# Keep everything the owner may have added. Only the new bundle is disposable.
previous=""
if [ -d "$app/Contents" ]; then
    previous=$(mktemp -d "$HOME/novino-run/previous.XXXXXX")
    mv "$app/Contents" "$previous/"
    echo "Previous contents kept in $previous"
fi
if ! mv "$contents" "$app/Contents"; then
    if [ -n "$previous" ]; then mv "$previous/Contents" "$app/"; fi
    exit 1
fi
touch "$app"
echo "Installed $app"
