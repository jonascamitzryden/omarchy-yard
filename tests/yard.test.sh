#!/usr/bin/env bash
# Regression checks for the Yard helper. Version text that looks like markup
# must never reach mise, and it must not survive into JSON the panel displays.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
yard="$root/bin/yard"
work=$(mktemp -d)
sleepers=()
cleanup() {
  local pid
  for pid in "${sleepers[@]+"${sleepers[@]}"}"; do
    kill -TERM "$pid" 2>/dev/null || true
  done
  rm -rf "$work"
}
trap cleanup EXIT

cat > "$work/mise" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "which" ]]; then
  exit 1
fi
printf '%s\n' "$*" >> "${YARD_FAKE_LOG:?}"
if [[ "$1" == "--yes" && "$3" == "ls" ]]; then
  exit 0
fi
if [[ "$1" == "ls" && "$2" == "--json" ]]; then
  cat <<'JSON'
{
  "node": [
    {"version": "26.13.0", "installed": true, "active": true},
    {"version": "<img src=\"https://example.invalid/tracker\">", "installed": true, "active": false}
  ],
  "php": [
    {"version": "8.4.28", "installed": true, "active": false}
  ]
}
JSON
  exit 0
fi
if [[ "$1" == "ls-remote" ]]; then
  printf '%s\n' "8.4.28" "<img src=\"https://example.invalid/tracker\">" "not a version" "8.5.13"
  exit 0
fi
exit 0
EOF
chmod +x "$work/mise" "$yard"
mkdir -p "$work/bin"

cat > "$work/bin/php" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == *ini_get* ]]; then
  printf '%s\n' '128M' '2M' '8M' '/etc/php/php.ini'
  exit 0
fi
printf '%s' '8.5.13'
EOF
cat > "$work/bin/node" <<'EOF'
#!/usr/bin/env bash
printf '%s' '<img src="https://example.invalid/tracker">'
EOF
chmod +x "$work/bin/php" "$work/bin/node"

export YARD_MISE="$work/mise"
export YARD_BIN_ROOT="$work/bin"
export YARD_FAKE_LOG="$work/log"
: > "$YARD_FAKE_LOG"

status=$(YARD_FAKE_LOG="$work/status-log" "$yard" status)
printf '%s' "$status" | jq -e . >/dev/null
[[ "$status" != *"<"* ]]
[[ "$status" != *"example.invalid"* ]]
printf '%s' "$status" | jq -e '.mise == true and (.languages | length == 4)' >/dev/null
printf '%s' "$status" | jq -e '
  .languages[] | select(.id == "node")
  | .active == "26.13.0" and .installed == ["26.13.0"] and .source == "mise"
' >/dev/null
printf '%s' "$status" | jq -e '
  .languages[] | select(.id == "php")
  | .system == "8.5.13" and .installed == ["8.4.28"] and .source == "system"
' >/dev/null
printf '%s' "$status" | jq -e '
  .languages[] | select(.id == "node") | .system == ""
' >/dev/null

: > "$YARD_FAKE_LOG"
set +e
bad=$("$yard" use php '<img src="https://example.invalid/tracker">' 2>/dev/null)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ "$bad" != *"<"* ]]
printf '%s' "$bad" | jq -e '.ok == false' >/dev/null
[[ ! -s "$YARD_FAKE_LOG" ]]

: > "$YARD_FAKE_LOG"
set +e
bad=$("$yard" use 'php;id' '8.4.28')
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ ! -s "$YARD_FAKE_LOG" ]]

"$yard" use php 8.4.28 >/dev/null
grep -qx -- '--yes --quiet use --global --pin php@8.4.28' "$YARD_FAKE_LOG"

: > "$YARD_FAKE_LOG"
"$yard" unuse node >/dev/null
grep -qx -- '--yes --quiet unuse --global --no-prune node' "$YARD_FAKE_LOG"

releases=$("$yard" releases php)
[[ "$releases" != *"<"* ]]
[[ "$releases" != *"example.invalid"* ]]
printf '%s' "$releases" | jq -e '.ok == true and .versions == ["8.5.13", "8.4.28"]' >/dev/null

