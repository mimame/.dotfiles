# Fish shell variables configuration

# --- PATH Configuration ---
# Must be defined first to ensure Homebrew (on macOS) and local binaries
# are available for the rest of the configuration checks.
# Build and cache path additions once (Homebrew paths added first)
source_transient paths '
    # Detect Homebrew location (must be before adding paths to ensure correct order)
    set -l brew_bin (path filter -f /opt/homebrew/bin/brew /usr/local/bin/brew | head -n1)

    if test -n "$brew_bin"
        set -l brew_prefix ($brew_bin --prefix)
        # Add primary Homebrew paths (must be first in PATH on macOS)
        set -l brew_paths $brew_prefix/bin $brew_prefix/sbin

        # Add language-specific Homebrew paths if they exist
        for lang in ruby python
            if test -d $brew_prefix/opt/$lang/bin
                set -a brew_paths $brew_prefix/opt/$lang/bin
            end
        end

        for p in $brew_paths
            if test -d $p
                echo "fish_add_path -m $p"
            end
        end
    end

    set -l paths \
        "$HOME/.yarn/bin" \
        "$HOME/.bin" \
        "$HOME/go/bin" \
        "$HOME/.cargo/bin" \
        "$HOME/.rustup/toolchains/stable-x86_64-unknown-linux-gnu/bin" \
        "$HOME/.local/bin" \
        "$HOME/.local/share/coursier/bin"

    if type -q ruby
        set -a paths (ruby -e "print Gem.user_dir")/bin
        set -a paths (ruby -e "print Gem.bindir")
    end

    for p in $paths
        if test -d $p
            echo "fish_add_path -m $p"
        end
    end
' $__fish_config_dir/variables.fish

# --- Platform Identification ---

set -gx IS_DARWIN false
set -gx IS_LINUX false
set -gx IS_NIXOS false

if test (uname -s) = Darwin
    set -gx IS_DARWIN true
else if test -e /etc/os-release
    set -gx IS_LINUX true
    if rg -q '^ID=nixos' /etc/os-release
        set -gx IS_NIXOS true
    end
end

# --- Core Fish Configuration ---

# Ensure SHELL points to a version-stable Fish executable. `status fish-path`
# resolves brew symlinks to the Cellar dir, which dies on `brew upgrade fish`;
# on NixOS it resolves to the store path, which dies when old generations are
# GC'd after a system switch (nix-collect-garbage — topgrade automates it).
# Prefer the stable bin path when one exists (subprocesses like
# zellij/tmux/GUI shells inherit SHELL and fall back to bash if it is stale).
#
# The macOS stable path is DERIVED from the running binary
# (Cellar/<formula>/<version> -> <prefix>/bin/fish) rather than hardcoded to
# /opt/homebrew/bin/fish, because this file is shared with NixOS (no
# /opt/homebrew at all) and brew's prefix varies (Intel: /usr/local,
# relocatable installs). On NixOS, /run/current-system/sw/bin/fish (created by
# programs.fish.enable) re-points itself on every switch, so it never goes
# stale. `test -x` keeps the raw path where neither stable alias exists.
set -l fish_cmd (status fish-path)
if string match -q '*Cellar*' -- "$fish_cmd"
    set -l stable_fish (string replace -r '/Cellar/[^/]+/[^/]+' '' -- "$fish_cmd")
    test -x "$stable_fish"; and set fish_cmd "$stable_fish"
else if test "$IS_NIXOS" = true; and test -x /run/current-system/sw/bin/fish
    set fish_cmd /run/current-system/sw/bin/fish
end
set -gx SHELL "$fish_cmd"

# macOS login-shell guard: UserShell must be the version-stable brew path
# (/opt/homebrew/bin/fish), never a Cellar version path — `brew upgrade fish`
# deletes the old Cellar dir, and terminals then silently fall back to bash.
# Never set it with `chsh -s (which fish)`, which can resolve to Cellar.
if test "$IS_DARWIN" = true; and status is-interactive
    set -l user_shell (dscl . -read "/Users/$USER" UserShell 2>/dev/null | string replace -r '^UserShell:\s*' '')
    if string match -q '*Cellar*' -- "$user_shell"
        echo "warning: login shell is versioned ($user_shell) — run: chsh -s $SHELL" >&2
    end
