# Yard

Yard is an [Omarchy](https://omarchy.org) bar plugin for Laravel projects. The bar shows a land-plots icon. Hover it for the PHP version. Left-click opens Applications, Services, and PHP.

Applications lists the Laravel apps directly inside `~/Projects` and `~/Work`. Favorites stay at the top. The inspector opens the project in the browser, Zed, a terminal, or the file manager. PHP and Node chips on that project write `mise.toml`, and for Node also `.nvmrc`. A new terminal in that folder picks the versions up.

Browser runs `php artisan serve` on `127.0.0.1`, on a port from 8100 to 8199. The address stays on this machine.

Services lists Mailpit, MySQL, MariaDB, PostgreSQL, MongoDB, Redis, Valkey, Meilisearch, Typesense, and Reverb. Mailpit can be started and stopped. The others show as not installed until that program is on the machine. Mailpit's detail includes the `MAIL_*` lines for a Laravel `.env`.

PHP sets the version every terminal uses, or the version for the application you selected. It also shows the memory limit, upload size, and post size the `php` command is using.

Sites open on `127.0.0.1`. Yard does not change DNS and does not install nginx.

## Install

```bash
omarchy plugin add https://github.com/jonascamitzryden/omarchy-yard.git --enable
omarchy bar put camitzryden.yard --section right
```

Review the code before enabling it. A plugin runs inside the Omarchy shell.

The current GitHub Release is **0.1.0 Alpha 7** (`v0.1.0-alpha.7`), a prerelease. Later pushes stay on alpha until the channel moves to beta, rc, then stable. See `AGENTS.md`.

## Use

The bar icon stays while Yard is enabled. Left-click it for the card. The tooltip names the PHP version. Quit on that card closes the card.

Search for Omarchy Yard in the app launcher and press Enter to open Yard in its own window. Quit in that window closes the window. Opening it again focuses the window that is already there.

On Applications, pick a project. Browser, Editor, Terminal, and Folder use that folder only. Favorite moves it to the top of the list. The PHP and Node chips isolate that project. All terminals, on the PHP page, is the version every other folder uses.

On Services, Mailpit's Stop and Start talk to your user service. Open shows its mailbox at `http://127.0.0.1:8025` while it is running.

On PHP, pick an installed version or type one such as `8.4`, `22`, or `8.4.28` and choose Use. Show releases fetches the latest versions from the network once, when asked. Right-click the bar icon to read the local versions again.

PHP installs can take several minutes. A project change is picked up by a new prompt in that project. An All terminals change is picked up by a new terminal anywhere.

All terminals followed by the system package removes that tool from mise's global config and keeps the installed copies. On a project, All terminals removes only that project's pin.

## Add a language

Add one line to the catalog in `bin/yard`:

```text
python|Python|Scripts|python
```

The first field is the mise tool name. The last field is the binary under `/usr/bin`, used only to display the distro package. Then add `lang.python` and `role.python` to `i18n/en.json` if you want translated names. The panel lists the new tool on the next reload.