park="$work/park"
mkdir -p "$park/demo" "$park/evil-target"
printf '%s\n' '<?php' > "$park/demo/artisan"
mkdir -p "$park/demo/public"
printf '%s\n' '<?php' > "$park/demo/public/index.php"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/demo/composer.json"
printf '%s\n' 'php = "8.4.28"' > "$park/demo/mise.toml"
printf '%s\n' '22' > "$park/demo/.nvmrc"
printf '%s\n' '{"engines":{"node":"^22"}}' > "$park/demo/package.json"
printf '%s\n' '{"engines":{"node":"<img src=\"https://example.invalid/tracker\">"}}' > "$park/evil-target/package.json"
mkdir -p "$park/quiet"
printf '%s\n' '<?php' > "$park/quiet/artisan"
printf '%s\n' '{"private":true}' > "$park/quiet/package.json"
printf '%s\n' '{"require":{"php":"<img src=\"https://example.invalid/tracker\">"}}' > "$park/evil-target/composer.json"
ln -s "$park/evil-target" "$park/linked"
mkdir -p "$park/bad name"
mkdir -p "$park/partial/vendor" "$park/whole/vendor/demo/pkg" "$park/whole/vendor/demo/other"
mkdir -p "$park/badlock/vendor" "$park/assets/vendor" "$park/assets/node_modules" "$park/assets/public"
mkdir -p "$park/built/vendor" "$park/built/node_modules" "$park/built/public/build" "$park/linklock/vendor"
printf '%s\n' '<?php' > "$park/partial/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/partial/composer.json"
printf '%s\n' '<?php' > "$park/partial/vendor/autoload.php"
printf '%s\n' '{"packages":[{"name":"demo/pkg"},{"name":"demo/other"}]}' > "$park/partial/composer.lock"
printf '%s\n' '<?php' > "$park/whole/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/whole/composer.json"
printf '%s\n' '<?php' > "$park/whole/vendor/autoload.php"
printf '%s\n' '{"packages":[{"name":"demo/pkg"},{"name":"demo/other"}]}' > "$park/whole/composer.lock"
printf '%s\n' '<?php' > "$park/badlock/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/badlock/composer.json"
printf '%s\n' '<?php' > "$park/badlock/vendor/autoload.php"
printf '%s\n' '{"packages":[{"name":"<img/src"}]}' > "$park/badlock/composer.lock"
printf '%s\n' '<?php' > "$park/assets/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/assets/composer.json"
printf '%s\n' '<?php' > "$park/assets/vendor/autoload.php"
printf '%s\n' '{"packages":[]}' > "$park/assets/composer.lock"
printf '%s\n' '<?php' > "$park/assets/public/index.php"
printf '%s\n' '{"scripts":{"build":"vite build"}}' > "$park/assets/package.json"
printf '%s\n' '<?php' > "$park/built/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/built/composer.json"
printf '%s\n' '<?php' > "$park/built/vendor/autoload.php"
printf '%s\n' '{"packages":[]}' > "$park/built/composer.lock"
printf '%s\n' '<?php' > "$park/built/public/index.php"
printf '%s\n' '{"scripts":{"build":"vite build"}}' > "$park/built/package.json"
printf '%s\n' '{}' > "$park/built/public/build/manifest.json"
printf '%s\n' '<?php' > "$park/linklock/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/linklock/composer.json"
printf '%s\n' '<?php' > "$park/linklock/vendor/autoload.php"
printf '%s\n' '{"packages":[{"name":"demo/pkg"}]}' > "$park/whole/../lock-target.json"
ln -s "$park/whole/../lock-target.json" "$park/linklock/composer.lock"

: > "$YARD_FAKE_LOG"
sites=$(YARD_PARK_ROOT="$park" YARD_STATE="$work/state" "$yard" sites)
[[ "$sites" != *"<"* ]]
[[ "$sites" != *"example.invalid"* ]]
[[ "$sites" != *"vite build"* ]]
printf '%s' "$sites" | jq -e --arg park "$(basename "$park")" '
  .ok == true
  and ([.sites[].name] | index("demo"))
  and ([.sites[].name] | index("linked") | not)
  and ([.sites[].name] | index("bad name") | not)
  and (([.sites[] | select(.name == "demo")][0].phpWants) == "^8.4")
  and (([.sites[] | select(.name == "demo")][0].nodeWants) == "^22")
  and (([.sites[] | select(.name == "demo")][0].nvmrc) == "22")
  and (([.sites[] | select(.name == "quiet")][0].nodeWants) == "")
  and (([.sites[] | select(.name == "evil-target")][0].nodeWants) == "")
  and (([.sites[] | select(.name == "demo")][0].setupComposer) == "composer install")
  and (([.sites[] | select(.name == "demo")][0].setupPackage) == "")
  and (([.sites[] | select(.name == "demo")][0].setupMissing) == 0)
  and (([.sites[] | select(.name == "demo")][0].setupNpm) == "npm install")
  and (([.sites[] | select(.name == "demo")][0].setupBuild) == "")
  and (([.sites[] | select(.name == "quiet")][0].setupComposer) == "")
  and (([.sites[] | select(.name == "quiet")][0].setupNpm) == "npm install")
  and (([.sites[] | select(.name == "partial")][0].setupComposer) == "composer install")
  and (([.sites[] | select(.name == "partial")][0].setupPackage) == "demo/pkg")
  and (([.sites[] | select(.name == "partial")][0].setupMissing) == 2)
  and (([.sites[] | select(.name == "partial")][0].setupNpm) == "")
  and (([.sites[] | select(.name == "whole")][0].setupComposer) == "")
  and (([.sites[] | select(.name == "badlock")][0].setupComposer) == "composer install")
  and (([.sites[] | select(.name == "badlock")][0].setupPackage) == "")
  and (([.sites[] | select(.name == "badlock")][0].setupMissing) == 1)
  and (([.sites[] | select(.name == "assets")][0].setupBuild) == "npm run build")
  and (([.sites[] | select(.name == "assets")][0].setupNpm) == "")
  and (([.sites[] | select(.name == "assets")][0].setupComposer) == "")
  and (([.sites[] | select(.name == "built")][0].setupBuild) == "")
  and (([.sites[] | select(.name == "linklock")][0].setupComposer) == "")
  and (([.sites[] | select(.name == "demo")][0].tools[] | select(.id == "php") | .from) == "project")
  and (([.sites[] | select(.name == "demo")][0].tools[] | select(.id == "php") | .version) == "8.4.28")
  and (([.sites[] | select(.name == "demo")][0].favorite) == false)
  and (([.sites[] | select(.name == "demo")][0].hasArtisan) == true)
  and (([.sites[] | select(.name == "demo")][0].hasFront) == true)
  and (([.sites[] | select(.name == "demo")][0].port) == 0)
  and (([.sites[] | select(.name == "demo")][0].phpServing) == "")
  and (([.sites[] | select(.name == "demo")][0].park) == $park)
' >/dev/null

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_PARK_ROOT="$park" "$yard" isolate '../demo' php 8.4.28)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ ! -s "$YARD_FAKE_LOG" ]]
[[ "$bad" != *"<"* ]]

demo=$(realpath "$park/demo")
YARD_PARK_ROOT="$park" "$yard" isolate demo php 8.4.28 >/dev/null
grep -F -- "--cd $demo" "$YARD_FAKE_LOG" >/dev/null
grep -F -- "--path $demo" "$YARD_FAKE_LOG" >/dev/null
grep -F -- "php@8.4.28" "$YARD_FAKE_LOG" >/dev/null
grep -F -- "--global" "$YARD_FAKE_LOG" && exit 1

