# wild's network namespace: whatever runs with `in-vpn <command>` (wild, its agents
# and browser, a practice app) reaches the outside only through its own Mullvad
# WireGuard tunnel, with or without the system-wide VPN (vpn.nix). If the tunnel is
# down, it has no network at all. `in-vpn` needs no password: the one root step
# enters the namespace and becomes the caller again before running anything.
#
# Setup: generate a WireGuard config for a new device on mullvad.net (pick a
# server), then once:
#   sudo install -D -m 600 <downloaded>.conf /var/lib/wild-vpn/mullvad.conf
#   sudo systemctl restart wild-vpn
# The namespace's dashboard (wild on 127.0.0.1:7800 inside) is 127.0.0.1:7900 here.
{ config, lib, pkgs, ... }:
let
  namespace = "wild-vpn";
  # Holds the device's private key: root only, out of reach of what runs as sun.
  mullvadConf = "/var/lib/wild-vpn/mullvad.conf";
  # Small enough to fit inside the system-wide Mullvad tunnel when that one is on too.
  mtu = 1280;
  dashboardHere = "127.0.0.1:7900";
  dashboardInside = "127.0.0.1:7800";

  # Root, through sudo. Hides nscd, whose lookups would go out by the system's own
  # network; mounts cgroup2 again over the fresh /sys ip netns exec gives, so wild
  # can contain its agents' commands in its delegated cgroup; then becomes the
  # caller again.
  enter = pkgs.writeShellScript "in-vpn-enter" ''
    exec ${pkgs.iproute2}/bin/ip netns exec ${namespace} ${pkgs.bash}/bin/bash -c '
      ${pkgs.util-linux}/bin/mount -t tmpfs none /run/nscd
      ${pkgs.util-linux}/bin/mount -t cgroup2 none /sys/fs/cgroup
      exec ${pkgs.util-linux}/bin/setpriv --reuid="$SUDO_UID" --regid="$SUDO_GID" --init-groups --inh-caps=-all ${resume} "$@"
    ' bash "$@"
  '';
  # The caller again: its own folder and environment, which sudo does not carry.
  resume = pkgs.writeShellScript "in-vpn-resume" ''
    set -e
    environment=$1 folder=$2
    shift 2
    mapfile -d "" variables < "$environment"
    rm "$environment"
    cd "$folder"
    exec ${pkgs.coreutils}/bin/env -i "''${variables[@]}" "$@"
  '';
  in-vpn = pkgs.writeShellScriptBin "in-vpn" ''
    set -e
    if [ $# -eq 0 ]; then
      echo "usage: in-vpn <command> [arguments]: runs it in the ${namespace} namespace, through Mullvad" >&2
      exit 2
    fi
    environment=$(mktemp)
    env -0 > "$environment"
    exec /run/wrappers/bin/sudo -n ${enter} "$environment" "$PWD" "$@"
  '';
in
{
  environment.systemPackages = [ in-vpn ];

  # wild loads no module itself: vsock lets it close vsock to a tester's command, tun gives a tester's network its
  # device, and vsock_loopback is what wild's own test of the vsock seal connects through.
  boot.kernelModules = [ "vsock" "vsock_loopback" "tun" ];

  security.sudo.extraRules = [
    {
      users = [ "sun" ];
      commands = [
        {
          command = "${enter}";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  systemd.services.wild-vpn = {
    description = "wild's network namespace and its Mullvad tunnel";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = with pkgs; [ iproute2 wireguard-tools gnused gnugrep coreutils ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStopPost = "${pkgs.iproute2}/bin/ip netns delete ${namespace}";
    };
    script = ''
      set -euo pipefail
      # Each value of a wg-quick setting, one per line.
      setting() { sed -n "s/^[[:space:]]*$1[[:space:]]*=//p" ${mullvadConf} | tr ',' '\n' | tr -d ' \t' | grep .; }
      ip netns add ${namespace}
      ip -n ${namespace} link set lo up
      # Made outside the namespace, so its encrypted traffic leaves by the system's own route.
      ip link add wg-wild type wireguard
      ip link set wg-wild netns ${namespace}
      ip netns exec ${namespace} wg setconf wg-wild <(wg-quick strip ${mullvadConf})
      for address in $(setting Address); do
        ip -n ${namespace} address add "$address" dev wg-wild
      done
      ip -n ${namespace} link set wg-wild mtu ${toString mtu} up
      ip -n ${namespace} route add default dev wg-wild
      ip -n ${namespace} -6 route add default dev wg-wild
      setting DNS | sed 's/^/nameserver /' > /etc/netns/${namespace}/resolv.conf
    '';
  };

  # `ip netns exec` mounts these over /etc's: lookups go to Mullvad's DNS, not to
  # systemd-resolved, which would ask by the system's own network.
  environment.etc."netns/${namespace}/nsswitch.conf".text = ''
    passwd: ${lib.concatStringsSep " " config.system.nssDatabases.passwd}
    group: ${lib.concatStringsSep " " config.system.nssDatabases.group}
    shadow: ${lib.concatStringsSep " " config.system.nssDatabases.shadow}
    services: ${lib.concatStringsSep " " config.system.nssDatabases.services}
    hosts: files myhostname dns
  '';

  # The dashboard: connections to it here are carried to wild inside the namespace.
  systemd.sockets.wild-vpn-dashboard = {
    wantedBy = [ "sockets.target" ];
    listenStreams = [ dashboardHere ];
  };
  systemd.services.wild-vpn-dashboard = {
    requires = [ "wild-vpn.service" ];
    after = [ "wild-vpn.service" ];
    serviceConfig = {
      ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd ${dashboardInside}";
      NetworkNamespacePath = "/run/netns/${namespace}";
      DynamicUser = true;
    };
  };
}
