#!/usr/bin/env bash
set -euo pipefail

mkdir -p assets/materials
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fetch_material() {
  local asset_id="$1"
  local target="$2"
  local archive="$tmp/${asset_id}.zip"
  local unpack="$tmp/${asset_id}"
  echo "Trying CC0 material: $asset_id"
  rm -f "assets/materials/${target}_color.jpg" "assets/materials/${target}_normal.jpg" "assets/materials/${target}_roughness.jpg"
  if ! curl -fsSL --connect-timeout 10 --max-time 35 --retry 1 --retry-all-errors --retry-delay 2 "https://ambientcg.com/get?file=${asset_id}_1K-JPG.zip" -o "$archive"; then
    echo "Unavailable: $asset_id"
    return 1
  fi
  mkdir -p "$unpack"
  if ! unzip -oq "$archive" -d "$unpack"; then
    echo "Invalid archive: $asset_id"
    return 1
  fi
  local color normal rough
  color="$(find "$unpack" -type f -iname '*_Color.jpg' | head -n 1 || true)"
  normal="$(find "$unpack" -type f \( -iname '*_NormalGL.jpg' -o -iname '*_Normal.jpg' \) | head -n 1 || true)"
  rough="$(find "$unpack" -type f -iname '*_Roughness.jpg' | head -n 1 || true)"
  if [[ -z "$color" ]]; then
    echo "No color map in $asset_id"
    return 1
  fi
  cp "$color" "assets/materials/${target}_color.jpg"
  if [[ -n "$normal" ]]; then cp "$normal" "assets/materials/${target}_normal.jpg"; fi
  if [[ -n "$rough" ]]; then cp "$rough" "assets/materials/${target}_roughness.jpg"; fi
  return 0
}

fetch_with_fallback() {
  local target="$1"
  shift
  local asset_id
  for asset_id in "$@"; do
    if fetch_material "$asset_id" "$target"; then
      echo "Selected $asset_id for $target"
      return 0
    fi
  done
  echo "No remote texture for $target; Godot will use its built-in material fallback."
  rm -f "assets/materials/${target}_color.jpg" "assets/materials/${target}_normal.jpg" "assets/materials/${target}_roughness.jpg"
  return 0
}


fetch_sky_panorama() {
  local asset_id="$1"
  local target="$2"
  local archive="$tmp/${asset_id}.zip"
  local unpack="$tmp/${asset_id}"
  echo "Trying CC0 sky panorama: $asset_id"
  if ! curl -fsSL --connect-timeout 10 --max-time 45 --retry 1 --retry-all-errors --retry-delay 2 "https://ambientcg.com/get?file=${asset_id}_1K.zip" -o "$archive"; then
    echo "Sky panorama unavailable: $asset_id"
    return 1
  fi
  mkdir -p "$unpack"
  if ! unzip -oq "$archive" -d "$unpack"; then
    echo "Invalid sky panorama archive: $asset_id"
    return 1
  fi
  local panorama
  panorama="$(find "$unpack" -type f \( -iname '*.exr' -o -iname '*.hdr' \) | head -n 1 || true)"
  if [[ -z "$panorama" ]]; then
    echo "No HDR panorama found in $asset_id"
    return 1
  fi
  cp "$panorama" "assets/materials/${target}"
  echo "Selected $asset_id for ${target}"
  return 0
}

# Grass001 provides dense green ground cover; Ground037 adds forest-floor variation.
# 1K panoramas keep photographic clouds detailed without the memory cost of 4K+.
fetch_sky_panorama DaySkyHDRI069A sky_clear.exr || rm -f assets/materials/sky_clear.exr
fetch_sky_panorama DaySkyHDRI068A sky_cloudy.exr || rm -f assets/materials/sky_cloudy.exr

fetch_with_fallback asphalt Asphalt016 Asphalt003 Asphalt022
fetch_with_fallback concrete Concrete034 Concrete006
fetch_with_fallback grass Grass001 Grass003
fetch_with_fallback ground Ground037 Ground024
fetch_with_fallback bricks Bricks001 Bricks002
# Favela facades: aged plaster, exposed brick, and two distinct corrugated-metal roof finishes.
fetch_with_fallback favela_plaster Concrete012 Concrete035 Concrete046
fetch_with_fallback favela_worn_plaster Concrete040 Concrete021 Concrete046
fetch_with_fallback favela_brick Bricks039 Bricks061
fetch_with_fallback favela_roof CorrugatedSteel009 CorrugatedSteel007B CorrugatedSteel006A
fetch_with_fallback favela_roof_painted CorrugatedSteel007B CorrugatedSteel006B CorrugatedSteel009
fetch_with_fallback bark Bark001 Bark002
# Rusted vehicle panels and salvage details for the post-apocalyptic city layer.
fetch_with_fallback rusted_metal Metal056A Metal021 Metal024

cat > assets/materials/ASSET_CREDITS.txt <<'EOF'
Visual materials downloaded during CI for Nova Cidade RP.
AmbientCG materials and 1K sky panoramas are selected under CC0 1.0:
- Asphalt016: road surface (rough, non-metallic street finish)
- Concrete034: sidewalks and concrete structures
- Grass001: natural matte grass and terrain
- Ground037 / Ground024: forest floor, soil and moss variation
- Bricks001: house and favela facade variation
- Metal056A / Metal021 / Metal024: rusted vehicle panels and salvage metal
- Bark001: tree trunks
- Concrete012 / Concrete035 / Concrete040 / Concrete021: varied weathered favela plaster
- Bricks039 / Bricks061: exposed masonry on house facades
- CorrugatedSteel009 / CorrugatedSteel007B / CorrugatedSteel006B: dark and painted corrugated metal roofs
- DaySkyHDRI069A: clear daytime sky panorama with natural clouds (1K)
- DaySkyHDRI068A: overcast/rain/storm sky panorama (1K)
Source: https://ambientcg.com
License: https://docs.ambientcg.com/knowledge-base/license/
EOF
