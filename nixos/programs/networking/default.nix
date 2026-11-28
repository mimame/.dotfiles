# ----------------------------------------------------------------------------
# Networking Tools
#
# Network diagnostics, download utilities, HTTP clients, and remote access tools.
# ----------------------------------------------------------------------------
{ pkgs, ... }:
{
  # Tailscale: mesh VPN for remote SSH. Pure client role (useRoutingFeatures
  # stays "none"): this box only talks to tailnet peers, it routes nothing.
  # No extra systemPackages entry: the module adds the CLI itself.
  # openFirewall stays off (default): tailscaled punches UDP holes
  # outbound, so it needs no inbound port on the LAN firewall.
  services.tailscale = {
    enable = true;
    # Tailscale SSH: inbound ssh arrives through the tunnel, authenticated
    # by tailnet identity (no sshd, no authorized_keys). The module applies
    # this via a oneshot `tailscale set` after tailscaled starts.
    # WHY a manual step survives this: the oneshot fires at daemon start,
    # before the first `tailscale up` exists, and a logged-out daemon drops
    # it. Run `sudo tailscale set --ssh` once after the first login; from
    # then on the oneshot re-applies it on every restart.
    extraSetFlags = [ "--ssh" ];
  };

  # Network diagnostic programs
  programs = {
    mtr.enable = true; # Network diagnostic (traceroute + ping)
    wireshark.enable = true; # Network protocol analyzer
    mosh.enable = true; # Mobile Shell (SSH for unreliable networks)
  };

  environment.systemPackages =
    with pkgs;
    [
      # --- Core Network Utilities ---
      bind # DNS utilities (dig, host, nslookup)
      putty # SSH and Telnet client
      rustscan # Fast port scanner
    ]
    ++ (with pkgs.unstable; [
      # --- Download & Transfer ---
      aria2 # Multi-protocol download utility
      curl # URL data transfer tool
      curlie # curl + httpie UX
      rclone # Cloud storage sync
      rsync # Fast file-copying tool
      wget # Non-interactive downloader
      wget2 # Wget successor

      # --- Network Analysis & Diagnostics ---
      bluetui # Bluetooth TUI
      ddgr # DuckDuckGo from terminal
      doggo # Command-line DNS client
      gping # Ping with graph
      grpcurl # gRPC client
      httpie # User-friendly HTTP client
      oha # HTTP load testing
      speedtest-go # Speed test CLI
      urlscan # Scan URLs for malicious activity
      wsdd # Web Service Discovery for SMB/Samba
      xh # Fast, friendly HTTP client

      # --- Remote Access & Tunneling ---
      lazyssh # SSH client TUI
      miniserve # Serve files over HTTP
      monolith # Save web pages as single HTML
      sshfs # Mount filesystems over SSH
    ]);
}
