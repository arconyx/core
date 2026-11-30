# Modified from https://github.com/femtodata/nix-utils/blob/581506053fcce4c0e1f679be65395cbdd8389516/modules/switch-fix.nix
# See also https://blog.femtodata.com/posts/switch-fix/

{
  pkgs,
  config,
  lib,
  ...
}:
let
  rollback-profile-path = "/var/lib/nix-autorollback/profile";
  rollback-delay = "600";
  set-rollback-current = pkgs.writeShellScriptBin "set-rollback-to-current" ''
    run0 mkdir -p $(dirname ${rollback-profile-path})
    run0 ln -sf $(readlink /run/current-system) ${rollback-profile-path}
  '';
  set-rollback-booted = pkgs.writeShellScriptBin "set-rollback-to-booted" ''
    run0 mkdir -p $(dirname ${rollback-profile-path})
    run0 ln -sf $(readlink /run/booted-system) ${rollback-profile-path}
  '';
  cancel-rollback = pkgs.writeShellScriptBin "cancel-rollback" ''
    run0 systemctl stop nix-autorollback.service
    run0 rm ${rollback-profile-path}
  '';

  cfg = config.arcworks.switch-fix;
in
{
  options.arcworks.switch-fix.enable = lib.mkEnableOption "switch-fix";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      set-rollback-current
      set-rollback-booted
      cancel-rollback
    ];

    systemd.services."nix-autorollback" = {
      description = "rollback to set profile unless stopped";
      wantedBy = [ "sysinit.target" ];
      script = ''
        if [ -d ${rollback-profile-path} ]; then
          ${pkgs.util-linux}/bin/wall -t 5 "Autorollback in ${rollback-delay}"
          echo "Autorollback in ${rollback-delay}"
          ${pkgs.coreutils}/bin/sleep ${rollback-delay}
          ${pkgs.util-linux}/bin/wall "Rolling back to $(readlink ${rollback-profile-path})"
          echo "Rolling back to $(readlink ${rollback-profile-path})"
          ${pkgs.nix}/bin/nix-env --profile /nix/var/nix/profiles/system --set "$(readlink ${rollback-profile-path})"
          "$(readlink ${rollback-profile-path})/bin/switch-to-configuration" boot
          rm ${rollback-profile-path}
          ${pkgs.systemd}/bin/shutdown -r now
        fi
      '';
      serviceConfig = {
        Type = "oneshot";
        User = "root";
      };
    };
  };
}
