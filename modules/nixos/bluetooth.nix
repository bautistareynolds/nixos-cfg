{
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General = {
      Experimental = true; # battery level reporting for headsets/controllers
      FastConnectable = true;
      JustWorksRepairing = "always"; # lets controllers re-pair without manual removal
      # Without this, bluez only allows bonding while an agent is registered. Nothing keeps
      # one registered here (Caelestia doesn't), so pairings got "No Bonding" + store_hint=0:
      # keys were dropped on every disconnect and speakers (Xiaomi Sound Outdoor) connected
      # then fell off with br-connection-key-missing. Safe: adapter stays non-discoverable.
      AlwaysPairable = true;
    };
    # Controllers (DS4/DualSense) often connect then immediately drop without this.
    # Trade-off: accepts HID input from devices that haven't fully bonded.
    input.General.ClassicBondedOnly = false;
  };
}
