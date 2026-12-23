# FlowDeck CLI: build, run and test Xcode projects from the terminal.
# Closed source, so this installs the prebuilt release that
# https://flowdeck.studio/install.sh would put in ~/.local/share/flowdeck.
#
# To update (`flowdeck update` can't write to the Nix store):
#   base=https://d2axxxfnawvxo.cloudfront.net/releases/cli
#   curl -s $base/latest.txt                  -> version
#   curl -s $base/<version>/checksums.txt     -> sha256 (the arm64 line)
{
  lib,
  stdenvNoCC,
  fetchurl,
  makeBinaryWrapper,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "flowdeck";
  version = "1.37.1";

  src = fetchurl {
    url = "https://d2axxxfnawvxo.cloudfront.net/releases/cli/${finalAttrs.version}/flowdeck-darwin-arm64.tar.gz";
    sha256 = "4ebadfb06b18e19bda2a1d98e3ad2c607007d5350b3966707ae0c529917f530c";
  };

  # The archive has no top-level directory.
  sourceRoot = ".";

  nativeBuildInputs = [ makeBinaryWrapper ];

  # Stripping or patching would invalidate the Developer ID signature.
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec/flowdeck $out/bin
    # Keep the archive layout: the binary loads Frameworks/ from its own directory.
    cp -R flowdeck asc build-hash Frameworks *.bundle $out/libexec/flowdeck/
    rm -rf $out/libexec/flowdeck/*Tests.bundle
    # Point it at the bundled templates and App Store Connect helper, which it may
    # otherwise look for in ~/.local/share/flowdeck. Updates come from this file,
    # so skip the update check.
    makeWrapper $out/libexec/flowdeck/flowdeck $out/bin/flowdeck \
      --set-default FLOWDECK_SHARE_DIR $out/libexec/flowdeck \
      --set-default FLOWDECK_ASC_PATH $out/libexec/flowdeck/asc \
      --set-default FLOWDECK_NO_UPDATE_CHECK 1
    runHook postInstall
  '';

  meta = {
    description = "CLI for building, running and testing Xcode projects";
    homepage = "https://flowdeck.studio";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
    mainProgram = "flowdeck";
  };
})
