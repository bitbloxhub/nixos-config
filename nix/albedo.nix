{
  lib,
  inputs,
  self,
  ...
}:
{
  flake-file.inputs.albedo = {
    # url = "git+https://tangled.org/okami.mom/albedo";
    url = "git+https://tangled.org/bitbloxhub.tngl.sh/albedo?ref=megamerge";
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
    };
  };

  flake.grove = {
    types.user.options.albedo.enable = self.lib.mkDisableOption "Albedo";
    projectors.user.homeManager = user: {
      imports = [ inputs.albedo.homeModules.default ];
      config = lib.mkIf user.config.albedo.enable {
        home.file.".albedo/SUBAGENTS.md".text = ''
          #### Subagent Guidance
          Use the following rules to guide your subagent usage:
          - NEVER use subagents unless the user asks you to
          - ONLY use models that the user tells you to
            - IF the user DOES NOT give you a model to use, default to gpt-6-luna at either medium or xhigh reasoning
        '';
        programs.albedo.enable = true;
        services.albedo = {
          enable = true;
          web = {
            enable = true;
            allowedNetworks = [ ];
            port = 26686;
          };
          settings.extensions = {
            enabled.degoog = true;
            degoog.endpoint = "https://degoog.org";
          };
        };
        # Inherit PATH from the user systemd manager, not the upstream service default.
        # Start after graphical-session so that Niri can run import-environment
        systemd.user.services.albedo = {
          Install.WantedBy = lib.mkForce [ "graphical-session.target" ];
          Service.Environment = lib.mkForce [ "ALBEDO_HOME=%h/.albedo" ];
          Unit = {
            After = lib.mkAfter [ "graphical-session.target" ];
            Requisite = [ "graphical-session.target" ];
            PartOf = [ "graphical-session.target" ];
          };
        };
      };
    };
  };
}
