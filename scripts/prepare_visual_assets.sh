#!/usr/bin/env bash
set -euo pipefail

mkdir -p assets/materials
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fetch_material() {
  local asset_id="$1"
  local target="$2"
  local archive="$tmp/${asset_id}.zip"
  echo "Downloading CC0 material: $asset_id"
  curl -fL --retry 3 --retry-delay 2 "https://ambientcg.com/get?file=${asset_id}_1K-JPG.zip" -o "$archive"
  mkdir -p "$tmp/$asset_id"
  unzip -q "$archive" -d "$tmp/$asset_id"

  local color normal rough
  color="$(find "$tmp/$asset_id" -type f -iname '*_Color.jpg' | head -n 1)"
  normal="$(find "$tmp/$asset_id" -type f \( -iname '*_NormalGL.jpg' -o -iname '*_Normal.jpg' \) | head -n 1)"
  rough="$(find "$tmp/$asset_id" -type f -iname '*_Roughness.jpg' | head -n 1)"
  if [[ -z "$color" ]]; then
    echo "Color map missing for $asset_id" >&2
    exit 1
  fi
  cp "$color" "assets/materials/${target}_color.jpg"
  if [[ -n "$normal" ]]; then cp "$normal" "assets/materials/${target}_normal.jpg"; fi
  if [[ -n "$rough" ]]; then cp "$rough" "assets/materials/${target}_roughness.jpg"; fi
}

fetch_material "Asphalt002" "asphalt"
fetch_material "Concrete034" "concrete"
fetch_material "Grass001" "grass"
fetch_material "Bricks001" "bricks"
fetch_material "Bark001" "bark"

cat > assets/materials/ASSET_CREDITS.txt <<'EOF'
Visual materials downloaded during CI for Nova Cidade RP.
All five materials are from ambientCG and licensed CC0 1.0:
- Asphalt002: road surface
- Concrete034: sidewalks and concrete structures
- Grass001: grass and terrain
- Bricks001: house and favela facade variation
- Bark001: tree trunks
Source: https://ambientcg.com
License: https://docs.ambientcg.com/knowledge-base/license/
EOF
