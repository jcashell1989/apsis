{
  description = "Apsis — OKLCH dark/light desktop environment (Hyprland + Quickshell + greetd) and cross-platform theme system";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs supportedSystems (
          system:
          f {
            inherit system;
            pkgs = nixpkgs.legacyPackages.${system};
          }
        );
      palette = import ./lib/palette.nix;
    in
    {
      lib = {
        inherit palette;
        zenUserChrome = palette.zenUserChrome;
      };

      packages = forAllSystems (
        { pkgs, ... }:
        let
          apsisPkgs = import ./nix/packages.nix {
            inherit pkgs;
            lib = pkgs.lib;
          };
        in
        {
          default = apsisPkgs.bundle;
          themes = apsisPkgs.themes;
          wallpapers = apsisPkgs.wallpapers;
          apsis-polarity = apsisPkgs.apsis-polarity;
          dynamic-heic = apsisPkgs.mkDynamicHeic { variant = "default"; };
          dynamic-heic-macbook = apsisPkgs.mkDynamicHeic { variant = "macbook"; };
        }
      );

      nixosModules = {
        desktop = ./nix/nixos/desktop.nix;
        default = self.nixosModules.desktop;
      };

      homeModules = {
        theme = ./nix/home/theme.nix;
        shell = ./nix/home/shell.nix;
        desktop = ./nix/home/desktop.nix;
        darwin-fonts = ./nix/home/darwin-fonts.nix;
        default = self.homeModules.theme;
      };

      darwinModules = {
        fonts = ./nix/darwin/fonts.nix;
        default = self.darwinModules.fonts;
      };

      devShells = forAllSystems (
        { pkgs, ... }:
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.python3
            ];
          };
        }
      );

      checks = forAllSystems (
        { system, pkgs }:
        let
          apsisPkgs = import ./nix/packages.nix {
            inherit pkgs;
            lib = pkgs.lib;
          };
          polarityWithCoords = apsisPkgs.mkPolarityTool {
            latitude = 34.0522;
            longitude = -118.2437;
          };
          isLinux = pkgs.stdenv.hostPlatform.isLinux;
          nixosEval = nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              self.nixosModules.desktop
              {
                system.stateVersion = "26.05";
                fileSystems."/" = {
                  device = "/dev/null";
                  fsType = "ext4";
                };
                boot.loader.grub.device = "nodev";
                services.apsisGreeter = {
                  defaultUser = "alice";
                  latitude = 51.5074;
                  longitude = -0.1278;
                };
              }
            ];
          };
        in
        {
          themes = apsisPkgs.themes;
          wallpapers = apsisPkgs.wallpapers;
          apsis-polarity = apsisPkgs.apsis-polarity;
          apsis-polarity-with-coords = polarityWithCoords;

          validate-assets = pkgs.runCommand "apsis-validate-assets" {
            nativeBuildInputs = [ pkgs.python3 ];
          } ''
            python3 -m json.tool "${apsisPkgs.themes}/zed/apsis.json" >/dev/null
            python3 -m json.tool "${apsisPkgs.themes}/t3/apsis.json" >/dev/null
            python3 -m json.tool "${apsisPkgs.themes}/quickshell/palette.json" >/dev/null
            python3 -m py_compile "${./assets/wallpapers/generate.py}"
            touch "$out"
          '';
        }
        // nixpkgs.lib.optionalAttrs isLinux {
          nixos-greeter-qml = pkgs.runCommand "apsis-nixos-greeter-check" { } ''
            test -s "${nixosEval.config.environment.etc."apsis/greeter/shell.qml".source}"
            test -s "${nixosEval.config.environment.etc."apsis/greeter-hyprland.lua".source}"
            grep -q "51.5074" "${nixosEval.config.environment.etc."apsis/greeter/shell.qml".source}"
            touch "$out"
          '';
        }
      );
    };
}
