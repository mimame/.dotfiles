# ----------------------------------------------------------------------------
# File Management Tools
#
# File explorers, disk usage analyzers, search tools, and file manipulation utilities.
# ----------------------------------------------------------------------------
{ pkgs, ... }:
{
  environment.systemPackages =
    with pkgs;
    [
      # --- File Transfer & Remote Access ---
      avfs # Virtual filesystem for archives/remote
      termscp # Terminal file transfer client
    ]
    ++ (with pkgs.unstable; [
      # --- File Explorers & Managers ---
      broot # Navigate and discover filesystem
      clifm # Command-line file manager
      (nnn.override { withNerdIcons = true; }) # File browser with disk usage
      vifm # VI-like file manager
      xplr # Hackable, minimal TUI file explorer
      yazi # Terminal file manager

      # --- Disk Usage Analysis ---
      diskus # Fast disk space analyzer
      dust # Intuitive du alternative
      dua # Disk usage analyzer
      duf # Disk Usage/Free utility
      dysk # Rust du -sh alternative
      erdtree # File tree visualizer with disk usage
      gdu # Fast disk usage analyzer
      ncdu # NCurses disk usage analyzer

      # --- Dedup & Cleanup ---
      czkawka # Duplicate file finder suite (cli, gui, krokiet)
      rmlint # Filesystem lint: dupes, empty files, bad links

      # --- File Search & Manipulation ---
      eza # Modern ls replacement (colors, icons, git)
      fd # Fast, user-friendly find alternative
      fzf # Fuzzy finder
      gomi # Trash can for terminal
      lsd # ls with colors and icons
      ripgrep # Fast recursive grep (regex)
      ripgrep-all # ripgrep + PDF/Office/archive/sqlite adapters (rga)
      rnr # Rename files and directories
      scooter # Interactive find and replace
      trash-cli # Command-line trashcan
      tree # Directory tree visualizer
    ]);
}
