# Yard

Yard is an [Omarchy](https://omarchy.org) bar plugin for the languages a Laravel app needs: PHP, Node.js, Go, and Rust. It shows the PHP version on the bar.

The project list is the Laravel apps directly inside `~/Projects` and `~/Work`. Choose one, then choose a version. That writes `mise.toml` in the project, and for Node also `.nvmrc`. Open a terminal in that folder and mise uses those versions there. Other folders keep the versions under All terminals.

All terminals writes the global pin in `~/.config/mise/config.toml`. Yard does not change Arch packages, and it does not set `PHP_INI_SCAN_DIR`.

Yard does not serve `*.test` addresses, and it does not run nginx or dnsmasq.

## Install

```bash
omarchy plugin add https://github.com/jonascamitzryden/omarchy-yard.git --enable
omarchy bar put camitzryden.yard --section right
```

Review the code before enabling it. A plugin runs inside the Omarchy shell.

The current GitHub Release is **0.1.0 Alpha 1** (`v0.1.0-alpha.1`), a prerelease. Later pushes stay on alpha until the channel moves to beta, rc, then stable. See `AGENTS.md`.

## Use

Left-click the PHP version on the bar. Choose a project, or All terminals. Then pick an installed version, or type one such as `8.4`, `22`, or `8.4.28` and choose Use. Show releases fetches the latest versions from the network once, when asked. Right-click the bar icon to read the local versions again.

PHP installs can take several minutes. A project change is picked up by a new prompt in that project. An All terminals change is picked up by a new terminal anywhere.

All terminals followed by the system package removes that tool from mise's global config and keeps the installed copies. On a project, All terminals removes only that project's pin.

## Add a language

Add one line to the catalog in `bin/yard`:

```text
python|Python|Scripts|python
```

The first field is the mise tool name. The last field is the binary under `/usr/bin`, used only to display the distro package. Then add `lang.python` and `role.python` to `i18n/en.json` if you want translated names. The panel lists the new tool on the next reload.
