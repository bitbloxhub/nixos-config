{
  lib,
  self,
  ...
}:
{
  flake.grove = {
    types.user.options.awww.enable = self.lib.mkDisableOption "awww";
    projectors.user.homeManager =
      user:
      {
        pkgs,
        ...
      }:
      let
        waitForAwww = pkgs.writeShellApplication {
          name = "wait-for-awww-daemon";
          runtimeInputs = [
            pkgs.awww
            pkgs.coreutils
          ];
          text = ''
            for _ in $(seq 1 100); do
              if awww query >/dev/null 2>&1; then
                exit 0
              fi
              sleep 0.1
            done
            echo "awww-daemon did not become ready" >&2
            exit 1
          '';
        };
        wallpaper = "${./wallpapers/miku-v.jpg}";
      in
      lib.mkIf user.config.awww.enable (
        lib.mkMerge [
          {
            home.packages = [ pkgs.awww ];
          }
          (lib.mkIf user.config.niri.enable {
            systemd.user.services = {
              awww-daemon = {
                Install.WantedBy = [ "niri.service" ];
                Service = {
                  ExecStart = lib.getExe' pkgs.awww "awww-daemon";
                  Restart = "on-failure";
                };
                Unit = {
                  After = [ "graphical-session.target" ];
                  Description = "awww wallpaper daemon";
                  PartOf = [ "graphical-session.target" ];
                  Requisite = [ "graphical-session.target" ];
                };
              };
              awww-wallpaper = {
                Install.WantedBy = [ "niri.service" ];
                Service = {
                  ExecStart = "${lib.getExe pkgs.awww} img ${wallpaper}";
                  ExecStartPre = lib.getExe waitForAwww;
                  RemainAfterExit = true;
                  Type = "oneshot";
                };
                Unit = {
                  After = [
                    "awww-daemon.service"
                    "graphical-session.target"
                  ];
                  Description = "Set the Niri wallpaper with awww";
                  PartOf = [ "graphical-session.target" ];
                  Requires = [ "awww-daemon.service" ];
                  Requisite = [ "graphical-session.target" ];
                };
              };
            };
          })
        ]
      );
  };
}
