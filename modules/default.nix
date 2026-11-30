{ config, lib, ... }:
{
  imports = [
    ./desktop
    ./network
    ./services

    ./nvidia.nix
    ./server.nix
    ./switch-fix.nix
    ./systemd-boot.nix
  ];

  config = {
    assertions = [
      {
        assertion = config.arcworks.desktop.enable != config.arcworks.server.enable;
        message = "Exactly one of arcworks.desktop.enable and arcworks.server.enable must be true";
      }
    ];

    arcworks.systemd-boot.enable = lib.mkDefault true;

    security = {
      run0 = {
        enable = true;
        enableSudoAlias = true;
        persistentAuth = {
          enable = true;
          enableRemote = true;
        };
      };
      sudo.enable = false;
    };
  };
}
