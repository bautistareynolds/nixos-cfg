# Machine-specific bits for the Ryzen 7600X / RX 6900 XT desktop.
# Anything reusable lives in ../../modules/nixos.
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos
  ];

  networking.hostName = "nixos-desktop";

  # AMD GPU: load amdgpu early so the console/greeter come up at native resolution.
  hardware.amdgpu.initrd.enable = true;

  # Swap as a file instead of a partition (install with "No swap").
  # NixOS creates it on first boot; change size freely later (the file is
  # recreated at the next boot). Size is in MiB. 16 GB so hibernate fits: the
  # image is compressed and only holds RAM actually in use, not all 32 GB.
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024;
    }
  ];

  # Hibernate: systemd in the initrd. When hibernating, systemd stores where the
  # swap file is (device + offset) in an EFI variable, and the initrd reads it
  # back after unlocking the disk to resume. So no resume=/resume_offset=
  # kernel parameters, which would go stale every time the swap file is recreated.
  boot.initrd.systemd.enable = true;

  # Set once at install time; don't change it on upgrades. See `man configuration.nix`.
  system.stateVersion = "26.05";
}
