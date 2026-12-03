{
  pkgs,
  username,
  config,
  ...
}:
{

  # Swap strategy: disk-backed swap partition + zswap compression cache.
  # Configured in hosts/narnia/boot.nix — zswap requires real disk swap and
  # belongs next to the hibernate resumeDevice that motivates it.
  # (zram deliberately NOT used: RAM-only, incompatible with hibernation —
  # full rationale in hosts/narnia/boot.nix.)

  # OOM handling: nohang, not systemd-oomd. oomd only acts on slices that opt
  # in (enableRootSlice/enableSystemSlice/enableUserSlices, all false here), and
  # it SIGKILLs whole cgroups — under user@.service that takes the session with
  # it. nohang kills per process, SIGTERM first, and the `desktop` config is
  # tuned for interactive workloads. One OOM daemon, not two.
  systemd.oomd.enable = false;
  services.nohang.enable = true;

  # Refuse to switch into a generation whose systemd version differs from the
  # running one: restarting PID 1's companion mid-session leaves stale units.
  # Reboot instead (nixos-rebuild boot), or override with NIXOS_NO_CHECK=1.
  system.switch.inhibitors = {
    systemd = config.systemd.package.version;
  };

  # Optimize shutdown responsiveness.
  # Reduces the default 90s "stop job" timeout to 10s. This prevents the
  # system from hanging for extended periods during shutdown/reboot when
  # services (like VMs or containers) fail to terminate immediately, while
  # still providing a safe 10s window for data flushing.
  systemd.settings.Manager.DefaultTimeoutStopSec = "10s";

  # ----------------------------------------------------------------------------
  # Proactive System Maintenance: Systemd User Service Self-Healing
  # ----------------------------------------------------------------------------

  # This script solves the "broken symlink" issue common in NixOS.
  #
  # THE PROBLEM:
  # Systemd user services can be enabled in two ways:
  # 1. Declarative (The NixOS Way): Defined in Nix config with 'wantedBy'.
  #    Links are created in /etc/systemd/user/. These are ALWAYS correct and
  #    updated automatically by NixOS.
  # 2. Imperative (The Manual Way): Running 'systemctl --user enable'.
  #    Links are created in ~/.config/systemd/user/. These point to a specific
  #    Nix store path at the moment of execution.
  #
  # WHY IT BREAKS:
  # Manual links (~/.config/...) "shadow" NixOS links (/etc/...). When you
  # update and run garbage collection, the manual link becomes a "dangling"
  # pointer to a deleted store path. Systemd sees the broken link first and
  # fails to start the service, even if the NixOS-managed link is fine.
  #
  # THE SOLUTION:
  # This activation script runs during every 'nixos-rebuild switch'. It:
  # 1. Prunes: Deletes any broken symlinks in user home directories (~/.config/systemd/user).
  # 2. Heals: By removing the broken manual link, Systemd is forced to fall back
  #    to the correct, declarative link provided by NixOS in /etc/systemd/user/.
  # 3. Refreshes: Triggers 'daemon-reload' for active sessions to apply changes
  #    without requiring a logout.
  system.activationScripts.systemd-user-self-healing = {

    deps = [
      "users"
      "groups"
      "specialfs"
    ];
    text = ''
      echo "🛠️  Running Systemd User Service Self-Healing..."

      for home in /home/*; do
        [ -d "$home" ] || continue
        username=$(basename "$home")
        user_id=$(id -u "$username" 2>/dev/null)
        [ -n "$user_id" ] || continue

        # 1. Prune broken symlinks in the user's systemd config directory.
        if [ -d "$home/.config/systemd/user" ]; then
          ${pkgs.findutils}/bin/find "$home/.config/systemd/user" -xtype l -delete -print | while read -r link; do
            echo "  [ $username ] Removed broken unit link: $link"
          done
        fi

        # 2. If the user has an active systemd manager (is logged in),
        # trigger a daemon-reload so they pick up updated units immediately.
        if [ -S "/run/user/$user_id/systemd/private" ]; then
          echo "  [ $username ] Refreshing active user session..."
          ${pkgs.systemd}/bin/systemctl --machine="$username@.host" --user daemon-reload 2>/dev/null || true
        fi
      done
    '';
  };

  services = {
    # Enable periodic SSD TRIM to maintain SSD performance
    fstrim.enable = true;

    # Enable power management support via UPower
    upower.enable = true;

    # Enable UDisks2 for storage device management
    udisks2.enable = true;

    # Dracula palette for the tty console (kmscon has no built-in Dracula
    # preset, hence palette=custom with rgb triplets).
    # Starship prompt expects consistent ANSI colors across all terminals; the
    # fish OSC-escape fallback is a partial workaround.
    # Known-open upstream bugs (login/seat only, not rendering):
    # https://github.com/kmscon/kmscon/issues/404 (libseat race)
    # https://github.com/kmscon/kmscon/issues/403 (missing env vars)

    kmscon = {
      enable = true;
      # config renders as kmscon.conf key=value lines; booleans are flags
      # (hwaccel alone, no hwaccel if false).
      config = {
        font-name = "Maple Mono NL NF";
        font-size = 16;
        xkb-repeat-delay = 200;
        xkb-repeat-rate = 40;
        hwaccel = true;

        # Dracula official terminal scheme.
        palette = "custom";
        palette-black = "33,34,44"; # 21222C
        palette-red = "255,85,85"; # FF5555
        palette-green = "80,250,123"; # 50FA7B
        palette-yellow = "241,250,140"; # F1FA8C
        palette-blue = "189,147,249"; # BD93F9
        palette-magenta = "255,121,198"; # FF79C6
        palette-cyan = "139,233,253"; # 8BE9FD
        palette-light-grey = "248,248,242"; # F8F8F2
        palette-dark-grey = "98,114,164"; # 6272A4
        palette-light-red = "255,110,110"; # FF6E6E
        palette-light-green = "105,255,148"; # 69FF94
        palette-light-yellow = "255,255,165"; # FFFFA5
        palette-light-blue = "214,172,255"; # D6ACFF
        palette-light-magenta = "255,146,223"; # FF92DF
        palette-light-cyan = "164,255,255"; # A4FFFF
        palette-white = "255,255,255"; # FFFFFF
        palette-foreground = "248,248,242"; # F8F8F2
        palette-background = "40,42,54"; # 282A36
      };
      extraOptions = "--term xterm-ghostty";
    };
  };

  # The kmscon module asserts these prerequisites instead of setting them.
  fonts.fontconfig.enable = true;
  hardware.graphics.enable = true;

  # Set default locale to US English with UTF-8 encoding
  i18n.defaultLocale = "en_US.UTF-8";

  # Export the XDG base directories as environment variables.
  # WHY: some apps only honor the spec when they actually see XDG_*_HOME set;
  # otherwise they drop state in $HOME.
  xdg.directories.enable = true;

  # Always enable the shell system-wide
  # Otherwise it won't source the necessary files
  # Use completion files provided by other packages
  # Source configuration snippets provided by other packages
  # Autoload fish functions provided by other packages
  programs.fish = {
    enable = true;
    # WHY stable (pkgs.fish) over unstable (pkgs.unstable.fish):
    # fish 4.8.0 (from unstable) stopped shipping create_manpage_completions.py
    # as a standalone file — it's now embedded in the binary. The nixpkgs fish
    # module (programs.fish) hasn't been updated to handle this on the 26.05
    # stable branch, so the completion generator fails at build time.
    # The 4.8.0 regressions fixed (escape-garbage during command execution,
    # vi-mode c/W, x, tab-completion) are polish bugs, not critical.
    # Staying on stable avoids the build failure with no meaningful loss.
    package = pkgs.fish;
  };

  # Many programs look at /etc/shells to determine
  # if a user is a "normal" user and not a "system" user
  environment.shells = [ pkgs.fish ];

  security = {
    # Policy that allows unprivileged processes to speak to privileged processes
    polkit = {
      enable = true;
      # The pkexec setuid wrapper is opt-in; keep it so pkexec still works
      # as the terminal fallback for polkit prompts.
      enablePkexecWrapper = true;
    };

    # Security: sudo configuration
    #
    # Prioritize a balance between security and convenience by:
    # 1. Using standard `sudo` (sudo-rs does not support shared timestamps).
    # 2. Enabling `!tty_tickets` to share the authentication timestamp across all
    #    terminals, so the password is only typed once per logged session.
    # 3. Setting a 2-hour timeout (`timestamp_timeout=120`) to minimize prompts.
    # 4. Allowing specific frequent commands to run without a password.
    # 5. Preserving SSH_AUTH_SOCK for added convenience with SSH-based tools.
    sudo = {
      enable = true;
      extraConfig = ''
        Defaults !tty_tickets
        Defaults timestamp_timeout=120
      '';
      extraRules = [
        {
          users = [ "${username}" ];
          commands = [
            {
              command = "/run/current-system/sw/bin/systemctl restart geoclue.service";
              options = [ "NOPASSWD" ];
            }
            {
              command = "/run/current-system/sw/bin/podman";
              options = [ "NOPASSWD" ];
            }
            {
              command = "/run/current-system/sw/bin/lxc";
              options = [ "NOPASSWD" ];
            }
            {
              command = "/run/current-system/sw/bin/lxd";
              options = [ "NOPASSWD" ];
            }
          ];
        }
      ];
    };
  };

  # Enable apropos(1) and the -k option of man(1)
  documentation.man.cache.enable = true;
  # GNU Info (predecessor to man, `info <topic>` for hierarchical docs)
  # disable to suppress `install-info: warning: no info dir entry in ...` noise
  documentation.info.enable = false;

  environment.systemPackages = with pkgs; [

    exfatprogs # exfat format support
    interception-tools
    keyd # Add the binary to PATH for 'keyd monitor' etc.
    libevdev # mouse-dpi-tool
    libnotify

  ];
}
