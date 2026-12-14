# ----------------------------------------------------------------------------
# Printing Services (CUPS)
#
# CUPS with the Brother MFC-L2710DW series driver (the MFC-L2720DW
# belongs to that family). Printer uses a static IP
# (same as scanner: 192.168.1.39). Socket activation starts CUPS only
# when a print job is submitted.
# Avahi is configured in hardware/networking.nix (needed for .local SSH).
# ----------------------------------------------------------------------------
{ pkgs, ... }:
{
  services.printing = {
    enable = true;
    startWhenNeeded = true; # Socket activation
    drivers = with pkgs; [
      cups-brother-mfcl2710dw
    ];
  };
}
