{
  lib,
  inputs,
  self,
  ...
}:
{
  flake-file.inputs.albedo = {
    url = "git+https://tangled.org/okami.mom/albedo";
    inputs = {
      flake-parts.follows = "flake-parts";
      gomod2nix.inputs.flake-utils.follows = "flake-utils";
      home-manager.follows = "home-manager";
      import-tree.follows = "import-tree";
      # nixpkgs.follows = "nixpkgs"; # wasm-bindgen issue
      tg.follows = ""; # devShell-only input
      treefmt-nix.follows = "treefmt-nix";
      # pyproject-nix.follows = "pyproject-nix";
      # uv2nix.follows = "uv2nix";
      # pyproject-build-systems.follows = "pyproject-build-systems";
      # gleam-openapi.follows = "gleam-openapi";
    };
  };

  perSystem =
    {
      pkgs,
      inputs',
      ...
    }:
    {
      packages.albedo-degoog = pkgs.stdenv.mkDerivation {
        buildPhase = ''
          runHook preBuild
          export HOME="$TMPDIR/home"
          mkdir -p "$HOME" "$TMPDIR/lib"
          for app in ${inputs'.albedo.packages.workspace-hex}/*/; do ln -s "$app" "$TMPDIR/lib/"; done
          ln -s ${inputs'.albedo.packages.albedo_sdk.library} "$TMPDIR/lib/albedo_sdk"
          ln -s ${inputs'.albedo.packages.albedo_http.library} "$TMPDIR/lib/albedo_http"
          gleam compile-package --target erlang --no-dev --package . --lib "$TMPDIR/lib" --out "$TMPDIR/compiled"
          runHook postBuild
        '';
        installPhase = ''
          runHook preInstall
          mkdir -p "$out/lib/albedo_ext_degoog"
          cp -RL "$TMPDIR/compiled/ebin" "$out/lib/albedo_ext_degoog/"
          runHook postInstall
        '';
        meta.license = lib.licenses.agpl3Only;
        nativeBuildInputs = [
          pkgs.gleam
          pkgs.beamPackages.erlang
        ];
        passthru.albedoExtension = "albedo_ext_degoog";
        pname = "albedo-ext-degoog";
        src = ./degoog;
        version = "0.1.0";
      };
    };

  flake.grove = {
    types.user.options.albedo.enable = self.lib.mkDisableOption "Albedo";
    projectors.user.homeManager =
      user:
      {
        inputs',
        self',
        ...
      }:
      {
        imports = [ inputs.albedo.homeModules.default ];
        config = lib.mkIf user.config.albedo.enable {
          home.file.".albedo/SUBAGENTS.md".text = ''
            #### Subagent Guidance
            Use the following rules to guide your subagent usage:
            - NEVER use subagents unless the user asks you to
            - ONLY use models that the user tells you to
              - IF the user DOES NOT give you a model to use, default to gpt-6-luna at either medium or xhigh reasoning
          '';
          programs.albedo = {
            enable = true;
            package = inputs'.albedo.packages.albedo.override (old: {
              extensions = old.extensions ++ [ self'.packages.albedo-degoog ];
            });
          };
          services.albedo = {
            enable = true;
            settings.extensions = {
              degoog.endpoint = "https://degoog.org";
              enabled.degoog = true;
            };
            web = {
              enable = true;
              allowedNetworks = [ ];
              port = 26686;
            };
          };
          # Start after graphical-session so that Niri can run import-environment
          systemd.user.services.albedo = {
            Install.WantedBy = lib.mkForce [ "graphical-session.target" ];
            Unit = {
              After = lib.mkAfter [ "graphical-session.target" ];
              PartOf = [ "graphical-session.target" ];
              Requisite = [ "graphical-session.target" ];
            };
          };
        };
      };
  };
}
