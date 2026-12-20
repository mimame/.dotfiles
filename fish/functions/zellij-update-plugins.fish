function zellij-update-plugins
    set -l plugin_dir ~/.config/zellij/plugins
    mkdir -p $plugin_dir

    set -l plugins \
        "monocle|https://github.com/imsnif/monocle/releases/latest/download/monocle.wasm"

    for plugin in $plugins
        set -l name (string split "|" $plugin)[1]
        set -l url (string split "|" $plugin)[2]
        set -l path $plugin_dir/$name.wasm

        echo "Downloading $name..."
        curl -fsSL $url -o $path
        or echo "  ✗ $name failed"
    end

    echo "Done. Plugins in $plugin_dir"
end
