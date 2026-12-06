# Yard

Yard is an [Omarchy](https://omarchy.org) bar plugin for Laravel projects. The bar shows a land-plots icon. Hover it for the PHP version. Left-click opens Applications, Services, and PHP.

Applications lists the Laravel apps directly inside `~/Projects` and `~/Work`. Favorites stay at the top. The inspector opens the project in the browser, Zed, a terminal, or the file manager. The closed PHP dropdown shows that project's pin, or the global PHP when the project has none. Picking another version pins the project and restarts its site on that PHP. The closed Node dropdown shows the project's pin, or the global Node version. Picking another version writes `mise.toml` and `.nvmrc` for the next terminal in that folder. When the project's own `package.json` names `engines.node`, the inspector shows that range. When Composer or npm files are missing, the inspector shows the command to run in that folder: `composer install`, `npm install`, or `npm run build`.

Add links a folder from anywhere that has `artisan`, `composer.json`, or `public/index.php`. Hide takes a parked or linked application off the card and off its `.test` name and leaves the files in place. Show puts it back. Remove from Yard unlinks a linked folder and leaves that folder on disk.

Browser opens `http://<project>.test`. nginx on `127.0.0.1:80` reads the name and proxies to that project's mise PHP. The private port stays off the card. Install the PHP from Install, Development, PHP. Yard does not use the distro `php` package.

Services lists Mailpit, MySQL, MariaDB, PostgreSQL, MongoDB, Redis, Valkey, Meilisearch, Typesense, and Reverb. Mailpit can be started and stopped. The others show as not installed until that program is on the machine. Mailpit's detail includes the `MAIL_*` lines for a Laravel `.env`.

Install adds a PHP, Node, Go, or Rust version and does not switch anything. Use assigns that version. With no application selected, Use sets the version every terminal uses, and for PHP it restarts running sites that have no pin. With an application selected, Use assigns that project. PHP restarts that one site. Node writes `mise.toml` and `.nvmrc`. Go and Rust write the pin for the next terminal. Remove refuses a version a project or the global pin still uses. PHP settings save the memory limit and max upload for that mise version and restart the sites running it.

## Install

```bash
omarchy plugin add https://github.com/jonascamitzryden/omarchy-yard.git --enable
omarchy bar put camitzryden.yard --section right
~/.config/omarchy/plugins/camitzryden.yard/bin/yard front install
```

Review the code before enabling it. A plugin runs inside the Omarchy shell.

`yard front install` asks for an administrator password. It answers `.test` names on the loopback and starts nginx on `127.0.0.1:80`. It does not change the Wi-Fi DNS. Ordinary names keep using the resolver you already have. `yard front down` removes that route.

The current GitHub Release is **0.1.0 Alpha 9** (`v0.1.0-alpha.9`), a prerelease. Later pushes stay on alpha until the channel moves to beta, rc, then stable. See `AGENTS.md`.

## Use

The bar icon stays while Yard is enabled. Left-click it for the card. The tooltip names the PHP version. Quit on that card closes the card.

Search for Omarchy Yard in the app launcher and press Enter to open Yard in its own window. The window is the same card, wider: Yard sits in the title row with Applications, Services, and PHP, and a project that still needs a command shows that command in one notice. Quit in that window closes the window. Opening it again focuses the window that is already there.

On Applications, pick a project. Browser, Editor, Terminal, and Folder use that folder only. Favorite moves it to the top of the list. The closed PHP dropdown shows that project's pin, or the global PHP when it has none. Picking a version serves that site with it. All terminals appears in that menu when the project has a pin and puts the site back on the global PHP. The closed Node dropdown shows the project's pin or the global Node version. On the PHP page, with no project selected, All terminals is the PHP every other running site uses.

On Services, Mailpit's Stop and Start talk to your user service. Open shows its mailbox at `http://127.0.0.1:8025` while it is running.

On PHP, Install adds a version such as `8.4`, `22`, or `8.4.28`. Use assigns an installed version. Show releases lists versions you can install. Remove is off while a project or the global pin still uses that version. Update installs the newest patch of that minor. Memory limit and max upload save for the PHP version named on that block. Right-click the bar icon to read the local versions again.

PHP installs can take several minutes. Choosing PHP for one project restarts that site's server. Choosing it with no project selected restarts every running site that has no PHP pin of its own. Node still follows the next terminal.

All terminals followed by the system package removes that tool from mise's global config and keeps the installed copies. On a project, All terminals removes only that project's pin.

## Add a language

Add one line to the catalog in `bin/yard`:

```text
python|Python|Scripts|python
```

The first field is the mise tool name. The last field is the binary under `/usr/bin`, used only to display the distro package. Then add `lang.python` and `role.python` to `i18n/en.json` if you want translated names. The panel lists the new tool on the next reload.
