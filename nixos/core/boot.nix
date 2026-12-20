# ----------------------------------------------------------------------------
# Boot Configuration
#
# Bootloader, kernel parameters, and system-wide runtime tuning for performance
# and desktop responsiveness on modern hardware.
#
# Host-specific settings (e.g., security mitigations) are in hosts/*/boot.nix
# ----------------------------------------------------------------------------
_: {
  boot = {
    # Bootloader: systemd-boot for UEFI systems
    loader = {
      systemd-boot = {
        enable = true;
        memtest86.enable = true;
        # The ESP is 512 MB; each generation writes a ~60 MB kernel+initrd
        # pair. Without a limit the partition fills and switch dies at the
        # bootloader step.
        configurationLimit = 4;
        # Automatic Boot Assessment: a generation that fails to reach
        # boot-complete.target within its tries is skipped on the next boot.
        bootCounting.enable = true;
      };
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot/efi";
      };
    };

    # Kernel sysctl tuning for performance and responsiveness
    kernel.sysctl = {
      # Memory Management
      # Memory Management — vm.swappiness = 100
      #
      # WHAT: swappiness is NOT "how eagerly do I swap" — it's the *relative
      # cost* of reclaiming anonymous pages (app memory, swappable via zswap)
      # vs. evicting file-backed page cache (re-readable from disk). Range
      # 0-200; default 60 was tuned for spinning disks.
      #
      # WHY 100 HERE: the swap path is cheap — zswap compresses spilled pages
      # into a RAM pool (zstd), and the SSD is only touched when that pool
      # fills. With a fast writeback cache, trading page cache for app memory
      # is nearly free, so the kernel should feel comfortable evicting cold
      # anonymous pages into the pool instead of letting RAM go unused and
      # letting systemd-oomd kill processes. ~100 is the consensus ballpark
      # for SSD-backed systems; the kernel docs agree higher can help.
      #
      # DEPENDS ON: boot.zswap.enable (hosts/narnia/boot.nix). With zramSwap
      # (previous setup) the same value had the opposite failure mode —
      # aggressive swapping into RAM that could never be freed. If zswap is
      # ever disabled, drop this back to 60.
      #
      # TUNE EMPIRICALLY, not by instinct:
      #   vmstat 5           → si/so should spike only under real pressure,
      #                        not constantly (constant churn = too high)
      #   cat /sys/class/zswap-control/pool_prefs  → rising `fail`/`reject`
      #                        = pool thrashing → LOWER swappiness
      "vm.swappiness" = 100;

      # Lower cache pressure to keep more metadata (inodes/dentries) in RAM
      # Speeds up recursive file operations (ls, fd, rg) by reducing filesystem lookups
      "vm.vfs_cache_pressure" = 50;

      # Start background writes early to prevent I/O bursts
      # With 31GB RAM, defaults (10/20) allow too much dirty data accumulation,
      # causing UI micro-stutters during large write operations
      "vm.dirty_background_ratio" = 5;
      "vm.dirty_ratio" = 15;

      # No static hugepages (using THP madvise mode via kernel parameter)
      "vm.nr_hugepages" = 0;

      # Network Performance
      # TCP BBR congestion control: focuses on bandwidth/RTT instead of packet loss
      # Significantly improves throughput and reduces latency
      "net.core.default_qdisc" = "fq";
      "net.ipv4.tcp_congestion_control" = "bbr";

      # Increase network queue for high-speed transfers
      "net.core.netdev_max_backlog" = 5000;

      # TCP Fast Open: allows data exchange during initial SYN packet
      # Reduces handshake latency for repeated connections
      "net.ipv4.tcp_fastopen" = 3;

      # Disable TCP slow-start after idle to improve responsiveness
      # When resuming activity (e.g., clicking link after reading), skip ramp-up
      "net.ipv4.tcp_slow_start_after_idle" = 0;

      # Network Buffers (16MiB max for high-speed connections)
      # Default Linux buffers are tuned for low-memory environments
      # Larger buffers prevent throughput bottlenecks on gigabit networks
      "net.core.rmem_max" = 16777216;
      "net.core.wmem_max" = 16777216;
      "net.ipv4.tcp_rmem" = "4096 87380 16777216";
      "net.ipv4.tcp_wmem" = "4096 65536 16777216";

      # Hang recovery
      # WHY: a hard freeze can leave no kernel error in the journal and no way
      # to intervene: keyboard dead, only the power button left.
      # kernel.sysrq = 1 unlocks the Magic SysRq keys, so REISUB works next
      # time (off by default). kernel.hardlockup_panic = 1 makes the NMI
      # watchdog (active on this hardware) turn a silent CPU lockup into a
      # panic, whose trace lands in the journal/pstore for the next boot.
      # kernel.panic = 15 then reboots 15s after the panic instead of leaving
      # the box hung forever. A full bus hang prints nothing regardless; the
      # cost of trying is zero.
      # Note: consoleLogLevel = 0 hides the panic text on the VT; the evidence
      # is in the journal anyway.
      "kernel.sysrq" = 1;
      "kernel.hardlockup_panic" = 1;
      "kernel.panic" = 15;
    };

    # Kernel boot parameters (host-specific overrides in hosts/*/boot.nix)
    kernelParams = [
      # Desktop responsiveness: Full preemption for low latency
      # Allows high-priority tasks (like compositor) to interrupt background work immediately
      "preempt=full"

      # Transparent Huge Pages in madvise mode
      # Performance-critical apps (databases, compilers) can request 2MB pages
      # instead of 4KB, reducing translation overhead without bloating memory
      "transparent_hugepage=madvise"
    ];
    # Use tmpfs for /tmp (RAM-based temporary storage)
    # Faster than disk and automatically cleared on reboot
    tmp.useTmpfs = true;

    # Console silence: give the login VT a clean screen
    # WHY: tuigreet draws on tty1 while the kernel (consoleLogLevel default
    # 4) and PID 1 progress lines ("[ OK ] Started ...") keep printing to
    # the same console, mixing boot text around the TUI. 0 drops all kernel
    # printk from the console; combined with ShowStatus = false below it
    # also stops systemd's status spam. Nothing is lost: everything still
    # lands in the journal (journalctl -b). To debug a failed boot, append
    # in the systemd-boot editor: loglevel=7 systemd.show_status=1
    consoleLogLevel = 0;
  };

  # Stop systemd "[ OK ]" progress lines on the console (systemd-system.conf
  # Manager section); pairs with boot.consoleLogLevel = 0 above.
  systemd.settings.Manager.ShowStatus = false;

  # Use stable kernel by default
  # Previous attempts with latest kernel caused Btrfs corruption and VirtualBox issues
  # boot.kernelPackages = pkgs.linuxPackages_latest;
}
