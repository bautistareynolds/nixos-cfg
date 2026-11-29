# Hyprland session + the system-level pieces a bare compositor needs
# (login screen, portals, polkit, fonts, graphics).
{ config, lib, pkgs, ... }:
{
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    # From unstable (0.57+): 0.55 destroyed a monitor's wl_output the moment it
    # reconnected under the same name (DP-3 briefly drops its link when waking
    # from DPMS), killing every client still using it ("invalid object" ->
    # Chrome/Electron/Caelestia crash). Fixed upstream in 50d301d3, 5b6b75ac.
    package = pkgs.unstable.hyprland;
    portalPackage = pkgs.unstable.xdg-desktop-portal-hyprland;
  };

  # Boot straight into Hyprland as sun, no login prompt. The login screen
  # below only appears after logging out.
  services.greetd.settings.initial_session = {
    user = "sun";
    command = "${config.programs.hyprland.package}/bin/start-hyprland";
  };

  # Only offer the plain Hyprland session at the login screen. The package also
  # ships a "Hyprland (uwsm-managed)" entry, which fails since uwsm isn't set up.
  services.displayManager.sessionPackages = lib.mkForce [
    (pkgs.runCommand "hyprland-session" { passthru.providedSessions = [ "hyprland" ]; } ''
      mkdir -p $out/share/wayland-sessions
      cp ${config.programs.hyprland.package}/share/wayland-sessions/hyprland.desktop $out/share/wayland-sessions/
    '')
  ];

  # Graphical login screen (greetd + ReGreet), themed to match the desktop.
  # The wallpaper is copied into the nix store: the greeter user can't read ~/.
  programs.regreet = {
    enable = true;
    theme = {
      package = pkgs.adw-gtk3;
      name = "adw-gtk3-dark";
    };
    iconTheme = {
      package = pkgs.papirus-icon-theme;
      name = "Papirus-Dark";
    };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
    };
    font = {
      package = pkgs.inter;
      name = "Inter";
      size = 13;
    };
    settings = {
      background = {
        path = ../../dotfiles/wallpapers/wallhaven-qrgl87_2560x1440.png;
        fit = "Cover";
      };
      GTK.application_prefer_dark_theme = true;
    };
  };

  # Polkit agent (password prompts for GUI apps). Exposed under
  # /run/current-system/sw/libexec so hyprland.lua can start it by a stable path.
  security.polkit.enable = true;
  environment.systemPackages = [
    pkgs.hyprpolkitagent
    pkgs.nautilus-python # see the Nautilus note below
    pkgs.hyprlock # backup locker if Caelestia dies while locked, see dotfiles/hypr/caelestia-shell.sh
  ];
  # Lets hyprlock check the password. (Not programs.hyprlock: that also turns on
  # hypridle, which would fight Caelestia's own idle handling.)
  security.pam.services.hyprlock = { };
  environment.pathsToLink = [ "/libexec" ];

  # Battery/power-profile info for Caelestia's panels (it logs warnings without them).
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  environment.sessionVariables.NIXOS_OZONE_WL = "1"; # Chrome/Electron apps run native Wayland

  # GTK portal: file chooser dialogs and settings (dark mode, fonts) for GTK apps.
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # Screen recording (Caelestia's recorder) without a password prompt: installs
  # gsr-kms-server with the capability it needs. Same version as the
  # gpu-screen-recorder Caelestia bundles (6.x, from unstable).
  programs.gpu-screen-recorder = {
    enable = true;
    package = pkgs.unstable.gpu-screen-recorder;
  };

  # Python extensions for Nautilus. Ghostty ships one: right-click > "Open in
  # Ghostty" opens a terminal in the current folder.
  environment.sessionVariables.NAUTILUS_4_EXTENSION_DIR = "${pkgs.nautilus-python}/lib/nautilus/extensions-4";

  services.gvfs.enable = true; # trash, mounting USB drives in the file manager
  services.udisks2.enable = true;

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
    inter # UI font (closest free match to SF Pro)
    nerd-fonts.jetbrains-mono
  ];
}
