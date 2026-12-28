#!/bin/bash
# Makes every app icon (iPhone, Mac, web) from brand/app-icon.svg. Run on a Mac with ffmpeg.
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d)
trap 'rm -rf "${T:?}"' EXIT
FF=${FFMPEG:-$(command -v ffmpeg || echo /usr/local/bin/ffmpeg)}
SET=ios/BestChoice/Assets.xcassets/AppIcon.appiconset
SVG='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">'

cp brand/app-icon.svg "$T/art.svg"
# A Mac icon brings its own rounded shape and margin. The colour outside it keeps the edge
# clean when the picture is shrunk.
{
  echo "$SVG"
  echo '<rect width="1024" height="1024" fill="#1B5959"/><rect y="763" width="1024" height="261" fill="#134040"/>'
  echo '<g transform="translate(100 100) scale(0.8046875)">'
  sed '1d;$d' brand/app-icon.svg
  echo '</g></svg>'
} > "$T/mac.svg"
echo "$SVG<rect width=\"1024\" height=\"1024\" fill=\"#000\"/><rect x=\"100\" y=\"100\" width=\"824\" height=\"824\" rx=\"185\" fill=\"#fff\"/></svg>" > "$T/mask.svg"

# Quick Look draws an SVG the way Safari does.
for p in art mac mask; do qlmanage -t -s 2048 -o "$T" "$T/$p.svg" >/dev/null 2>&1; done
"$FF" -loglevel error -y -i "$T/mac.svg.png" -i "$T/mask.svg.png" \
  -filter_complex '[0]format=rgba[a];[1]format=gray[m];[a][m]alphamerge' "$T/round.png"

# The App Store refuses an iPhone icon with a see-through layer, so these have none.
flat() { "$FF" -loglevel error -y -i "$T/art.svg.png" -vf "scale=$1:$1:flags=lanczos" -pix_fmt rgb24 "$2"; }
flat 1024 "$SET/icon-1024.png"
flat 192 app/web/icon-192.png
flat 512 app/web/icon-512.png

images='{ "filename" : "icon-1024.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" }'
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    name="mac-$size@${scale}x.png"
    "$FF" -loglevel error -y -i "$T/round.png" -vf "scale=$((size * scale)):$((size * scale)):flags=lanczos" -pix_fmt rgba "$SET/$name"
    images="$images,
    { \"filename\" : \"$name\", \"idiom\" : \"mac\", \"scale\" : \"${scale}x\", \"size\" : \"${size}x${size}\" }"
  done
done
printf '{\n  "images" : [\n    %s\n  ],\n  "info" : { "author" : "xcode", "version" : 1 }\n}\n' "$images" > "$SET/Contents.json"
echo "icons written"
