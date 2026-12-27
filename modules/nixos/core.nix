# Boot, nix itself, locale, networking, the user account.
{ pkgs, ... }:
{
  boot.loader = {
    systemd-boot.enable = true;
    systemd-boot.configurationLimit = 10;
    efi.canTouchEfiVariables = true;
  };

  # Newest mainline kernel instead of the default LTS.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
      trusted-users = [ "root" "@wheel" ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };
  nixpkgs.config.allowUnfree = true; # chrome, spotify

  networking.networkmanager.enable = true;
  # TEMPORARY HACK (2026-12-24): never use the access point with the broken
  # cable, xx:92:BF:xx:DC:A9 (all its radios and networks). It looks strongest
  # but doesn't answer sign-ins, and neither NetworkManager nor wpa_supplicant's
  # config has a setting to ignore one. Delete this overlay once the cable is
  # replaced.
  # Also (2026-12-25): don't tell access points this PC takes "move elsewhere"
  # requests (BSS Transition). The other one used that to kick it off, then
  # ignored its sign-ins for 22 min. The disable_btm setting does this, but
  # NetworkManager starts the interface without a config file, so its default is
  # changed here.
  nixpkgs.overlays = [
    (_: prev: {
      wpa_supplicant = prev.wpa_supplicant.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace wpa_supplicant/wpa_supplicant.c --replace-fail \
            "if (wpa_s->disallow_aps_bssid == NULL)" \
            "if (bssid[1] == 0x92 && bssid[2] == 0xbf && bssid[4] == 0xdc && bssid[5] == 0xa9)
              return 1;
            if (wpa_s->disallow_aps_bssid == NULL)"
          substituteInPlace wpa_supplicant/config.c --replace-fail \
            "config->ap_scan = DEFAULT_AP_SCAN;" \
            "config->ap_scan = DEFAULT_AP_SCAN;
            config->disable_btm = 1;"
        '';
      });
    })
  ];

  time.timeZone = "America/Argentina/Buenos_Aires";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "la-latin1";

  users.users.sun = {
    isNormalUser = true;
    description = "sun";
    # tss: the TPM device (security.tpm2 in the host config).
    extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" "tss" ];
  };

  # Passwordless `sudo nixos-rebuild` (the `nrs` alias) so agents and scripts
  # can apply the config. Note: this is effectively root, since a rebuild can
  # apply any config. Everything else still asks for the password.
  security.sudo.extraRules = [
    {
      users = [ "sun" ];
      commands = [
        {
          command = "/run/current-system/sw/bin/nixos-rebuild";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  # Bare minimum system-wide; user apps live in home/sun.
  environment.systemPackages = with pkgs; [
    git
    vim
    wget
    curl
    unzip
    file
  ];

  # Lets generic (non-Nix) Linux binaries run. Needed by Claude Desktop, which
  # downloads its own `claude` CLI binary for Code/Cowork sessions.
  programs.nix-ld.enable = true;

  programs.dconf.enable = true; # GTK apps store settings here
  services.fwupd.enable = true; # firmware updates
}
