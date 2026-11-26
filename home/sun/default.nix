# User environment for sun: apps, and links to the hand-written dotfiles.
{ config, pkgs, inputs, ... }:
let
  # Dotfiles are linked straight from the repo (not copied into the nix store),
  # so you can edit them and reload live, and they're still tracked in git.
  repo = "${config.home.homeDirectory}/nixos-cfg";
  link = path: config.lib.file.mkOutOfStoreSymlink "${repo}/dotfiles/${path}";
in
{
  home.username = "sun";
  home.homeDirectory = "/home/sun";
  home.stateVersion = "26.05";

  xdg.configFile = {
    "hypr".source = link "hypr";
    "waybar".source = link "waybar";
    "xkb".source = link "xkb"; # custom keyboard options (caps lock fix)
    "ghostty".source = link "ghostty";
    "fuzzel".source = link "fuzzel";
    "mako".source = link "mako";
    "nwg-dock-hyprland".source = link "nwg-dock";
  };

  home.packages = with pkgs; [
    # dev
    python314
    nodejs_latest
    go
    zed-editor
    nil # nix language server (for zed)
    nixfmt

    # apps
    # Middle-click autoscroll (Windows-style). The warning bar this flag causes
    # is hidden by a policy in modules/nixos/browsers.nix.
    (google-chrome.override {
      commandLineArgs = "--enable-blink-features=MiddleClickAutoscroll";
    })
    qbittorrent
    spotify
    mpv
    ffmpeg
    yt-dlp
    _7zz

    # Claude: CLI from unstable (stable lags many versions behind, and the
    # older build doesn't offer the current models). Desktop app from its
    # flake, so it's declarative instead of a `nix profile` install.
    unstable.claude-code
    inputs.claude-desktop.packages.${pkgs.system}.default

    # desktop plumbing (Hyprland doesn't ship these)
    ghostty # terminal
    fuzzel # app launcher
    waybar # bar
    mako # notifications
    libnotify # notify-send
    hyprlock # lock screen
    hypridle # idle -> lock/screen off
    wl-clipboard
    cliphist # clipboard history
    grim # screenshots
    slurp # region selection
    hyprpicker # freezes the screen during region screenshots
    brightnessctl
    playerctl
    pwvucontrol # audio mixer
    networkmanagerapplet # wifi tray icon
    nautilus # file manager
    ffmpegthumbnailer # video thumbnails in nautilus
    loupe # image viewer
    file-roller # archives (nautilus "Extract here")
    swaybg # wallpaper
    unstable.nwg-dock-hyprland # dock (stable 0.4.8 predates Hyprland 0.55's Lua config)
    nwg-look # GTK theme picker
    adwaita-icon-theme # fallback icons

    # system tools
    mission-center # task manager (GUI)
    btop # task manager (terminal)
    overskride # bluetooth (GUI)
    bluetui # bluetooth (terminal)
    fastfetch
  ];

  programs.firefox = {
    enable = true;
    policies.Preferences."general.autoScroll" = {
      Value = true;
      Status = "default"; # still changeable in about:preferences
    };
  };

  programs.git = {
    enable = true;
    settings = {
      # user.name = "...";
      # user.email = "...";
      init.defaultBranch = "main";
    };
  };

  # GitHub CLI. `gh auth login` once; it also acts as git's credential helper,
  # so cloning/pushing private repos over HTTPS just works.
  programs.gh = {
    enable = true;
    settings.git_protocol = "https";
  };

  # Home Manager manages ~/.bashrc so aliases apply.
  programs.bash.enable = true;
  home.shellAliases = {
    nrs = "sudo nixos-rebuild switch --flake ${repo}#nixos-desktop";
  };

  # Look: libadwaita-style GTK3 theme (GTK4 apps use stock libadwaita), macOS-ish
  # icons and cursor, Inter as the UI font.
  gtk = {
    enable = true;
    theme = {
      package = pkgs.adw-gtk3;
      name = "adw-gtk3-dark";
    };
    iconTheme = {
      package = pkgs.whitesur-icon-theme;
      name = "WhiteSur-dark";
    };
    font = {
      package = pkgs.inter;
      name = "Inter";
      size = 11;
    };
  };

  home.pointerCursor = {
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 24;
    gtk.enable = true;
  };

  # GTK4/libadwaita apps read these through the settings portal.
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    gtk-theme = "adw-gtk3-dark";
    icon-theme = "WhiteSur-dark";
    cursor-theme = "Bibata-Modern-Classic";
    cursor-size = 24;
    font-name = "Inter 11";
    monospace-font-name = "JetBrainsMono Nerd Font 11";
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = "org.gnome.Nautilus.desktop";
      # Login callbacks for Claude Desktop / Claude Code (the app registered these
      # itself before Home Manager took over this file).
      "x-scheme-handler/claude" = "com.anthropic.Claude.desktop";
      "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
      "image/png" = "org.gnome.Loupe.desktop";
      "image/jpeg" = "org.gnome.Loupe.desktop";
      "image/webp" = "org.gnome.Loupe.desktop";
      "image/gif" = "org.gnome.Loupe.desktop";
    };
  };

  programs.home-manager.enable = true;
}
