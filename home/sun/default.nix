# User environment for sun: apps, and links to the hand-written dotfiles.
{ config, lib, pkgs, inputs, ... }:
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
    "xkb".source = link "xkb"; # custom keyboard options (caps lock fix)
    "ghostty".source = link "ghostty";
    "mpv/mpv.conf".source = link "mpv/mpv.conf"; # no colorspace hint: avoids the monitor mode switch in fullscreen
    "nautilus/scripts-accels".source = link "nautilus/scripts-accels";
    # shell.json / cli.json. Caelestia's settings app (Nexus) writes here too,
    # so GUI changes show up as git diffs.
    "caelestia".source = link "caelestia";
    # The wild-operations profile (its folder name is Firefox's own): everything through Mullvad.
    "mozilla/firefox/1y8218gn.wild-operations/user.js".source = link "firefox/wild-operations.js";
  };

  home.packages = with pkgs; [
    # dev
    python314
    nodejs_latest
    go
    gcc
    rustc
    cargo
    clippy
    rustfmt
    rust-analyzer
    zed-editor
    opencode
    # dsh; the npm build crashes on nixpkgs' node, this one is patched.
    # Override: nixpkgs is still on 0.2.2-rc.3; 0.3.0-rc.2 is needed for
    # DeepSeek-V4.1-Flash-1214. Drop once unstable catches up.
    (unstable.deepseek-harness.overrideAttrs (finalAttrs: old: {
      version = "0.3.0-rc.2";
      src = old.src.override {
        tag = "dsh-v${finalAttrs.version}";
        hash = "sha256-1L2+Rg221B/iKItsdCkyxVndXncWdlSymiOYi8QCuXA=";
      };
      pnpmDeps = unstable.fetchPnpmDeps {
        inherit (finalAttrs) pname version src;
        pnpm = unstable.pnpm_11;
        fetcherVersion = 4;
        hash = "sha256-oevol6kvPwPsUuzVAzCaDhCf92OFB+hgJVa/0a/0GBg=";
      };
    }))
    jq
    ripgrep # rg
    poppler-utils # pdftotext, pdftoppm, ...
    netcat-openbsd # ~/.ssh/config.d/wild-vps's ProxyCommand
    pnpm
    sqlite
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
    imagemagick # magick, convert, identify, ...
    yt-dlp
    _7zz
    (callPackage ../../pkgs/eigenwallet.nix { }) # BTC -> XMR atomic swaps
    (callPackage ../../pkgs/opencode-desktop.nix { })

    # Claude: CLI from unstable (stable lags many versions behind, and the
    # older build doesn't offer the current models). Desktop app from its
    # flake, so it's declarative instead of a `nix profile` install.
    unstable.claude-code
    # Override: the flake's auto-update has been failing since 2026-10 because
    # newer releases need libpipewire. Drop this once upstream catches up.
    (inputs.claude-desktop.packages.${pkgs.system}.default.overrideAttrs (old: {
      version = "20.3155.1";
      src = pkgs.fetchurl {
        url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_20.3155.1_amd64.deb";
        hash = "sha256-tBgsN6OKmKSLSODVePSlr5fsaZT53FkKNIfuDsQnaoI=";
      };
      buildInputs = old.buildInputs ++ [ pkgs.pipewire ];
      # 6.x sends notifications with appIcon = file:///.../icon.png, which
      # Caelestia looks up as an icon name and shows a missing-icon checkerboard.
      # Send the themed icon name instead, like 2.x did.
      postInstall = (old.postInstall or "") + ''
        asarRoot="$(mktemp -d)"
        asar extract "$out/lib/claude-desktop/resources/app.asar" "$asarRoot"
        n=$(perl -0pi -e '$n += s{appIcon:\(0,[\w\$]+\.pathToFileURL\)\([\w\$]+\(\)\)\.href}{appIcon:"claude-desktop"}g; END { print STDOUT $n // 0 }' "$asarRoot"/.vite/build/*.js)
        if [[ "$n" -lt 1 ]]; then
          echo "Could not patch notification appIcon" >&2
          exit 1
        fi
        rm "$out/lib/claude-desktop/resources/app.asar"
        asar pack --unpack "*.node" "$asarRoot" "$out/lib/claude-desktop/resources/app.asar"
      '';
    }))
    inputs.antigravity.packages.${pkgs.system}.google-antigravity

    # desktop plumbing (Hyprland doesn't ship these)
    ghostty # terminal
    # shell: bar, launcher, notifications, lock screen, idle, wallpaper, and the
    # wifi/bluetooth/audio panels. Config: dotfiles/caelestia.
    # Patched: its password dialog pins the saved profile to one access point
    # (BSSID). On a network with several, or a phone hotspot with a random MAC,
    # the next connect doesn't match and NetworkManager adds a "<name> 1" copy.
    # Also: Qt times all animations by the refresh rate of whichever monitor it
    # lists first, so the 60 Hz one could hold the 144 Hz one at ~60 fps. The
    # simple driver follows each monitor's own rate.
    # The patch file: the bar's Wi-Fi panel forgot it was connecting when closed
    # and reopened, and kept spinning after a failed attempt. It now follows
    # NetworkManager's own state, like the settings app does.
    (inputs.caelestia.packages.${pkgs.system}.with-cli.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ../../pkgs/caelestia-wifi-panel-state.patch ];
      postPatch = (old.postPatch or "") + ''
        substituteInPlace services/Nmcli.qml \
          --replace-fail "root.connectionParamBssid, bssidUpper, " ""
        substituteInPlace shell.qml \
          --replace-fail "//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded" \
            "//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
        //@ pragma DefaultEnv QSG_USE_SIMPLE_ANIMATION_DRIVER=1"
      '';
    }))
    inputs.caelestia.inputs.caelestia-cli.packages.${pkgs.system}.default # `caelestia` command
    fuzzel # picker used by `caelestia clipboard` (Caelestia themes it)
    cliphist # clipboard history
    papirus-icon-theme # Caelestia's icon theme; it tints the folders to the wallpaper
    networkmanagerapplet # provides network icons Caelestia's bar uses
    libnotify # notify-send
    wl-clipboard
    grim # screenshots
    slurp # region selection
    hyprpicker # freezes the screen during region screenshots
    brightnessctl
    playerctl
    nautilus # file manager
    zenity # dialogs for Nautilus scripts (dotfiles/nautilus/scripts)
    ffmpegthumbnailer # video thumbnails in nautilus
    loupe # image viewer
    file-roller # archives (nautilus "Extract here")
    nwg-look # GTK theme picker
    adwaita-icon-theme # fallback icons

    # system tools
    mission-center # task manager (GUI)
    btop # task manager (terminal)
    bluetui # bluetooth (terminal; fallback for fiddly controller pairing)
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
  # Secrets (export lines) live in ~/.config/secrets/env, mode 600, outside
  # this repo and the world-readable Nix store. Interactive shells only.
  programs.bash.initExtra = ''
    [ -r ~/.config/secrets/env ] && . ~/.config/secrets/env
  '';
  home.shellAliases = {
    nrs = "sudo nixos-rebuild switch --flake ${repo}#nixos-desktop";
    # Its own instance in wild's VPN namespace, beside an open everyday Firefox.
    wild-firefox = "in-vpn firefox -P wild-operations --no-remote";
  };

  # The VPS of wild's inbox extension is in ~/.ssh/config.d/wild-vps, outside
  # this public repo: its address and domain must not be tied to this account.
  # It reaches the VPS only through wild's VPN namespace (in-vpn nc).
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = [ "config.d/*" ];
  };
  # Holds the key's passphrase for the session, so agents helping can use it.
  services.ssh-agent.enable = true;

  # Look: libadwaita-style GTK3 theme, Papirus icons, Bibata cursor, Inter font.
  # Caelestia recolours GTK on top of this (~/.config/gtk-*/gtk.css) from the
  # wallpaper, and sets gtk-theme / icon-theme / color-scheme in dconf itself.
  gtk = {
    enable = true;
    theme = {
      package = pkgs.adw-gtk3;
      name = "adw-gtk3-dark";
    };
    iconTheme = {
      package = pkgs.papirus-icon-theme;
      name = "Papirus-Dark";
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

  # GTK4/libadwaita apps read these through the settings portal. gtk-theme,
  # icon-theme and color-scheme are left to Caelestia (it rewrites them).
  dconf.settings."org/gnome/desktop/interface" = {
    cursor-theme = "Bibata-Modern-Classic";
    cursor-size = 24;
    font-name = "Inter 11";
    monospace-font-name = "JetBrainsMono Nerd Font 11";
  };

  # Nautilus scripts (right-click > Scripts, plus shortcuts in scripts-accels).
  xdg.dataFile."nautilus/scripts".source = link "nautilus/scripts";

  # Standard folders (Downloads, Pictures, Templates, ...) so apps agree on them.
  # Don't create the ones that don't exist yet (Desktop, Public, ...).
  xdg.userDirs = {
    enable = true;
    createDirectories = false;
  };

  # Nautilus right-click > "New Document" lists the files in ~/Templates.
  # Real files, not Home Manager links: Nautilus copies them, and copies of
  # read-only store files would come out read-only.
  home.activation.templates = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "$HOME/Templates"
    [ -e "$HOME/Templates/Empty File" ] || touch "$HOME/Templates/Empty File"
  '';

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