: > "$YARD_FAKE_LOG"
YARD_PARK_ROOT="$park" "$yard" isolate demo node 22 >/dev/null
[[ "$(cat "$park/demo/.nvmrc")" == "22" ]]
grep -F -- "node@22" "$YARD_FAKE_LOG" >/dev/null
grep -F "php -S" "$YARD_FAKE_LOG" && exit 1

: > "$YARD_FAKE_LOG"
YARD_PARK_ROOT="$park" "$yard" unisolate demo php >/dev/null
grep -F -- "--no-prune php" "$YARD_FAKE_LOG" >/dev/null
grep -F -- "--global" "$YARD_FAKE_LOG" && exit 1

mkdir -p "$park/plain/public"
printf '%s\n' '<?php' > "$park/plain/artisan"
printf '%s\n' '<?php' > "$park/plain/public/index.php"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/plain/composer.json"
mkdir -p "$park/bare"
printf '%s\n' '<?php' > "$park/bare/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/bare/composer.json"
printf '%s\n' '<?php' > "$park/evil-target/artisan"

for hook in editor terminal opener systemctl; do
  cat > "$work/bin/$hook" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == *ini_get* || "$*" == *PHP_VERSION* ]]; then
  printf '%s' '8.5.13'
  exit 0
fi
if [[ "${1:-}" == "--user" && "${2:-}" == "is-active" && "${3:-}" == "mailpit" ]]; then
  printf '%s\n' active
  exit 0
fi
if [[ "${1:-}" == "version" ]]; then
  printf '%s\n' 'mailpit v1.2.3 compiled'
  printf '%s\n' '<img src="https://example.invalid/tracker">'
  exit 0
fi
printf '%s\n' "RAN $*" >> "${YARD_FAKE_LOG:?}"
EOF
  chmod +x "$work/bin/$hook"
done

export YARD_STATE="$work/state"
export YARD_EDITOR="$work/bin/editor"
export YARD_TERMINAL="$work/bin/terminal"
export YARD_OPENER="$work/bin/opener"
export YARD_SYSTEMCTL="$work/bin/systemctl"
export XDG_CONFIG_HOME="$work/config"
mkdir -p "$YARD_STATE" "$XDG_CONFIG_HOME"

ini=$(YARD_PARK_ROOT="$park" "$yard" phpini)
[[ "$ini" != *"<"* ]]
printf '%s' "$ini" | jq -e '.memory == "128M" and .upload == "2M" and .post == "8M" and .ini == "/etc/php/php.ini"' >/dev/null

star=$(YARD_PARK_ROOT="$park" "$yard" star demo)
printf '%s' "$star" | jq -e '.ok == true and .favorite == true and .site == "demo"' >/dev/null
grep -qx 'demo' "$YARD_STATE/favorites"
star=$(YARD_PARK_ROOT="$park" "$yard" star demo)
printf '%s' "$star" | jq -e '.favorite == false' >/dev/null
set +e
bad=$(YARD_PARK_ROOT="$park" "$yard" star '../demo')
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ "$bad" != *"<"* ]]
[[ ! -d "$park/../demo" || -d "$park/demo" ]]

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open '../demo' browser)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ ! -s "$YARD_FAKE_LOG" ]]
[[ "$bad" != *"<"* ]]

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open 'demo;id' editor)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ ! -s "$YARD_FAKE_LOG" ]]

demo=$(realpath "$park/demo")
: > "$YARD_FAKE_LOG"
opened=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open demo browser)
port=$(printf '%s' "$opened" | jq -r '.port')
[[ "$port" =~ ^81[0-9][0-9]$ ]]
printf '%s' "$opened" | jq -e --argjson port "$port" '.ok == true and .target == "browser" and .port == $port' >/dev/null
[[ "$(wc -l < "$YARD_FAKE_LOG")" -eq 2 ]]
router="$YARD_STATE/routers/demo.php"
grep -F "serve $YARD_MISE --cd $demo exec -- php@8.4.28 -S 127.0.0.1:$port -t $demo/public $router" "$YARD_FAKE_LOG" >/dev/null
grep -F "open $YARD_OPENER http://demo.test" "$YARD_FAKE_LOG" >/dev/null
grep -F "artisan serve" "$YARD_FAKE_LOG" && exit 1
[[ "$(grep -c RAN "$YARD_FAKE_LOG" || true)" -eq 0 ]]
grep -F "$demo/public" "$router" >/dev/null
grep -F "/index.php" "$router" >/dev/null
grep -F "evil" "$router" && exit 1
php -l "$router" >/dev/null
again=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open demo browser)
[[ "$(printf '%s' "$again" | jq -r '.port')" == "$port" ]]

mkdir -p "$park/novendor/public"
printf '%s\n' '<?php' 'require __DIR__."/vendor/autoload.php";' > "$park/novendor/artisan"
printf '%s\n' '<?php' 'require __DIR__."/../vendor/autoload.php";' > "$park/novendor/public/index.php"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/novendor/composer.json"
: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open novendor browser)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ ! -s "$YARD_FAKE_LOG" ]]
printf '%s' "$bad" | jq -e '.ok == false and (.error | test("composer install"))' >/dev/null
[[ "$bad" != *"Stack trace"* ]]
[[ "$bad" != *"<"* ]]

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open bare browser)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ ! -s "$YARD_FAKE_LOG" ]]
[[ "$bad" == *"public/index.php"* ]]
[[ "$bad" != *"<"* ]]

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_PARK_ROOT="$park" "$yard" open demo browser)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and (.error | test("PHP 8.4.28 is not installed"))' >/dev/null
[[ "$bad" != *"<"* ]]
grep -F "php -S" "$YARD_FAKE_LOG" && exit 1
grep -F "artisan" "$YARD_FAKE_LOG" && exit 1

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_PARK_ROOT="$park" "$yard" open plain browser)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and (.error | test("Install, Development, PHP"))' >/dev/null
grep -F "php -S" "$YARD_FAKE_LOG" && exit 1

