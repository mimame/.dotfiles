{
  pkgs ? import (fetchTarball "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst") { },
}:

pkgs.mkShell {
  packages = with pkgs; [
    # Core framework
    prek

    # Security tools
    ripsecrets
    gitleaks

    # Formatting and Linting (used by treefmt and actionlint)
    treefmt
    nixfmt
    fish
    shfmt
    shellcheck
    stylua
    taplo
    jaq
    statix
    yamlfmt
    actionlint
    go
    golangci-lint
    commitlint
  ];
}
