#!/bin/bash
set -euo pipefail
export LC_ALL=en_US.UTF-8
dest="${1:-screenshots}"
bundle=fr.yaroconsulting.dealmarginfree
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
mkdir -p "$dest"
xcodebuild -project DealMarginFree.xcodeproj -target 'DealMargin Free' -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO CONFIGURATION_BUILD_DIR="$temp/build" build
app="$temp/build/DealMargin Free.app"
test -d "$app"

device_id() {
  xcrun simctl list devices available -j | python3 -c '
import json, sys
devs = json.load(sys.stdin)["devices"]
for runtime, phones in sorted(devs.items(), key=lambda pair: tuple(map(int, pair[0].split("iOS-")[-1].split("-"))) if "iOS-" in pair[0] else (), reverse=True):
    for phone in phones:
        if "iOS-" in runtime and phone["name"] == sys.argv[1] and phone.get("isAvailable", True):
            print(phone["udid"]); raise SystemExit(0)
raise SystemExit("Simulator unavailable: " + sys.argv[1])
' "$1"
}

capture() {
  local name="$1" target="$2" dims="$3" udid index=0 screen px
  udid="$(device_id "$name")"
  mkdir -p "$dest/$target"
  xcrun simctl boot "$udid" || true
  xcrun simctl bootstatus "$udid" -b
  xcrun simctl ui "$udid" appearance light
  xcrun simctl status_bar "$udid" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState unplugged --batteryLevel 100
  xcrun simctl install "$udid" "$app"
  local language
  for language in fr en; do
    index=0
    mkdir -p "$dest/$language/$target"
    for screen in welcome new saved settings result intelligence simulator comparison coach; do
      index=$(( index + 1 ))
      xcrun simctl terminate "$udid" "$bundle" || true
      xcrun simctl launch "$udid" "$bundle" -store-capture "$screen" -store-language "$language"
      sleep 3
      px="$(printf '%02d' "$index")-${screen}.png"
      xcrun simctl io "$udid" screenshot "$dest/$language/$target/$px"
      sips -g pixelWidth -g pixelHeight "$dest/$language/$target/$px" | grep -E 'pixel(W|H)' | awk '{print $2}' | paste -sd x - | grep -Fx "$dims"
    done
  done
  if [[ "$target" == iphone-6.9 ]]; then
    xcrun simctl terminate "$udid" "$bundle" || true
    raw="$temp/app-preview.mov"
    xcrun simctl io "$udid" recordVideo --codec=h264 "$raw" &
    recording=$!
    sleep 1
    xcrun simctl launch "$udid" "$bundle" -store-capture video -store-language en
    sleep 26
    kill -INT "$recording"
    wait "$recording" || true
    ffmpeg -hide_banner -loglevel error -y -ss 1.5 -i "$raw" -f lavfi -i anullsrc=r=48000:cl=stereo -t 24 \
      -map 0:v:0 -map 1:a:0 -vf 'scale=886:1920:force_original_aspect_ratio=decrease:force_divisible_by=2,pad=886:1920:(ow-iw)/2:(oh-ih)/2,setsar=1,fps=30' \
      -c:v libx264 -pix_fmt yuv420p -profile:v high -level:v 4.0 -b:v 11M -maxrate 12M -bufsize 24M \
      -c:a aac -b:a 256k -ar 48000 -movflags +faststart "$dest/en/DealMargin-AppPreview-iPhone.mp4"
    ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate:format=duration \
      -of json "$dest/en/DealMargin-AppPreview-iPhone.mp4" > "$dest/en/DealMargin-AppPreview-iPhone-verification.json"
  fi
  xcrun simctl shutdown "$udid"
}
capture 'iPhone 17 Pro Max' 'iphone-6.9' '1320x2868'
capture 'iPad Pro 13-inch (M5)' 'ipad-13' '2064x2752'