plain=$(realpath "$park/plain")
: > "$YARD_FAKE_LOG"
opened=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open plain browser)
port=$(printf '%s' "$opened" | jq -r '.port')
grep -F "serve $YARD_MISE --cd $plain exec -- php -S 127.0.0.1:$port -t $plain/public $YARD_STATE/routers/plain.php" "$YARD_FAKE_LOG" >/dev/null
grep -F "open $YARD_OPENER http://plain.test" "$YARD_FAKE_LOG" >/dev/null
grep -F "$work/bin/php" "$YARD_FAKE_LOG" && exit 1
[[ "$(grep -c RAN "$YARD_FAKE_LOG" || true)" -eq 0 ]]

printf '%s\n' '<?php return false;' > "$park/plain/server.php"
: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open plain browser >/dev/null
grep -F "$plain/server.php" "$YARD_STATE/routers/plain.php" >/dev/null
php -l "$YARD_STATE/routers/plain.php" >/dev/null

: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open demo editor >/dev/null
grep -qx "edit $YARD_EDITOR $demo" "$YARD_FAKE_LOG"
[[ "$(grep -c RAN "$YARD_FAKE_LOG" || true)" -eq 0 ]]

: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open demo terminal >/dev/null
grep -qx "terminal $YARD_TERMINAL --dir=$demo" "$YARD_FAKE_LOG"

: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open demo folder >/dev/null
grep -qx "folder $YARD_OPENER $demo" "$YARD_FAKE_LOG"

services=$(YARD_PARK_ROOT="$park" "$yard" services)
[[ "$services" != *"<"* ]]
[[ "$services" != *"example.invalid"* ]]
printf '%s' "$services" | jq -e '
  .ok == true
  and (([.services[] | select(.id == "mysql")][0].installed) == false)
  and (([.services[] | select(.id == "mysql")][0].running) == false)
  and (([.services[] | select(.id == "mysql")][0].port) == 0)
  and (([.services[] | select(.id == "mailpit")][0].installed) == false)
' >/dev/null

mkdir -p "$XDG_CONFIG_HOME/systemd/user"
printf '%s\n' '[Install]' 'WantedBy=default.target' > "$XDG_CONFIG_HOME/systemd/user/mailpit.service"
cp "$work/bin/systemctl" "$work/bin/mailpit"
services=$(YARD_PARK_ROOT="$park" "$yard" services)
[[ "$services" != *"<"* ]]
[[ "$services" != *"example.invalid"* ]]
printf '%s' "$services" | jq -e '
  ([.services[] | select(.id == "mailpit")][0]
    | .installed == true and .running == true and .controllable == true
      and .autostart == true and .version == "1.2.3" and .port == 8025 and .extraPort == 1025)
  and (([.services[] | select(.id == "mysql")][0].controllable) == false)
' >/dev/null

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" service start mysql)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ ! -s "$YARD_FAKE_LOG" ]]
[[ "$bad" != *"<"* ]]

: > "$YARD_FAKE_LOG"
started=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" service start mailpit)
printf '%s' "$started" | jq -e '.ok == true and .id == "mailpit" and .running == true' >/dev/null
grep -qx "$YARD_SYSTEMCTL --user start mailpit" "$YARD_FAKE_LOG"
[[ "$(grep -c RAN "$YARD_FAKE_LOG" || true)" -eq 0 ]]

: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" service stop mailpit >/dev/null
grep -qx "$YARD_SYSTEMCTL --user stop mailpit" "$YARD_FAKE_LOG"

: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" service open mailpit >/dev/null
grep -qx "open $YARD_OPENER http://127.0.0.1:8025" "$YARD_FAKE_LOG"
[[ "$(grep -c RAN "$YARD_FAKE_LOG" || true)" -eq 0 ]]

cat > "$work/bin/php" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == *ini_get* ]]; then
  printf '%s\n' '<img src="https://example.invalid/tracker">' '2M' '8M' '/tmp/nope<img>'
  exit 0
fi
printf '%s' '8.5.13'
EOF
ini=$("$yard" phpini)
[[ "$ini" != *"<"* ]]
[[ "$ini" != *"example.invalid"* ]]
printf '%s' "$ini" | jq -e '.memory == "" and .upload == "2M" and .post == "8M" and .ini == ""' >/dev/null

desktop_home="$work/share"
launcher=$(XDG_DATA_HOME="$desktop_home" "$yard" launcher)
printf '%s' "$launcher" | jq -e '.ok == true and .action == "launcher" and .written == true' >/dev/null
desktop="$desktop_home/applications/camitzryden.yard.desktop"
grep -qx 'Name=Omarchy Yard' "$desktop"
grep -qx "Exec=$root/bin/yard window" "$desktop"
grep -qx "Icon=$root/assets/yard.svg" "$desktop"
[[ "$desktop" != *"<"* ]]
again=$(XDG_DATA_HOME="$desktop_home" "$yard" launcher)
printf '%s' "$again" | jq -e '.written == false' >/dev/null

: > "$YARD_FAKE_LOG"
dry_launcher=$(YARD_DRY=1 XDG_DATA_HOME="$work/dry-share" "$yard" launcher)
printf '%s' "$dry_launcher" | jq -e '.written == false' >/dev/null
[[ ! -e "$work/dry-share/applications/camitzryden.yard.desktop" ]]
grep -qx "launcher $work/dry-share/applications/camitzryden.yard.desktop" "$YARD_FAKE_LOG"

