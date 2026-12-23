function dedup --description "Byte-identical files by content (czkawka dup): same PDF twice, same download in two folders"
    # Content matching, so recompressed or resized photos are invisible here:
    # that is imgdup's job. Report-only on purpose: delete modes (-D, -Q, -y)
    # belong on a raw czkawka_cli call, per run.
    # Defaults: the app's own exclusion set plus the OS trash, one filesystem,
    # prehash cache reused, files under 8 KiB skipped.
    if test (count $argv) -eq 0
        echo "Usage: dedup <dir> [dir...]"
        return 1
    end

    # clap derive takes Vec args one value per occurrence: each path needs its own -d
    set -l args
    for d in $argv
        set -a args -d "$d"
    end
    command czkawka_cli dup $args -E DEFAULT -E '$TRASH' -X -u
end
