# Fonts from nixpkgs, installed to /Library/Fonts/Nix Fonts.
# New York comes from its Homebrew cask (apps.nix). Commercial and personally
# downloaded fonts are installed by hand and never belong in this repo.
{ pkgs, ... }:
{
  fonts.packages = with pkgs; [
    # Static weights (Regular, Bold, …) rather than the variable font, to
    # match the old Mac and configs that ask for "Fira Code Regular".
    (fira-code.override { useVariableFont = false; })
    fira-sans
    nerd-fonts.fira-code # family name "FiraCode Nerd Font"
    (callPackage ../../pkgs/aleo.nix { })
  ];
}
