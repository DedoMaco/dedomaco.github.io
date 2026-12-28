#!/usr/bin/env bash
# Shrinks the recipe photos in the BUILT site; the originals stay untouched.
#   tools/optimize-images.sh _site
# File names stay the same, so no post has to change. A photo is replaced only
# when the smaller copy was made without an error and really is smaller; one
# broken photo never stops the site from being published.
set -euo pipefail

dir="${1:?usage: optimize-images.sh SITE_FOLDER}/assets/img/posts_images"
[[ -d $dir ]] || { echo "no such folder: $dir" >&2; exit 1; }
command -v convert >/dev/null || { echo "ImageMagick is missing" >&2; exit 1; }

shrink() {
  local photo=$1 small="$1.small"
  # -auto-orient before removing the camera data, or turned photos end up sideways
  if convert "$photo" -auto-orient -resize '1200x1600>' +profile '!icc,*' \
      -sampling-factor 4:2:0 -interlace JPEG -quality 80 "jpeg:$small" &&
    [[ -s $small && $(stat -c %s "$small") -lt $(stat -c %s "$photo") ]]; then
    mv "$small" "$photo"
  else
    echo "kept as it is: $photo"
    rm -f "$small"
  fi
}
export -f shrink

before=$(du -sk "$dir" | cut -f1)
find "$dir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' \) -print0 |
  xargs -0 -r -n 1 -P 2 bash -euo pipefail -c 'shrink "$1"' _
echo "photos: $((before / 1024)) MB -> $(($(du -sk "$dir" | cut -f1) / 1024)) MB"
