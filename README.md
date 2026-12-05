# Yard

Yard is an [Omarchy](https://omarchy.org) bar plugin for the languages a Laravel app needs: PHP, Node.js, Go, and Rust. It shows the PHP version on the bar. Click it to switch the version a new terminal will use, or to install one that is not on the machine yet.

It uses [mise](https://mise.jdx.dev), which Omarchy already ships. Switching writes the global pin in `~/.config/mise/config.toml`. It does not change Arch packages, and it does not set `PHP_INI_SCAN_DIR`.

This is the toolchain half of a Laravel setup. It does not serve `*.test` sites, and it does not run nginx or dnsmasq.

## Install

```bash
omarchy plugin add https://github.com/jonascamitzryden/omarchy-yard.git --enable
omarchy bar put camitzryden.yard --section right
```

Review the code before enabling it. A plugin runs inside the Omarchy shell.

## Use

Left-click the PHP version on the bar. Pick an installed version, or type one such as `8.4` or `8.4.28` and choose Use. Show releases fetches the latest versions from the network once, when asked. Right-click the bar icon to read the local versions again.

PHP installs can take several minutes. Open a new terminal after a change.

Choosing the system package removes that tool from mise's global config and keeps the installed copies.

## Add a language

Add one line to the catalog in `bin/yard`:

```text
python|Python|Scripts|python
```

The first field is the mise tool name. The last field is the binary under `/usr/bin`, used only to display the distro package. Then add `lang.python` and `role.python` to `i18n/en.json` if you want translated names. The panel lists the new tool on the next reload.
