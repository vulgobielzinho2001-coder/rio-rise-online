#!/usr/bin/env bash
set -euo pipefail

# Modelos arquitetônicos realistas CC0 da Mint. GLB 2.0 com texturas incorporadas.
install_model() {
  local url="$1"
  local target="$2"
  mkdir -p "$(dirname "$target")"
  echo "Baixando $(basename "$target")"
  curl -fL --retry 5 --retry-delay 3 --retry-all-errors "$url" -o "$target"
  local magic
  magic="$(od -An -tx1 -N4 "$target" | tr -d ' \n')"
  if [ "$magic" != "676c5446" ]; then
    echo "Arquivo GLB inválido: $target"
    exit 1
  fi
  if [ "$(stat -c %s "$target")" -lt 1000000 ]; then
    echo "Arquivo incompleto ou pequeno demais: $target"
    exit 1
  fi
}

install_model "https://cdn.mint.gg/owned-artifacts/3fc194c9a4f8a7b546153b63eab02c4554c62aea32d45f974b1f5ad2aa58190f" "assets/3d/buildings/suburban-house-a.glb"
install_model "https://cdn.mint.gg/owned-artifacts/0fddd13a560023824c061473a53ad9a5ffc10c9b32909a82c1022de13553e075" "assets/3d/city_kit/residencial/casa_economica.glb"
install_model "https://cdn.mint.gg/owned-artifacts/3fc194c9a4f8a7b546153b63eab02c4554c62aea32d45f974b1f5ad2aa58190f" "assets/3d/city_kit/residencial/casas_comunidade.glb"
install_model "https://cdn.mint.gg/owned-artifacts/35536cb38fec89f572411ad234812675a5af7ce3b8b6b0b5d7a3993dc7bb48bd" "assets/3d/city_kit/residencial/predio_apartamentos.glb"
install_model "https://cdn.mint.gg/owned-artifacts/7fb990653cda8d88b941cb30e03141b28e8fd1c90cceb10ab01399bfac90972a" "assets/3d/city_kit/residencial/predio_apartamentos_precario.glb"
install_model "https://cdn.mint.gg/owned-artifacts/8b801bfaa83ecae8a690dcdc4b7215a67402b0dc0d19aa32ad7ccae1f6374aec" "assets/3d/city_kit/comercial/loja_esquina.glb"
install_model "https://cdn.mint.gg/owned-artifacts/4f101089794cc8af7dc286e558e8ca9aa92149595e9724cd2c40e6b577e60e29" "assets/3d/city_kit/comercial/mercado.glb"
install_model "https://cdn.mint.gg/owned-artifacts/649ed49f0be53c04f365e060cff2c69e2535489349735c96bb5c05b31774ed0a" "assets/3d/city_kit/comercial/restaurante.glb"

echo "Modelos arquitetônicos GLB realistas instalados e verificados."

# Veículos realistas CC0 da Mint: GLB 2.0 com três texturas incorporadas.
install_model "https://cdn.mint.gg/owned-artifacts/24409916c6a5cd556bb79b7624f1913d7b048c54545cd9d3a74c08cecd8f72bc" "assets/3d/vehicles/hatchback_popular.glb"
install_model "https://cdn.mint.gg/owned-artifacts/b65107200927a811595bf86225253f0f275e5a9785fd2e160149ffbe92ee2206" "assets/3d/vehicles/sedan_medio.glb"
install_model "https://cdn.mint.gg/owned-artifacts/5a6547c9c1a21ec549545c3a577fa782acc6e908a39859fa0bea84382361804f" "assets/3d/vehicles/suv_luxo.glb"
install_model "https://cdn.mint.gg/owned-artifacts/6b01b28de9369e7d95fb3371b3cd7e857f02f060c35f0fdb9a37325cf0913ef4" "assets/3d/vehicles/sedan_luxo.glb"
install_model "https://cdn.mint.gg/owned-artifacts/c62db39976cd79e537ecdf6b3fce45a1962b745bfde63c0c7798c9033be2aa16" "assets/3d/vehicles/moto_esportiva.glb"
install_model "https://cdn.mint.gg/owned-artifacts/ce9daf8275c26a9957b9c22743d8f1da0cb9386b0a1ef75c80205701614079c6" "assets/3d/vehicles/moto_urbana.glb"

echo "Modelos realistas CC0 de carros e motos instalados e verificados."

# Hospitais realistas CC0 da Mint, GLB com 3 texturas PBR incorporadas.
install_model "https://cdn.mint.gg/owned-artifacts/7145cfefcea5448e0b982084d66776ac8f4704b14d091b013fff5e789a679ba0" "assets/3d/city_kit/publicos/hospital_seis_andares.glb"
install_model "https://cdn.mint.gg/owned-artifacts/cb4efd37968233987fce2ea0f9991f4408464e6263efb62daefed638e6ece365" "assets/3d/city_kit/publicos/hospital_quatro_alas.glb"
echo "Dois hospitais realistas CC0 instalados e verificados."
