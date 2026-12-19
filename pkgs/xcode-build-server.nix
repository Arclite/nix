# Build Server Protocol bridge between Xcode projects and sourcekit-lsp.
# Not in nixpkgs; packaged the same way as the Homebrew formula: copy the
# Python sources into libexec, fix the shebang, link the entry point.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  python3,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "xcode-build-server";
  version = "1.3.0";

  src = fetchFromGitHub {
    owner = "SolaWing";
    repo = "xcode-build-server";
    tag = "v${finalAttrs.version}";
    hash = "sha256-AUGDoMeW/FSMJLG7uR580cMpytYQBFV2PXE3LBNaiFQ=";
  };

  # patchShebangs rewrites `#!/usr/bin/env python3` to this Python.
  buildInputs = [ python3 ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec/xcode-build-server $out/bin
    cp -r . $out/libexec/xcode-build-server/
    rm -rf $out/libexec/xcode-build-server/{tests,.github}
    patchShebangs $out/libexec/xcode-build-server/xcode-build-server
    # Python resolves the symlink, so sibling modules are still importable.
    ln -s $out/libexec/xcode-build-server/xcode-build-server $out/bin/xcode-build-server
    runHook postInstall
  '';

  meta = {
    description = "Build server protocol implementation for integrating Xcode with sourcekit-lsp";
    homepage = "https://github.com/SolaWing/xcode-build-server";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
    mainProgram = "xcode-build-server";
  };
})
