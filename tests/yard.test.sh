#!/usr/bin/env bash
# Regression checks for the Yard helper. Version text that looks like markup
# must never reach mise, and it must not survive into JSON the panel displays.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
yard="$root/bin/yard"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cat > "$work/mise" <<'EOF'
#!/usr/bin/env bash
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
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/demo/composer.json"
printf '%s\n' 'php = "8.4.28"' > "$park/demo/mise.toml"
printf '%s\n' '22' > "$park/demo/.nvmrc"
printf '%s\n' '{"require":{"php":"<img src=\"https://example.invalid/tracker\">"}}' > "$park/evil-target/composer.json"
ln -s "$park/evil-target" "$park/linked"
mkdir -p "$park/bad name"

: > "$YARD_FAKE_LOG"
sites=$(YARD_PARK_ROOT="$park" YARD_STATE="$work/state" "$yard" sites)
[[ "$sites" != *"<"* ]]
[[ "$sites" != *"example.invalid"* ]]
printf '%s' "$sites" | jq -e --arg park "$(basename "$park")" '
  .ok == true
  and ([.sites[].name] | index("demo"))
  and ([.sites[].name] | index("linked") | not)
  and ([.sites[].name] | index("bad name") | not)
  and (([.sites[] | select(.name == "demo")][0].phpWants) == "^8.4")
  and (([.sites[] | select(.name == "demo")][0].nvmrc) == "22")
  and (([.sites[] | select(.name == "demo")][0].tools[] | select(.id == "php") | .from) == "project")
  and (([.sites[] | select(.name == "demo")][0].tools[] | select(.id == "php") | .version) == "8.4.28")
  and (([.sites[] | select(.name == "demo")][0].favorite) == false)
  and (([.sites[] | select(.name == "demo")][0].hasArtisan) == true)
  and (([.sites[] | select(.name == "demo")][0].port) == 0)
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

: > "$YARD_FAKE_LOG"
YARD_PARK_ROOT="$park" "$yard" unisolate demo php >/dev/null
grep -F -- "--no-prune php" "$YARD_FAKE_LOG" >/dev/null
grep -F -- "--global" "$YARD_FAKE_LOG" && exit 1

mkdir -p "$park/plain"
printf '%s\n' '<?php' > "$park/plain/artisan"
printf '%s\n' '{"require":{"php":"^8.4"}}' > "$park/plain/composer.json"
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
grep -F "serve $YARD_MISE --cd $demo exec -- php artisan serve --host=127.0.0.1 --port=$port" "$YARD_FAKE_LOG" >/dev/null
grep -F "open $YARD_OPENER http://127.0.0.1:$port" "$YARD_FAKE_LOG" >/dev/null
[[ "$(grep -c RAN "$YARD_FAKE_LOG" || true)" -eq 0 ]]
again=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open demo browser)
[[ "$(printf '%s' "$again" | jq -r '.port')" == "$port" ]]

plain=$(realpath "$park/plain")
: > "$YARD_FAKE_LOG"
opened=$(YARD_DRY=1 YARD_PARK_ROOT="$park" "$yard" open plain browser)
port=$(printf '%s' "$opened" | jq -r '.port')
grep -F "serve $work/bin/php $plain artisan serve --host=127.0.0.1 --port=$port" "$YARD_FAKE_LOG" >/dev/null
[[ "$(grep -c RAN "$YARD_FAKE_LOG" || true)" -eq 0 ]]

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

echo "yard tests passed"