set +e
bad_home=$(XDG_DATA_HOME='/tmp/<img>' "$yard" launcher)
bad_home_status=$?
set -e
[[ $bad_home_status -ne 0 ]]
[[ "$bad_home" != *"<"* ]]

cat > "$work/hyprctl" <<'EOF'
#!/usr/bin/env bash
if [[ "$1" == "clients" ]]; then
  printf '%s\n' '[{"title":"Omarchy Yard","address":"0xabc"},{"title":"Other","address":"0x1;rm -rf /"}]'
  exit 0
fi
printf '%s\n' "dispatch $*" >> "${YARD_FAKE_LOG:?}"
EOF
chmod +x "$work/hyprctl"
: > "$YARD_FAKE_LOG"
focused=$(YARD_DRY=1 YARD_HYPRCTL="$work/hyprctl" "$yard" window)
printf '%s' "$focused" | jq -e '.ok == true and .focused == true' >/dev/null
grep -qx 'focus 0xabc' "$YARD_FAKE_LOG"
[[ "$(cat "$YARD_FAKE_LOG")" != *";"* ]]
[[ "$(grep -c dispatch "$YARD_FAKE_LOG" || true)" -eq 0 ]]

cat > "$work/hyprctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' '[{"title":"Omarchy Yard","address":"0x1;rm"}]'
EOF
chmod +x "$work/hyprctl"
cat > "$work/shell" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${YARD_FAKE_LOG:?}"
EOF
chmod +x "$work/shell"
: > "$YARD_FAKE_LOG"
opened=$(YARD_DRY=1 YARD_HYPRCTL="$work/hyprctl" YARD_SHELL="$work/shell" "$yard" window)
printf '%s' "$opened" | jq -e '.ok == true and .focused == false' >/dev/null
grep -qx "summon $work/shell" "$YARD_FAKE_LOG"
[[ "$(cat "$YARD_FAKE_LOG")" != *"0x1"* ]]

: > "$YARD_FAKE_LOG"
synced=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" front sync)
printf '%s' "$synced" | jq -e '.ok == true and .step == "sync"' >/dev/null
sites_conf="$YARD_STATE/nginx/sites.conf"
dns_conf="$YARD_STATE/dnsmasq.conf"
grep -F 'listen 127.0.0.1:80 default_server;' "$sites_conf" >/dev/null
grep -F 'return 404;' "$sites_conf" >/dev/null
grep -F 'server_name demo.test;' "$sites_conf" >/dev/null
grep -F 'server_name plain.test;' "$sites_conf" >/dev/null
grep -F 'server_name bare.test;' "$sites_conf" && exit 1
grep -E 'proxy_pass http://127\.0\.0\.1:81[0-9][0-9];' "$sites_conf" >/dev/null
grep -F 'auth_request /_yard/ensure;' "$sites_conf" >/dev/null
grep -F 'proxy_pass http://127.0.0.1:8099/ensure;' "$sites_conf" >/dev/null
grep -E '0\.0\.0\.0|listen 80;|listen \[::\]' "$sites_conf" && exit 1
[[ "$(cat "$sites_conf")" != *"<"* ]]
grep -F 'listen-address=127.0.0.1' "$dns_conf" >/dev/null
grep -F 'address=/test/127.0.0.1' "$dns_conf" >/dev/null
grep -F 'local=/test/' "$dns_conf" >/dev/null
grep -F 'no-resolv' "$dns_conf" >/dev/null
grep -E '^server=' "$dns_conf" && exit 1
[[ "$(cat "$dns_conf")" != *"<"* ]]

: > "$YARD_FAKE_LOG"
installed=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" front install)
printf '%s' "$installed" | jq -e '.ok == true and .dry == true' >/dev/null
grep -qx 'pkg nginx dnsmasq' "$YARD_FAKE_LOG"
grep -qx 'link yard0 ~test' "$YARD_FAKE_LOG"
unit="$XDG_CONFIG_HOME/systemd/user/yard-ensure.service"
grep -F "ExecStart=/usr/bin/python3 $root/bin/yard-ensure" "$unit" >/dev/null
grep -F "Environment=YARD_BIN=$root/bin/yard" "$unit" >/dev/null

: > "$YARD_FAKE_LOG"
YARD_DRY=1 "$yard" front down >/dev/null
grep -qx 'down yard0' "$YARD_FAKE_LOG"

php86="$work/root/mise/installs/php/8.6.0/bin/php"
php84="$work/root/mise/installs/php/8.4.28/bin/php"
mkdir -p "$(dirname "$php86")" "$(dirname "$php84")"
printf '%s\n' '#!/usr/bin/env bash' 'sleep 30' > "$php86"
cp "$php86" "$php84"
chmod +x "$php86" "$php84"
export YARD_TEST_PHP86="$php86"
export YARD_TEST_WHICH="$php86"
ln -s 8.6.0 "$work/root/mise/installs/php/latest"

cat > "$work/mise" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${YARD_FAKE_LOG:?}"
if [[ "$*" == *" which php" ]]; then
  printf '%s\n' "${YARD_TEST_WHICH:?}"
  exit 0
