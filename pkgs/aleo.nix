# Aleo (OFL) from the Google Fonts repo. Packaged on its own because
# `google-fonts.override { fonts = [ "Aleo" ]; }` still downloads the whole
# multi-GB google/fonts source. Pinned to the same commit nixpkgs uses.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:

let
  rev = "5026800714d07231937d92eb4cceabf06e05d74e";
  base = "https://raw.githubusercontent.com/google/fonts/${rev}/ofl/aleo";
in
stdenvNoCC.mkDerivation {
  pname = "aleo";
  version = "0-unstable-2026-11-26";

  srcs = [
    (fetchurl {
      name = "Aleo-wght.ttf";
      url = "${base}/Aleo%5Bwght%5D.ttf";
      hash = "sha256-YrbLSbewh7NB8DB+o7yHGpaQ2JR2kSBqsCXRSbj27W8=";
    })
    (fetchurl {
      name = "Aleo-Italic-wght.ttf";
      url = "${base}/Aleo-Italic%5Bwght%5D.ttf";
      hash = "sha256-m0wHTZ8+Zi71e774Lvt7G7X3V9V5yRxMC4MTGSIdb4w=";
    })
  ];

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    for f in $srcs; do
      install -m 444 -D "$f" "$out/share/fonts/truetype/$(stripHash "$f")"
    done
    runHook postInstall
  '';

  meta = {
    description = "Contemporary slab serif typeface (variable weight)";
    homepage = "https://fonts.google.com/specimen/Aleo";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
}
