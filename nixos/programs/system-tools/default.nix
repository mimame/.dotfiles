# ----------------------------------------------------------------------------
# System Tools
#
# System monitoring, hardware utilities, disk tools, and configuration management.
# ----------------------------------------------------------------------------
{ config, pkgs, ... }:
{
  # Allow non-root users to mount FUSE filesystems
  # WHY enable: the module is opt-in; sshfs and rclone mounts need fusermount3.
  programs.fuse = {
    enable = true;
    userAllowOther = true;
  };

  # S.M.A.R.T. daemon: smartmontools was installed but nothing polled the
  # drives. Chosen over services.nvme-rs (new in 26.11): smartd covers NVMe too,
  # autodetects devices, and warns without extra setup, while nvme-rs has only an
  # SMTP option to notify, and no mail here to send through.
  services.smartd.enable = true;

  environment.systemPackages =
    with pkgs;
    [
      # --- Disk & Filesystem ---
      dosfstools # FAT filesystem tools
      ntfs3g # NTFS filesystem driver
      parted # Disk partition manipulator

      # --- System Information ---
      lsb-release # Linux Standard Base info
      lsof # List open files
      stress # CPU/memory/disk/IO load generator
      systeroid # Powerful sysctl alternative
      xdg-user-dirs # Manage user directories (Desktop, Downloads)
      xdg-utils # Desktop environment integration
      shared-mime-info # Shared MIME database

      # --- Miscellaneous ---
      desktop-file-utils # .desktop file utilities
      # WHY pkgs (Stable): libnotify (notify-send) is a foundational tool;
      # stable ensures consistent notification behavior across the system.
      libnotify
    ]
    ++ (with pkgs.unstable; [
      # --- System Monitoring ---
      (if config.hardware.nvidia.prime.offload.enable then btop-cuda else btop) # Resource monitor with optional GPU support
      dool # System activity reporter
      fastfetch # System info tool (neofetch-like)
      inxi # Full-featured CLI system info
      lshw # List hardware
      oxker # Modern top for containers
      psmisc # Process management tools (pstree, fuser, killall)
      procs # Modern ps replacement
      bottom # Cross-platform graphical process/system monitor
      zenith # Interactive process viewer

      # --- Hardware Utilities ---
      lm_sensors # Hardware monitoring (sensors)
      nvme-cli # NVMe command-line interface
      pciutils # PCI utilities (lspci)
      smartmontools # S.M.A.R.T. disk monitoring
      usbutils # USB utilities (lsusb)

      # --- Disk & Filesystem ---
      testdisk # Data recovery tool
      udiskie # Automount removable media
      util-linux # System utilities collection
      # WHY hiPrio: Prefer Rust coreutils over GNU coreutils
      (lib.hiPrio uutils-coreutils-noprefix)

      # --- Configuration Management ---
      stow # Symlink farm manager (dotfiles)
      dotter # Dotfile manager

      # --- System Updates ---
      topgrade # Upgrade all package managers at once
    ]);
}
