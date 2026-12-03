# ----------------------------------------------------------------------------
# Dux Shell Configuration
#
# Dux Shell for Niri, with self-healing.
# ----------------------------------------------------------------------------
{ pkgs, ... }:
{
  # dux-calendar and dux-files as modules instead of bare packages: each gets the
  # user unit tied to graphical-session.target. All pinned to unstable so a
  # single quickshell ends up in the closure.
  programs = {
    dux-shell = {
      enable = true;
      package = pkgs.unstable.dux-shell;
      quickshell.package = pkgs.unstable.quickshell;
    };

    dux-calendar = {
      enable = true;
      package = pkgs.unstable.dux-calendar;
      quickshell.package = pkgs.unstable.quickshell;
      systemd.enable = true;
    };

    dux-files = {
      enable = true;
      package = pkgs.unstable.dux-files;
      systemd.enable = true;
      portal.enable = true;
    };
  };

  # Self-healing configuration for Dux Shell
  # WHY: Dux Shell can crash or be terminated during:
  # - NixOS switches (service restarts)
  # - Input device changes (evdev errors)
  # Systemd automatically restarts it with a 3s delay for D-Bus/Portals to settle
  # WHY "dms": the option is programs.dux-shell but the systemd user unit is
  # dms.service. An override under the name "dux-shell" would configure a unit
  # that does not exist.
  systemd.user.services.dms = {
    serviceConfig = {
      Restart = "always";
      RestartSec = "3s"; # Allow D-Bus/Portals time to settle
    };
    unitConfig = {
      PartOf = [ "graphical-session.target" ];
      StartLimitIntervalSec = "60s";
      StartLimitBurst = 5;
    };
  };

  # WHY: dms doctor requirements documented per package below.
  # kdePackages.qtbase is the one judgment call: it lands qmake/qtpaths in the
  # system profile only so `dms doctor` can verify the Qt6 gtk3 platform theme
  # plugin against the path Qt actually searches. The plugin (libqgtk3.so) is
  # already inside every Qt6 app's closure and theming works without it
  # (QT_QPA_PLATFORMTHEME=gtk3 is exported by niri/config.kdl). Dropping this
  # line changes nothing functionally; doctor reverts to "Cannot verify".
  environment.systemPackages = with pkgs; [
    # --- Dux Labs apps (Quickshell-based, pair with dux-shell) ---
    # dux-calendar and dux-files moved to their own modules above, which install
    # the same packages.
    unstable.dux-search # Filesystem search with fuzzy matching

    # --- dms doctor requirements ---
    unstable.adw-gtk3 # GTK3 dynamic theming; without it DMS falls back to a global CSS override
    unstable.kdePackages.qtbase # qtpaths/qmake so dms doctor can verify the Qt6 gtk3 platform theme plugin
  ];
}
