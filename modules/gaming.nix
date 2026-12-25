{ ... }:
{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      programs.steam = {
        enable = true;
        gamescopeSession.enable = true;
      };
      programs.gamemode = {
        enable = true;
      };
      environment.systemPackages = with pkgs; [
        discord
        mangohud
      ];
      hardware.steam-hardware.enable = true;
    };

  flake.modules.darwin.gaming = {
    homebrew.casks = [
      "steam"
      "discord"
    ];
  };
}
