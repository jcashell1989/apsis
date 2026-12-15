{
  lib,
  pkgs,
  ...
}:
let
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  apsisFonts = import ../fonts.nix pkgs;

  # Gather all .ttf / .otf files into a flat directory so CoreText discovers them
  # under ~/Library/Fonts/Apsis regardless of each package's internal layout.
  apsisDarwinFonts = pkgs.runCommand "apsis-darwin-fonts" { } ''
    mkdir -p "$out"
    for pkg in ${lib.escapeShellArgs apsisFonts}; do
      if [ -d "$pkg/share/fonts" ]; then
        find -L "$pkg/share/fonts" -type f \( -iname '*.ttf' -o -iname '*.ttc' -o -iname '*.otf' \) -exec ln -sf {} "$out/" \;
      fi
    done
  '';
in
{
  # For standalone Home Manager macOS hosts that do not use nix-darwin's system-wide fonts.packages.
  home.file."Library/Fonts/Apsis" = lib.mkIf isDarwin {
    source = apsisDarwinFonts;
    recursive = true;
  };
}
