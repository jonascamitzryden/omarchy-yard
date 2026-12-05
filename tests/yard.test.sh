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
sites=$(YARD_PARK_ROOT="$park" "$yard" sites)
[[ "$sites" != *"<"* ]]
[[ "$sites" != *"example.invalid"* ]]
printf '%s' "$sites" | jq -e '
  .ok == true
  and ([.sites[].name] | index("demo"))
  and ([.sites[].name] | index("linked") | not)
  and ([.sites[].name] | index("bad name") | not)
  and (([.sites[] | select(.name == "demo")][0].phpWants) == "^8.4")
  and (([.sites[] | select(.name == "demo")][0].nvmrc) == "22")
  and (([.sites[] | select(.name == "demo")][0].tools[] | select(.id == "php") | .from) == "project")
  and (([.sites[] | select(.name == "demo")][0].tools[] | select(.id == "php") | .version) == "8.4.28")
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

echo "yard tests passed"