end

# tmux server guard: a long-lived server caches the startup SHELL as its
# default-shell in option tables consulted at pane launch: the server
# table (-s) and the global session table (-g), which every new session
# copies. Both are validated only at set-time, so a later `brew upgrade
# fish` (macOS) or generation GC (NixOS) deletes the cached path and pane
# launches silently fall back to bash — even though UserShell and $SHELL
# are correct. Repair stale tables in place; a warning alone would be
# buried instantly by the tmux auto-attach in config.fish. An EMPTY table
# means a fresh server that never cached a path (it resolves from the
# passwd UserShell, already stable) — leave it alone, else the guard fires
# on every server start. Fall back to warning when not writable.
if status is-interactive; and command -q tmux; and tmux ls >/dev/null 2>&1
    set -l tmux_server_shell (tmux show-options -qs default-shell 2>/dev/null | string replace -r '^\S+\s+' '')
    # -gq reads the GLOBAL session table (what every new session copies);
    # -q alone would resolve to the current target session and can mask a
    # stale global value.
    set -l tmux_global_shell (tmux show-options -gq default-shell 2>/dev/null | string replace -r '^\S+\s+' '')
    set -l tmux_stale ''
    if test -n "$tmux_server_shell"; and test "$tmux_server_shell" != "$SHELL"
        set tmux_stale "server ($tmux_server_shell)"
    end
    if test -n "$tmux_global_shell"; and test "$tmux_global_shell" != "$SHELL"
        set tmux_stale "$tmux_stale global ($tmux_global_shell)"
    end
    if test -n "$tmux_stale"
        if tmux set-option -g default-shell "$SHELL" 2>/dev/null; and tmux set-option -s default-shell "$SHELL" 2>/dev/null; and tmux set-environment -g SHELL "$SHELL" 2>/dev/null
            echo "notice: repaired stale tmux default-shell:$tmux_stale → $SHELL" >&2
        else
            echo "warning: stale tmux default-shell:$tmux_stale — run: tmux set-option -g default-shell $SHELL; tmux set-option -s default-shell $SHELL; tmux set-environment -g SHELL $SHELL" >&2
        end
    end
end

# Remove Fish default greeting
set -g fish_greeting

# Load Fish hybrid key bindings
set -g fish_key_bindings fish_hybrid_key_bindings

# Reduce escape key time delay to improve responsiveness
# Reference: https://github.com/fish-shell/fish-shell/issues/6590
set -g fish_escape_delay_ms 10

# Configure cursor shape to emulate Vim's behavior
# Reference: https://fishshell.com/docs/current/interactive.html#vi-mode-commands
set -g fish_vi_force_cursor 1
set -g fish_cursor_default block # Normal and visual mode cursor
set -g fish_cursor_insert line # Insert mode cursor
set -g fish_cursor_replace_one underscore # Replace mode cursor
set -g fish_cursor_visual block # Visual mode cursor

# --- Editor Configuration ---

set -gx default_hx hx
set -gx EDITOR $default_hx
set -gx VISUAL $EDITOR
set -gx GIT_EDITOR $EDITOR

# --- Pager Configuration ---
# moor replaces less: syntax highlighting, ANSI color passthrough, follow mode,
# quit-if-one-screen — works out of the box with zero config.
if command -q moor
    set -gx PAGER moor
    set -gx MANPAGER moor
else
    set -gx PAGER less
    set -gx MANPAGER less
end

# --- Theme Configuration (Dracula Official) ---

# Syntax Highlighting Colors
set -g fish_color_autosuggestion 6272a4
set -g fish_color_cancel ff5555 --reverse
set -g fish_color_command 8be9fd
set -g fish_color_comment 6272a4
set -g fish_color_cwd 50fa7b
set -g fish_color_cwd_root red
set -g fish_color_end ffb86c
set -g fish_color_error ff5555
set -g fish_color_escape ff79c6
set -g fish_color_history_current --bold
set -g fish_color_host bd93f9
set -g fish_color_host_remote bd93f9
set -g fish_color_keyword ff79c6
set -g fish_color_normal f8f8f2
set -g fish_color_operator 50fa7b
set -g fish_color_option ffb86c
set -g fish_color_param bd93f9
set -g fish_color_quote f1fa8c
set -g fish_color_redirection f8f8f2
set -g fish_color_search_match --background=44475a
set -g fish_color_selection --background=44475a
set -g fish_color_status ff5555
set -g fish_color_user 8be9fd
set -g fish_color_valid_path --underline

