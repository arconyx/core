{
  lib,
  pkgs,
  ...
}:
let
  # We want to use the ~latest Lix but nixos-26.11 has 2.95 despite 2.96 being out.
  # This enforces a minimum so that we use 2.96 or a newer version from nixpkgs
  # We use this function to keep `nix.package` and the overlays in sync.
  lixSet =
    somePkgs:
    let
      minSet = somePkgs.lixPackageSets.lix_2_96;
      latestSet = somePkgs.lixPackageSets.latest;
    in
    if (lib.versionOlder latestSet.lix.version minSet.lix.version) then
      minSet
    else
      # Warn so we can update minSet
      builtins.warn
        "Using Lix ${latestSet.lix.version} from nixpkgs as it is newer than minimum ${minSet.lix.version}"
        latestSet;
in
{
  # Use Lix
  nix.package = (lixSet pkgs).lix;
  nixpkgs.overlays = [
    (final: prev: {
      inherit (lixSet prev)
        nixpkgs-review
        nix-eval-jobs
        nix-fast-build
        colmena
        # nix-direnv configured in hm-modules/terminal.nix to avoid an infinite recursion problem
        ;
    })
  ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [
      "nix-command"
      "flakes"
      "coerce-integers"
    ];
    # The most common scenario in which this is useful is when we have registered substitutes
    # in order to perform binary distribution from, say, a network repository.
    # If the repository is down, the realisation of the derivation will fail.
    # When this option is specified, Lix will build the derivation instead.
    # Thus, installation from binaries falls back on installation from source.
    # This option is not the default since it is generally not desirable for a transient failure
    # in obtaining the substitutes to lead to a full build from source (with the related consumption of resources).
    # - [Lix Docs](https://docs.lix.systems/manual/lix/stable/command-ref/opt-common.html)
    fallback = true;

    # TODO: Do we actually want this?
    extra-substituters = [
      "https://nix-community.cachix.org?priority=50"
    ];
    trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
    use-xdg-base-directories = true;
  };

  # Perform garbage collection to maintain low disk usage
  nix.gc = {
    automatic = true;
    dates = "weekly";
    persistent = true;
    options = "--delete-older-than 14d";
  };

  nix.buildLogRetention = "30d";

  # Generate documentation including all module options
  # Accessible with `man configuration.nix` or `nixos-help` (html)
  # Had rebuild time impacts
  # documentation.nixos.includeAllModules = true;
}