fi
path=""
pin=""
unuse=false
prev=""
for arg in "$@"; do
  if [[ "$prev" == "--path" ]]; then
    path="$arg"
  fi
  if [[ "$arg" == "unuse" ]]; then
    unuse=true
  fi
  if [[ "$arg" == php@* ]]; then
    pin=${arg#php@}
  fi
  prev="$arg"
done
if [[ "$unuse" == true && -n "$path" && -f "$path/mise.toml" ]]; then
  grep -vE '^php[[:space:]]*=' "$path/mise.toml" > "$path/mise.toml.tmp" || true
  mv "$path/mise.toml.tmp" "$path/mise.toml"
fi
if [[ -n "$pin" && -n "$path" && "$*" == *" use "* ]]; then
  printf 'php = "%s"\n' "$pin" > "$path/mise.toml"
fi
exit 0
EOF
chmod +x "$work/mise"

switch="$work/switch"
mkdir -p "$switch/solo/public" "$switch/back/public" "$switch/free/public" "$switch/held/public" "$switch/stranger/public" "$switch/miss/public" "$switch/same/public"
for site in solo back free held stranger miss same; do
  printf '%s\n' '<?php' > "$switch/$site/artisan"
  printf '%s\n' '<?php' > "$switch/$site/public/index.php"
  printf '%s\n' '{"require":{"php":"^8.2"}}' > "$switch/$site/composer.json"
done
printf '%s\n' 'php = "8.4.28"' > "$switch/solo/mise.toml"
printf '%s\n' 'php = "8.4.28"' > "$switch/back/mise.toml"
printf '%s\n' 'php = "8.4.28"' > "$switch/held/mise.toml"
printf '%s\n' 'php = "8.4.28"' > "$switch/miss/mise.toml"

start_sleeper() {
  local bin="$1" port="$2" name="$3" pid
  "$bin" -S "127.0.0.1:${port}" >/dev/null 2>&1 &
  pid=$!
  sleepers+=("$pid")
  mkdir -p "$YARD_STATE/serve"
  printf '%s\n' "$pid" > "$YARD_STATE/serve/${name}.pid"
  sleep 0.1
  kill -0 "$pid"
}

solo_port=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open solo browser | jq -r '.port')
[[ "$solo_port" =~ ^81[0-9][0-9]$ ]]
printf '%s\n' '8.6.0' > "$YARD_STATE/serve/solo.version"
start_sleeper "$php86" "$solo_port" solo
served=$(YARD_PARK_ROOT="$switch" "$yard" sites)
printf '%s' "$served" | jq -e --argjson port "$solo_port" '
  ([.sites[] | select(.name == "solo")][0]
    | .phpServing == "8.6.0" and .port == $port and .phpWants == "^8.2")
' >/dev/null
: > "$YARD_FAKE_LOG"
ensured=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" ensure solo)
printf '%s' "$ensured" | jq -e '.ok == true and .site == "solo"' >/dev/null
grep -F "php@8.4.28 -S 127.0.0.1:${solo_port}" "$YARD_FAKE_LOG" >/dev/null
kill -0 "$(cat "$YARD_STATE/serve/solo.pid")" 2>/dev/null && exit 1
before=$(grep -c 'php -S' "$YARD_FAKE_LOG" || true)
YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" ensure solo >/dev/null
after=$(grep -c 'php -S' "$YARD_FAKE_LOG" || true)
[[ "$before" == "$after" ]]

back_port=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open back browser | jq -r '.port')
printf '%s\n' '8.4.28' > "$YARD_STATE/serve/back.version"
start_sleeper "$php84" "$back_port" back
back_pid=$(cat "$YARD_STATE/serve/back.pid")
: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" unisolate back php >/dev/null
grep -F -- "--no-prune php" "$YARD_FAKE_LOG" >/dev/null
grep -F "exec -- php -S 127.0.0.1:${back_port}" "$YARD_FAKE_LOG" >/dev/null
grep -F "php@8.4" "$YARD_FAKE_LOG" && exit 1
kill -0 "$back_pid" 2>/dev/null && exit 1
[[ ! -s "$switch/back/mise.toml" ]]

free_port=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open free browser | jq -r '.port')
held_port=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open held browser | jq -r '.port')
start_sleeper "$php86" "$free_port" free
start_sleeper "$php84" "$held_port" held
free_pid=$(cat "$YARD_STATE/serve/free.pid")
held_pid=$(cat "$YARD_STATE/serve/held.pid")
: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" use php 8.5.0 >/dev/null
grep -qx -- '--yes --quiet use --global --pin php@8.5.0' "$YARD_FAKE_LOG"
grep -F "exec -- php -S 127.0.0.1:${free_port}" "$YARD_FAKE_LOG" >/dev/null
grep -F "127.0.0.1:${held_port}" "$YARD_FAKE_LOG" && exit 1
kill -0 "$free_pid" 2>/dev/null && exit 1
kill -0 "$held_pid"

iso_port=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open solo browser | jq -r '.port')
printf '%s\n' '8.6.0' > "$YARD_STATE/serve/solo.version"
start_sleeper "$php86" "$iso_port" solo
: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" isolate solo php 8.4.28 >/dev/null
grep -F -- "php@8.4.28" "$YARD_FAKE_LOG" >/dev/null
grep -F "php@8.4.28 -S 127.0.0.1:${iso_port}" "$YARD_FAKE_LOG" >/dev/null
grep -F -- "--global" "$YARD_FAKE_LOG" && exit 1
grep -qx 'php = "8.4.28"' "$switch/solo/mise.toml"

stranger_port=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open stranger browser | jq -r '.port')
sleep 30 &
stranger_pid=$!
sleepers+=("$stranger_pid")
printf '%s\n' "$stranger_pid" > "$YARD_STATE/serve/stranger.pid"
rm -f "$YARD_STATE/serve/stranger.version"
: > "$YARD_FAKE_LOG"
YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" ensure stranger >/dev/null
kill -0 "$stranger_pid"

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_PARK_ROOT="$switch" "$yard" ensure miss)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and (.error | test("PHP 8.4.28 is not installed"))' >/dev/null
grep -F "php -S" "$YARD_FAKE_LOG" && exit 1
[[ "$bad" != *"<"* ]]