# Pager Colors
set -g fish_pager_color_background
set -g fish_pager_color_completion f8f8f2
set -g fish_pager_color_description 6272a4
set -g fish_pager_color_prefix 8be9fd
set -g fish_pager_color_progress 6272a4
set -g fish_pager_color_secondary_background
set -g fish_pager_color_secondary_completion f8f8f2
set -g fish_pager_color_secondary_description 6272a4
set -g fish_pager_color_secondary_prefix 8be9fd
set -g fish_pager_color_selected_background --background=44475a
set -g fish_pager_color_selected_completion f8f8f2
set -g fish_pager_color_selected_description 6272a4
set -g fish_pager_color_selected_prefix 8be9fd

# --- Tool Configuration ---

# Set colors for LS and EZA using 'vivid' if available
if type -q vivid
    source_transient vivid 'echo "set -gx LS_COLORS (vivid generate dracula)"' $__fish_config_dir/variables.fish
    set -gx EZA_COLORS $LS_COLORS
end

# Set colors for bat pager
set -gx BAT_THEME Dracula

# Set fd as the default source for fzf (used by tmux-fzf and any CLI that shells out to fzf).
# Excluded folders live in fd/ignore, not here.
set -gx FZF_DEFAULT_COMMAND 'fd --type file'

# Dracula colors for fzf. Single line on purpose: systemd refuses to import
# environment values containing newlines.
set -gx FZF_DEFAULT_OPTS '--reverse --color=fg:#f8f8f2,bg:#282a36,hl:#bd93f9 --color=fg+:#f8f8f2,bg+:#44475a,hl+:#bd93f9 --color=info:#ffb86c,prompt:#50fa7b,pointer:#ff79c6 --color=marker:#ff79c6,spinner:#ffb86c,header:#6272a4 --bind "tab:down,shift-tab:up,change:top,ctrl-j:toggle+down,ctrl-k:toggle+up,ctrl-a:select-all,ctrl-d:deselect-all,ctrl-t:top,ctrl-o:execute($EDITOR {} < /dev/tty > /dev/tty 2>&1)+abort"'

# Set default web browser to Firefox if available
if command -q firefox
    set -gx BROWSER firefox
end

# Configure system environment variables
set -gx JULIA_NUM_THREADS 8
set -gx TMPDIR /tmp

# Homebrew: skip confirmation prompts on install/upgrade
set -gx HOMEBREW_NO_ASK 1

# Ensure XDG variables are set and exported (standard for NixOS and professional macOS setups)
set -q XDG_CONFIG_HOME; or set -gx XDG_CONFIG_HOME "$HOME/.config"
set -q XDG_DATA_HOME; or set -gx XDG_DATA_HOME "$HOME/.local/share"
set -q XDG_STATE_HOME; or set -gx XDG_STATE_HOME "$HOME/.local/state"

set -gx RIPGREP_CONFIG_PATH "$XDG_CONFIG_HOME/ripgrep/ripgreprc"

# Disable user Python pip by default to avoid conflicts with pre-commit
set -gx PIP_USER false

# Set GPG_TTY for GPG agent
if test -z "$GPG_TTY"
    if status is-interactive
        set -gx GPG_TTY (tty)
    end
end

# Set input method environment variables
set -gx GTK_IM_MODULE ibus
set -gx QT_IM_MODULE ibus
set -gx XMODIFIERS @im=ibus

# Define time zones for easy access
set -gx TZ_LIST "CET,Central European Time;UTC,Coordinated Universal Time;US/Eastern,Eastern Standard Time;US/Pacific,Pacific Standard Time;Asia/Singapore, Singapore;Mexico/General"

# Define libvirt as the default vagrant provider
set -gx VAGRANT_DEFAULT_PROVIDER libvirt
