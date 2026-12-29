{
  lib,
  inputs,
  self,
  ...
}:
{
  flake-file.inputs.pi-roam-nix = {
    url = "github:AodhanHayter/pi-roam-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.grove = {
    types.user.options.pi-roam.enable = self.lib.mkDisableOption "Pi Roam";
    projectors.user.homeManager =
      user:
      {
        pkgs,
        ...
      }:
      let
        theme = pkgs.stdenv.mkDerivation (finalAttrs: {
          dontBuild = true;
          installPhase = ''
            runHook preInstall
            mkdir -p "$out"
            cp -a . "$out/"
            runHook postInstall
          '';
          nativeBuildInputs = [
            pkgs.nodejs
            pkgs.pnpm_10
            pkgs.pnpmConfigHook
          ];
          pname = "pi-roam-mocha-theme";
          pnpmDeps = pkgs.fetchPnpmDeps {
            inherit (finalAttrs) pname version src;
            fetcherVersion = 3;
            hash = "sha256-LIZ6Ku3y5aBWl/tQOeYwUNTBpvCd8a0IC64RtB7Hh6s=";
            pnpm = pkgs.pnpm_10;
          };
          pnpmInstallFlags = [ "--prod" ];
          src = ./theme;
          version = "0.1.0";
        });
      in
      {
        imports = [ inputs.pi-roam-nix.homeManagerModules.default ];
        config = lib.mkIf user.config.pi-roam.enable {
          services.pi-roam.enable = true;
          xdg.configFile."pi/plugins/mocha-theme".source = theme;
        };
      };
  };
}
