# Mullvad VPN. The daemon (system service) creates the WireGuard tunnel and
# routes all traffic through it; the GUI just talks to the daemon. Log in with
# the account number in the app.
{ pkgs, ... }:
{
  services.mullvad-vpn = {
    enable = true;
    package = pkgs.mullvad-vpn; # with the GUI (plain `mullvad` is CLI only)
  };

  # Recommended with Mullvad: it sets DNS through systemd-resolved, so lookups
  # go through the tunnel. NetworkManager switches to it automatically.
  services.resolved.enable = true;
}