same_port=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open same browser | jq -r '.port')
start_sleeper "$php86" "$same_port" same
same_pid=$(cat "$YARD_STATE/serve/same.pid")
: > "$YARD_FAKE_LOG"
kept=$(YARD_TEST_WHICH="$work/root/mise/installs/php/latest/bin/php" YARD_PARK_ROOT="$switch" "$yard" ensure same)
printf '%s' "$kept" | jq -e '.ok == true and .site == "same"' >/dev/null
grep -F "php -S" "$YARD_FAKE_LOG" && exit 1
kill -0 "$same_pid"

: > "$YARD_FAKE_LOG"
installed_ver=$(YARD_PARK_ROOT="$switch" "$yard" install php 8.4)
printf '%s' "$installed_ver" | jq -e '.ok == true and .action == "install" and .id == "php" and .version == "8.4"' >/dev/null
grep -F 'install php@8.4' "$YARD_FAKE_LOG" >/dev/null
grep -F -- '--global' "$YARD_FAKE_LOG" && exit 1
grep -F -- '--pin' "$YARD_FAKE_LOG" && exit 1

: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_PARK_ROOT="$switch" "$yard" remove php 8.4.28)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and (.error | test("is using php 8.4.28"))' >/dev/null
grep -F 'uninstall' "$YARD_FAKE_LOG" && exit 1

: > "$YARD_FAKE_LOG"
removed=$(YARD_PARK_ROOT="$switch" "$yard" remove node 1.2.3)
printf '%s' "$removed" | jq -e '.ok == true and .action == "remove" and .id == "node" and .version == "1.2.3"' >/dev/null
grep -F 'uninstall --yes --quiet node@1.2.3' "$YARD_FAKE_LOG" >/dev/null
[[ "$(grep -c 'uninstall' "$YARD_FAKE_LOG")" -eq 1 ]]

: > "$YARD_FAKE_LOG"
updated=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" update php 8.4.28)
printf '%s' "$updated" | jq -e '.ok == true and .action == "update" and .version == "8.4"' >/dev/null
grep -F 'install php@8.4' "$YARD_FAKE_LOG" >/dev/null

: > "$YARD_FAKE_LOG"
saved=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" phpini save 8.4.28 512M 32M)
ini_file="$YARD_STATE/php/8.4.28/99-yard.ini"
printf '%s' "$saved" | jq -e --arg ini "$ini_file" '.ok == true and .step == "save" and .version == "8.4.28" and .ini == $ini' >/dev/null
[[ "$ini_file" == "$YARD_STATE/"* ]]
grep -qx 'memory_limit=512M' "$ini_file"
[[ "$(grep -c '^memory_limit=' "$ini_file")" -eq 1 ]]
grep -qx 'upload_max_filesize=32M' "$ini_file"
grep -qx 'post_max_size=32M' "$ini_file"

saved=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" phpini save 8.4.28 512M 8M)
printf '%s' "$saved" | jq -e '.ok == true' >/dev/null
grep -qx 'upload_max_filesize=8M' "$ini_file"
grep -qx 'post_max_size=32M' "$ini_file"

mkdir -p "$switch/fresh/public"
printf '%s\n' '<?php' > "$switch/fresh/artisan"
printf '%s\n' '<?php' > "$switch/fresh/public/index.php"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$switch/fresh/composer.json"
printf '%s\n' 'php = "8.4.28"' > "$switch/fresh/mise.toml"
: > "$YARD_FAKE_LOG"
fresh=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" open fresh browser)
printf '%s' "$fresh" | jq -e '.ok == true and .site == "fresh"' >/dev/null
grep -F "PHP_INI_SCAN_DIR=:$YARD_STATE/php/8.4.28" "$YARD_FAKE_LOG" >/dev/null

set +e
bad=$(YARD_DRY=1 YARD_PARK_ROOT="$switch" "$yard" phpini save 8.4.28 '<x>' 2M)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
[[ "$bad" != *"<"* ]]
[[ "$(cat "$ini_file")" != *"<"* ]]
grep -qx 'memory_limit=512M' "$ini_file"

set +e
bad=$(YARD_DRY=1 YARD_STATE="$work/../outside" YARD_PARK_ROOT="$switch" "$yard" phpini save 8.4.28 256M 2M)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
grep -qx 'memory_limit=512M' "$ini_file"

linkdir="$work/linked/docs-site"
mkdir -p "$linkdir/public"
printf '%s\n' '<?php' > "$linkdir/public/index.php"
[[ "$linkdir" != *..* && "$linkdir" != *'<'* ]]

set +e
bad=$(YARD_PARK_ROOT="$switch" "$yard" link docs "$work/linked/../linked/docs-site")
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and .error == "invalid path"' >/dev/null
[[ "$bad" != *'<'* ]]

set +e
bad=$(YARD_PARK_ROOT="$switch" "$yard" link '<docs>' "$linkdir")
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and .error == "invalid name"' >/dev/null
[[ "$bad" != *'<'* ]]

set +e
bad=$(YARD_PARK_ROOT="$switch" "$yard" link docs "$linkdir/<x>")
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and .error == "invalid path"' >/dev/null
[[ "$bad" != *'<'* ]]
[[ ! -e "$YARD_STATE/links" ]]
[[ "$(cat "$YARD_STATE/nginx/sites.conf")" != *'<'* ]]

set +e
bad=$(YARD_PARK_ROOT="$switch" "$yard" link solo "$linkdir")
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and .error == "that name is already in use."' >/dev/null
[[ ! -e "$YARD_STATE/links" ]]

