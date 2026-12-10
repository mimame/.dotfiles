# ----------------------------------------------------------------------------
# Host-Specific NixOS Configuration: narnia
#
# Hardware: Tongfang GK5CN6Z (sold as PCSpecialist Recoil II, 2018)
# - CPU: Intel Core i7-8750H (Coffee Lake, 6-core)
# - GPU: NVIDIA GTX 1060 Mobile (6GB) + Intel UHD 630
# - Chassis: Tongfang OEM (also used by Avell, Schenker XMG, TUXEDO)
#
# This file defines the NixOS configuration specific to the host named "narnia".
# It is imported by the main `configuration.nix` and combines common modules
# with host-specific settings.
#
# The `hostname` argument is passed from the main configuration, allowing
# this module to adapt its behavior or import paths based on the host.
#
# For a deep dive into NixOS configuration, refer to the official manual:
# https://nixos.org/manual/nixos/stable/
# ----------------------------------------------------------------------------
{
  config,
  pkgs,
  ...
}:
let
  # Import variables locally to resolve imports without infinite recursion
  vars = import ../../variables.nix;
in
{
  # ----------------------------------------------------------------------------
  # Modular Imports
  #
  # This section imports various modular components that define the system's
  # behavior, hardware support, user environments, and installed programs.
  # Paths use `../../` to refer to modules in the parent `nixos` directory.
  # ----------------------------------------------------------------------------
  imports = [
    # Automatically generated hardware configuration.
    ./hardware-configuration.nix

    # --- Host-Specific Hardware ---
    # Hardware configurations specific to this Tongfang laptop.
    ./boot.nix
    ./cpu.nix
    ./hardware.nix
    ./networking.nix
    ./nvidia.nix
    ./nvidia-wrappers.nix
    # Disabled: heavyweight AI packages (llama.cpp, ollama) rebuild on every update
    # despite not being used. Keep as reference for future.
    # ./programs/ai.nix

    # --- Core System Configuration ---
    # Essential system-wide settings and configurations.
    ../../core/nixpkgs.nix
    ../../core/boot.nix
    ../../core/firmware.nix
    ../../core/lix.nix
    ../../core/nix-config.nix
    ../../core/posix-compatibility.nix

    # --- Hardware Support ---
    # Modules for specific hardware components and peripherals.
    ../../hardware/bluetooth.nix
    ../../hardware/cpu.nix
    ../../hardware/graphics.nix
    ../../hardware/nvidia.nix
    ../../hardware/nvidia-wrappers.nix
    ../../hardware/networking.nix
    ../../hardware/peripherals/printer.nix
    ../../hardware/peripherals/scanner.nix
    ../../hardware/peripherals/keyboard.nix
    ../../hardware/peripherals/mouse.nix
    ../../hardware/sound.nix
    ../../hardware/time.nix

    # --- Device-Specific Profiles ---
    # Profiles tailored for specific device types (e.g., laptops, desktops).
    ../../profiles/laptop.nix
    ../../profiles/power-management.nix

    # --- Base System Services & Settings ---
    # Fundamental system services and configurations.
    ../../system/base.nix
    ../../system/btrfs.nix

    ../../system/fonts.nix

    # --- Programs & Development Environments ---
    ../../programs/default.nix
    ../../programs/languages/default.nix

    # --- User Accounts ---
    # User-specific configurations and settings.
    ../../users/${vars.username}/default.nix

    # --- Desktop Environment ---
    # Dispatcher selects imports based on vars.desktop ("niri" | "gnome" | "cosmic").
    # To switch, change one line in variables.nix and rebuild.
    ../../desktops/default.nix
  ];

  # ----------------------------------------------------------------------------
  # Bootloader & Kernel
  # ----------------------------------------------------------------------------
  boot = {
    # Enable hibernation support.
    # The resume device must be a physical swap partition (not zram — RAM-only,
    # cannot hold a hibernate image; see swap strategy rationale in boot.nix).
    # UUID matches nvme0n1p3 from hardware-configuration.nix.
    resumeDevice = "/dev/disk/by-uuid/0e66a448-d2b1-41f0-aa72-eb82fde5e705";
    kernelParams = [
      "resume=UUID=0e66a448-d2b1-41f0-aa72-eb82fde5e705"
      # Tongfang GK5CN6Z (Recoil II) Keyboard Fixes
      # Many early BIOS versions for this chassis have buggy Plug-and-Play (PnP)
      # implementations for the i8042 controller.
      "i8042.nopnp" # Bypass BIOS PnP detection
      "i8042.reset" # Reset controller on boot to clear stuck states

      # Disable USB runtime autosuspend
      # WHY: A USB Billboard device (1-1.5, USB-C alt-mode indicator, no driver)
      # fails to resume from runtime suspend. When the system tries to enter S3,
      # the kernel must wake every device first, and this one returns EIO — which
      # aborts the entire suspend. Disabling autosuspend keeps the device active
      # during runtime so the S3 transition doesn't trip over it.
      "usbcore.autosuspend=-1"
    ];
  };

  # ----------------------------------------------------------------------------
  # Networking
  # ----------------------------------------------------------------------------
  # Handled exclusively by NetworkManager.
  # WHY: Setting this to false prevents conflicts with other DHCP clients
  # (like dhcpcd or systemd-networkd) that NixOS might start by default,
  # ensuring NetworkManager has sole authority over IP addressing.
  networking.useDHCP = false;

  # narnia has no fingerprint reader
  services.fprintd.enable = false;

  # narnia is a 2018 laptop — firmware updates are rare, run fwupdmgr manually
  services.fwupd.enable = false;

  # Incus: socket activation disabled — incus-agent is a VM guest helper that
  # tries to mount 9p/cdrom at boot, which fails on bare metal and causes a
  # 10x restart loop. The incus daemon is still available on-demand without this.
  # virtualisation.incus.socketActivation = true;

  # ----------------------------------------------------------------------------
  # System-wide Settings
  # ----------------------------------------------------------------------------
  system = {
    # Configure automatic system upgrades. Disabled deliberately.
    #
    # WHY: a scheduled rebuild adds risk on any machine, laptop or server:
    #   - A timer that missed its window catches up at boot or when the
    #     units reload, and runs next to whatever else touches the store.
    #   - That catch-up is exactly how this store was corrupted: the
    #     scheduled update and the GC ran at the same instant, and the race
    #     left base paths with modified content and live `.drv` deleted.
    #     Recovery steps are in `core/nix-config.nix`.
    #   - `allowReboot = false` only defers the reboot, not the evaluation
    #     or the generation switch; it gives a false sense of safety.
    #   - A manual `sudo nixos-rebuild switch` runs when you choose, its
    #     output is visible, and it never overlaps another writer.
    #
    # Re-enable only with the update and the GC on non-overlapping explicit
    # hours. And never `--upgrade` a rebuild while repairing a corrupt store:
    # it re-rolls the paths the toplevel references and surfaces a new broken
    # path on every failed attempt.
    #
    # autoUpgrade = {
    #   dates = "weekly";
    #   allowReboot = false;
    #   enable = false;
    # };

    # Show a diff of system packages after a successful rebuild.
    # dix is a subcommand CLI (`dix diff A B`); `|| true` keeps an
    # informational diff from ever failing activation.
    activationScripts.diff = {
      supportsDryActivation = true;
      text = ''
        # Guard: /run/current-system doesn't exist yet during early boot.
        if [ -L /run/current-system ]; then
          ${pkgs.unstable.dix}/bin/dix --color=always diff /run/current-system "$systemConfig" || true
        fi
      '';
    };
  };

  # ----------------------------------------------------------------------------
  # State Version
  #
  # Set ONCE at installation time and NEVER changed afterwards — even when
  # upgrading NixOS channels (e.g. 25.05 → 26.05).
  #
  # This is NOT the running NixOS version. It is the version at which this
  # system was first installed, and it pins the initial defaults for stateful
  # services. For example, PostgreSQL uses it to determine which major version
  # to initialise the data directory with on first run — changing it after the
  # fact would cause a format mismatch and break the database.
  #
  # Rule: the value below is forever "24.11". Do not touch it.
  # ----------------------------------------------------------------------------
  system.stateVersion = "24.11";

  # --- Manual Channel Upgrade (run when switching to a new NixOS release) ---
  # sudo nix-channel --add https://nixos.org/channels/nixos-26.11 nixos
  # sudo nix-channel --update
  # sudo nix-channel --list
  # sudo nixos-rebuild switch --upgrade
  #
  # Trial a release candidate without touching the channel: evaluates the whole
  # config against that branch. Repeat until green, then do the switch.
  # nixos-rebuild dry-build -I nixpkgs=https://github.com/NixOS/nixpkgs/archive/refs/heads/nixos-26.11.tar.gz
}
