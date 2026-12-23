function imgdup --description "Visually similar images by perceptual hash (czkawka image): PNG saved as JPG, resized or recompressed photos"
    # Byte comparison (dedup, lintfs) cannot see these; this index can.
    # Reports only on purpose: review thumbnails in krokiet (the TUI shipped
    # with czkawka), or delete per run on a raw czkawka_cli image call with -D.
    if test (count $argv) -eq 0
        echo "Usage: imgdup <dir> [dir...]"
        return 1
    end

    # clap derive takes Vec args one value per occurrence: each path needs its own -d
    set -l args
    for d in $argv
        set -a args -d "$d"
    end
    command czkawka_cli image $args -E DEFAULT -E '$TRASH' -X
end
