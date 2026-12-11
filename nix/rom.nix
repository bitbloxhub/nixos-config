{
  lib,
  self,
  ...
}:
{
  flake-file.inputs.rom = {
    url = "github:manic-systems/rom";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.grove = {
    types.user.options.rom.enable = self.lib.mkDisableOption "ROM build output monitor";
    projectors.user.homeManager =
      user:
      {
        inputs',
        ...
      }:
      lib.mkIf user.config.rom.enable {
        home.packages = [ inputs'.rom.packages.default ];
      };
  };
}
