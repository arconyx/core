{
  config,
  lib,
  ...
}:
let
  cfg = config.arcworks.desktop;
in
{
  options.arcworks.desktop = {
    enable = lib.mkEnableOption "graphical desktop configuration";
    dualBoot = lib.mkEnableOption "Windows dual boot";
  };

  config = lib.mkIf cfg.enable {
    networking.networkmanager.enable = true;

    # enable graphics
    hardware.graphics.enable = true;

    # audio
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # If you want to use JACK applications, uncomment this
      #jack.enable = true;
    };

    # dual boot stuff
    time.hardwareClockInLocalTime = cfg.dualBoot;

    # for taildrive
    services.davfs2.enable = config.arcworks.network.tailnet.enable;

    # generally useful to have
    # TODO: consider enabling on some servers
    services.fwupd.enable = true;

    programs = {
      appimage = {
        enable = true;
        binfmt = true;
      };
    };

    services.angrr = {
      enable = true;
      enableNixGcIntegration = true;
      settings =
        let
          period = "2months";
        in
        {
          temporary-root-policies = {
            direnv = {
              path-regex = "/\\.direnv/";
              period = period;
            };
            result = {
              path-regex = "/result[^/]*$";
              period = period;
            };
          };
        };
    };
    # nix-direnv handles this
    programs.direnv.angrr.enable = false;

  };
}