linked=$(YARD_PARK_ROOT="$switch" "$yard" link docs "$linkdir")
printf '%s' "$linked" | jq -e '.ok == true and .action == "link" and .site == "docs" and .linked == true' >/dev/null
[[ -d "$linkdir" && -f "$linkdir/public/index.php" ]]
grep -F $'docs\t'"$linkdir" "$YARD_STATE/links" >/dev/null
[[ "$(cat "$YARD_STATE/links")" != *'<'* ]]
listed=$(YARD_PARK_ROOT="$switch" "$yard" sites)
printf '%s' "$listed" | jq -e --arg path "$linkdir" '
  ([.sites[] | select(.name == "docs")][0]
    | .linked == true and .hidden == false and .missing == false and .hasFront == true and .path == $path and .park == "")
' >/dev/null
grep -F 'server_name docs.test;' "$YARD_STATE/nginx/sites.conf" >/dev/null
[[ "$(cat "$YARD_STATE/nginx/sites.conf")" != *'<'* ]]
[[ -d "$linkdir" ]]

grep -F 'server_name back.test;' "$YARD_STATE/nginx/sites.conf" >/dev/null
hidden_back=$(YARD_PARK_ROOT="$switch" "$yard" hide back)
printf '%s' "$hidden_back" | jq -e '.ok == true and .action == "hide" and .site == "back"' >/dev/null
grep -qx 'back' "$YARD_STATE/hidden"
grep -F 'server_name back.test;' "$YARD_STATE/nginx/sites.conf" && exit 1
[[ -d "$switch/back" ]]
: > "$YARD_FAKE_LOG"
set +e
bad=$(YARD_PARK_ROOT="$switch" "$yard" ensure back)
bad_status=$?
set -e
[[ $bad_status -ne 0 ]]
printf '%s' "$bad" | jq -e '.ok == false and .error == "that application is hidden."' >/dev/null
grep -F 'php -S' "$YARD_FAKE_LOG" && exit 1
shown_back=$(YARD_PARK_ROOT="$switch" "$yard" show back)
printf '%s' "$shown_back" | jq -e '.ok == true and .action == "show" and .site == "back"' >/dev/null
grep -F 'server_name back.test;' "$YARD_STATE/nginx/sites.conf" >/dev/null
grep -qx 'back' "$YARD_STATE/hidden" && exit 1

if ! kill -0 "$same_pid" 2>/dev/null; then
  start_sleeper "$php86" "$same_port" same
  same_pid=$(cat "$YARD_STATE/serve/same.pid")
fi
start_sleeper "$php86" "$free_port" free
free_hide_pid=$(cat "$YARD_STATE/serve/free.pid")
kill -0 "$free_hide_pid"
kill -0 "$same_pid"
hidden_free=$(YARD_PARK_ROOT="$switch" "$yard" hide free)
printf '%s' "$hidden_free" | jq -e '.ok == true and .action == "hide" and .site == "free"' >/dev/null
kill -0 "$free_hide_pid" 2>/dev/null && exit 1
kill -0 "$same_pid"
grep -F 'server_name free.test;' "$YARD_STATE/nginx/sites.conf" && exit 1
grep -F 'server_name same.test;' "$YARD_STATE/nginx/sites.conf" >/dev/null
[[ -d "$switch/free" && -d "$switch/same" ]]

unlinked=$(YARD_PARK_ROOT="$switch" "$yard" unlink docs)
printf '%s' "$unlinked" | jq -e '.ok == true and .action == "unlink" and .site == "docs"' >/dev/null
[[ -d "$linkdir" && -f "$linkdir/public/index.php" ]]
grep -F "$linkdir" "$YARD_STATE/links" && exit 1
grep -F 'server_name docs.test;' "$YARD_STATE/nginx/sites.conf" && exit 1

col="$work/colpark"
colstate="$work/colstate"
mkdir -p "$col/fryksdalsdansen/public" "$col/statamic-skeleton/public" "$colstate"
printf '%s\n' '<?php' > "$col/fryksdalsdansen/artisan"
printf '%s\n' '<?php' > "$col/fryksdalsdansen/public/index.php"
printf '%s\n' '<?php' > "$col/statamic-skeleton/artisan"
printf '%s\n' '<?php' > "$col/statamic-skeleton/public/index.php"
YARD_PARK_ROOT="$col" YARD_STATE="$colstate" "$yard" sites >/dev/null
colconf="$colstate/nginx/sites.conf"
grep -F 'server_name fryksdalsdansen.test;' "$colconf" >/dev/null
grep -F 'server_name statamic-skeleton.test;' "$colconf" >/dev/null
grep -F 'proxy_pass http://127.0.0.1:8188;' "$colconf" >/dev/null
grep -F 'proxy_pass http://127.0.0.1:8189;' "$colconf" >/dev/null
grep -E 'server_name [a-z.-]+\.test:[0-9]' "$colconf" && exit 1
[[ "$(grep -c 'proxy_pass http://127.0.0.1:81' "$colconf")" -eq 2 ]]
grep -F $'fryksdalsdansen\t8188' "$colstate/ports" >/dev/null
grep -F $'statamic-skeleton\t8189' "$colstate/ports" >/dev/null
[[ "$(cat "$colconf" "$colstate/ports")" != *"<"* ]]
YARD_PARK_ROOT="$col" YARD_STATE="$colstate" "$yard" sites >/dev/null
grep -F $'fryksdalsdansen\t8188' "$colstate/ports" >/dev/null
grep -F $'statamic-skeleton\t8189' "$colstate/ports" >/dev/null
printf '%s\n' $'statamic-skeleton\t8105' > "$colstate/ports"
YARD_PARK_ROOT="$col" YARD_STATE="$colstate" "$yard" sites >/dev/null
grep -F $'statamic-skeleton\t8105' "$colstate/ports" >/dev/null
grep -F $'fryksdalsdansen\t8188' "$colstate/ports" >/dev/null
grep -F 'proxy_pass http://127.0.0.1:8105;' "$colconf" >/dev/null

echo "yard tests passed"
