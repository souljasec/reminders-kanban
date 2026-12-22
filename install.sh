#!/bin/bash
# Reminders Kanban — installer / updater / uninstaller
#
#   curl -fsSL https://raw.githubusercontent.com/souljasec/reminders-kanban/main/install.sh | bash
#   ./install.sh [options]
#
# Options (all optional; without a terminal, e.g. when an AI runs this, safe defaults are used):
#   -y, --yes                 accept all defaults without asking
#   --claude-desktop / --no-claude-desktop   connect Claude Desktop (default: yes if installed)
#   --claude-code    / --no-claude-code      connect Claude Code, in the terminal or the Claude app (default: yes if used)
#   --codex          / --no-codex            connect Codex / ChatGPT desktop (default: yes if installed)
#   --login-item     / --no-login-item       start Übersicht at login (default: yes)
#   --uninstall               remove the widget, helper and AI connections (keeps your tasks; add --purge to
#                             also delete projects/order data)
set -euo pipefail

REPO="https://github.com/souljasec/reminders-kanban"
APPDIR="$HOME/Library/Application Support/Reminders Kanban"
BIN="$APPDIR/reminders-kanban"
WIDGET="$HOME/Library/Application Support/Übersicht/widgets/kanban.widget"
CODE_CFG="$HOME/.claude.json"
CODEX_CFG="$HOME/.codex/config.toml"
CLAUDE_CFG="$HOME/Library/Application Support/Claude/claude_desktop_config.json"

# Apps such as Claude Desktop run this with a minimal PATH, so also look where these tools are usually installed
for d in "$HOME/.local/bin" "$HOME/.claude/local" /opt/homebrew/bin /usr/local/bin "$HOME/.npm-global/bin" \
         "$HOME/.volta/bin" "$HOME/.bun/bin" "$HOME"/.nvm/versions/node/*/bin; do
  if [[ -d "$d" ]]; then PATH="$PATH:$d"; fi
done
export PATH

say()  { printf '\033[1;34m==>\033[0m %s\n' "$1"; }
ok()   { printf '\033[1;32m ✓\033[0m %s\n' "$1"; }
warn() { printf '\033[1;33m !\033[0m %s\n' "$1"; }
die()  { printf '\033[1;31mError:\033[0m %s\n' "$1" >&2; exit 1; }

YES=0; UNINSTALL=0; PURGE=0
CD=""; CC=""; CX=""; LOGIN=""
for a in "$@"; do
  case "$a" in
    -y|--yes) YES=1 ;;
    --claude-desktop) CD=1 ;;  --no-claude-desktop) CD=0 ;;
    --claude-code) CC=1 ;;     --no-claude-code) CC=0 ;;
    --codex) CX=1 ;;           --no-codex) CX=0 ;;
    --login-item) LOGIN=1 ;;   --no-login-item) LOGIN=0 ;;
    --uninstall) UNINSTALL=1 ;; --purge) PURGE=1 ;;
    -h|--help) sed -n '2,16p' "$0" 2>/dev/null || true; exit 0 ;;
    *) die "Unknown option: $a (see --help)" ;;
  esac
done

INTERACTIVE=0
if [[ $YES -eq 0 ]] && { : </dev/tty; } 2>/dev/null; then INTERACTIVE=1; fi

# ask "question" default(1/0) → returns 0 for yes
ask() {
  local q="$1" def="$2" ans
  if [[ $INTERACTIVE -eq 0 ]]; then [[ $def -eq 1 ]]; return; fi
  local hint="[Y/n]"; [[ $def -eq 0 ]] && hint="[y/N]"
  read -r -p "    $q $hint " ans </dev/tty || ans=""
  ans=$(echo "$ans" | tr '[:upper:]' '[:lower:]')
  if [[ -z "$ans" ]]; then [[ $def -eq 1 ]]; else [[ "$ans" == y* ]]; fi
}
decide() { # decide <flag-value> "question" default → 0 for yes
  local flag="$1" q="$2" def="$3"
  if [[ "$flag" == "1" ]]; then return 0; elif [[ "$flag" == "0" ]]; then return 1; fi
  ask "$q" "$def"
}

have_claude_desktop() { [[ -d "/Applications/Claude.app" || -d "$(dirname "$CLAUDE_CFG")" ]]; }
have_claude_code()    { [[ -n "$(claude_cli)" || -f "$CODE_CFG" || -d "$HOME/Library/Application Support/Claude/claude-code" ]]; }
have_codex()          { [[ -n "$(codex_cli)" || -d "$HOME/.codex" ]]; }
claude_cli() { command -v claude 2>/dev/null || true; }
codex_cli()  { # the ChatGPT app ships its own copy
  local c
  c=$(command -v codex 2>/dev/null || true)
  if [[ -z "$c" ]]; then
    for c in "/Applications/ChatGPT.app/Contents/Resources/codex" "$HOME/Applications/ChatGPT.app/Contents/Resources/codex" ""; do
      if [[ -x "$c" ]]; then break; fi
    done
  fi
  echo "$c"
}

# Add or remove our server in an app's own settings file, so no command-line tool is needed.
# Other settings are kept, the old file is backed up next to it, and an unreadable file is left alone.
edit_config() { # json|toml add|remove <file>
  /usr/bin/python3 -I - "$1" "$2" "$3" "$BIN" <<'PY'
import json, os, re, shutil, sys, tempfile
kind, mode, path, binary = sys.argv[1:5]
path = os.path.realpath(path)
old = ""
if os.path.exists(path):
    with open(path, encoding="utf-8") as f:
        old = f.read()
if kind == "json":
    try:
        cfg = json.loads(old) if old.strip() else {}
        servers = cfg.get("mcpServers") or {}
        if not isinstance(servers, dict):
            raise ValueError("mcpServers is not an object")
    except (ValueError, AttributeError) as e:
        sys.exit(f"    {path} couldn't be read ({e}); it was not changed.")
    before = json.dumps(cfg)
    if mode == "add":
        servers["reminders-kanban"] = {"command": binary, "args": ["mcp"]}
        cfg["mcpServers"] = servers
    elif servers.pop("reminders-kanban", None) is not None:
        cfg["mcpServers"] = servers
    new = old if json.dumps(cfg) == before else json.dumps(cfg, indent=2, ensure_ascii=False) + "\n"
else:
    out, skip = [], False
    for line in old.splitlines(keepends=True):
        if re.match(r"\s*\[", line):
            skip = bool(re.match(r'\s*\[\s*mcp_servers\s*\.\s*"?reminders-kanban"?\s*[.\]]', line))
        if not skip:
            out.append(line)
    new = "".join(out)
    if mode == "add":
        new = (new.rstrip() + "\n\n" if new.strip() else "") + \
            f'[mcp_servers.reminders-kanban]\ncommand = {json.dumps(binary, ensure_ascii=False)}\nargs = ["mcp"]\n'
if new == old:
    sys.exit(0)
os.makedirs(os.path.dirname(path), exist_ok=True)
fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path))      # created private (0600)
with os.fdopen(fd, "w", encoding="utf-8") as f:
    f.write(new)
if os.path.exists(path):
    shutil.copy2(path, path + ".bak-reminders-kanban")
    shutil.copymode(path, tmp)
os.replace(tmp, path)
PY
}

connect_claude_code() {
  local c; c=$(claude_cli)
  if [[ -n "$c" ]]; then
    "$c" mcp remove -s user reminders-kanban >/dev/null 2>&1 </dev/null || true
    if "$c" mcp add -s user reminders-kanban -- "$BIN" mcp >/dev/null 2>&1 </dev/null; then return 0; fi
  fi
  edit_config json add "$CODE_CFG"
}
connect_codex() {
  local c; c=$(codex_cli)
  if [[ -n "$c" ]]; then
    "$c" mcp remove reminders-kanban >/dev/null 2>&1 </dev/null || true
    if "$c" mcp add reminders-kanban -- "$BIN" mcp >/dev/null 2>&1 </dev/null; then return 0; fi
  fi
  edit_config toml add "$CODEX_CFG"
}

# ───────────────────────── uninstall ─────────────────────────
if [[ $UNINSTALL -eq 1 ]]; then
  say "Uninstalling Reminders Kanban (your tasks stay in Apple Reminders)"
  rm -rf "$WIDGET" && ok "Widget removed"
  rm -f "$BIN" && ok "Helper removed"
  if [[ -f "$CLAUDE_CFG" ]] && grep -q reminders-kanban "$CLAUDE_CFG"; then edit_config json remove "$CLAUDE_CFG" && ok "Disconnected Claude Desktop"; fi
  if [[ -f "$CODE_CFG" ]] && grep -q reminders-kanban "$CODE_CFG"; then edit_config json remove "$CODE_CFG" && ok "Disconnected Claude Code"; fi
  if [[ -f "$CODEX_CFG" ]] && grep -q reminders-kanban "$CODEX_CFG"; then edit_config toml remove "$CODEX_CFG" && ok "Disconnected Codex"; fi
  if [[ $PURGE -eq 1 ]]; then rm -rf "$APPDIR" && ok "Projects and order data deleted"; fi
  echo "Done. Übersicht itself is still installed (drag it to the Trash to remove it)."
  exit 0
fi

# ───────────────────────── checks ─────────────────────────
[[ "$(uname)" == "Darwin" ]] || die "macOS only (Apple Reminders isn't available on other systems)."
major=$(sw_vers -productVersion | cut -d. -f1)
(( major >= 14 )) || die "macOS 14 Sonoma or newer is required."

UPDATING=0; [[ -f "$WIDGET/index.jsx" ]] && UPDATING=1
OLD_VERSION=""; [[ -x "$BIN" ]] && OLD_VERSION=$("$BIN" version 2>/dev/null || true)
say "$([[ $UPDATING -eq 1 ]] && echo Updating || echo Installing) Reminders Kanban"

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

# 1. Übersicht
UB_VERSION="1.6.82"
UB_SHA="39db5e0abf03f6390992511c946c19b97a89f84ebe2ac87219ebf921fffb972b"
UB_TEAM="S3P44NRLCW"   # its developer's Apple signing id
find_ubersicht() { local d; for d in "/Applications/Übersicht.app" "$HOME/Applications/Übersicht.app"; do if [[ -d "$d" ]]; then echo "$d"; return; fi; done; }
install_ubersicht() { # straight from its website; checksum and developer signature are verified
  local zip="$TMP/ubersicht.zip" app dest="/Applications"
  curl -fsSL "https://tracesof.net/uebersicht/releases/Uebersicht-$UB_VERSION.app.zip" -o "$zip" || return 1
  [[ "$(shasum -a 256 "$zip" | cut -d' ' -f1)" == "$UB_SHA" ]] || { warn "The Übersicht download didn't match its checksum."; return 1; }
  mkdir -p "$TMP/ub" && ditto -xk "$zip" "$TMP/ub" || return 1
  app=$(find "$TMP/ub" -maxdepth 2 -name '*.app' | head -1)
  codesign --verify --deep --strict -R="anchor apple generic and certificate leaf[subject.OU] = \"$UB_TEAM\"" "$app" 2>/dev/null \
    || { warn "Übersicht's signature couldn't be verified."; return 1; }
  if [[ ! -w "$dest" ]]; then dest="$HOME/Applications"; mkdir -p "$dest"; fi
  ditto "$app" "$dest/Übersicht.app"
}
UB=$(find_ubersicht)
if [[ -z "$UB" ]]; then
  say "Installing Übersicht (the free app that shows desktop widgets)…"
  if command -v brew >/dev/null; then brew install --cask ubersicht </dev/null || true; fi
  UB=$(find_ubersicht)
  if [[ -z "$UB" ]]; then install_ubersicht || true; UB=$(find_ubersicht); fi
  [[ -n "$UB" ]] || die "Couldn't install Übersicht. Get it from https://tracesof.net/uebersicht/ and run this again."
fi
ok "Übersicht"

# 2. Source: this folder if run from a clone, otherwise download the latest release
SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)/kanban.widget"
FROM_RELEASE=0
if [[ ! -f "$SRC/src/bridge.swift" ]]; then
  # github.com/<repo>/releases/latest redirects to …/releases/tag/<tag> (no API rate limit)
  TAG=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$REPO/releases/latest" 2>/dev/null | sed -n 's#.*/releases/tag/##p')
  [[ -n "$TAG" ]] || die "Couldn't find the latest release at $REPO/releases. Check your internet connection and try again."
  [[ -n "$OLD_VERSION" && "v$OLD_VERSION" == "$TAG" ]] && ok "Already on the latest version ($TAG), reinstalling it"
  mkdir -p "$TMP/src"
  curl -fsSL "$REPO/archive/refs/tags/$TAG.tar.gz" | tar -xz -C "$TMP/src" --strip-components=1
  SRC="$TMP/src/kanban.widget"; FROM_RELEASE=1
fi

# 3. Helper (Reminders access + AI connection): prebuilt from the release, or built here if you run a clone
SRC_VERSION=$(sed -n 's/^let VERSION = "\(.*\)"/\1/p' "$SRC/src/bridge.swift")
mkdir -p "$APPDIR"
can_build() { xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1; }
build_helper() {
  xcrun swiftc -O "$SRC/src/bridge.swift" -o "$BIN.new" \
    -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker "$SRC/src/Info.plist" 2>&1 | grep -v "warning:" || true
  [[ -x "$BIN.new" ]]
}
download_helper() {
  local url="$REPO/releases/download/v$SRC_VERSION/reminders-kanban-helper"
  curl -fsSL "$url" -o "$TMP/reminders-kanban-helper" 2>/dev/null && curl -fsSL "$url.sha256" -o "$TMP/helper.sha256" 2>/dev/null || return 1
  (cd "$TMP" && shasum -a 256 -c helper.sha256 >/dev/null 2>&1) || { warn "The helper download didn't match its checksum."; return 1; }
  chmod +x "$TMP/reminders-kanban-helper"
  [[ "$("$TMP/reminders-kanban-helper" version 2>/dev/null)" == "$SRC_VERSION" ]] || return 1
  mv -f "$TMP/reminders-kanban-helper" "$BIN.new"
}
rm -f "$BIN.new"
if [[ $FROM_RELEASE -eq 1 ]] && download_helper; then :
elif can_build && build_helper; then :
elif [[ $FROM_RELEASE -eq 0 ]] && download_helper; then :
elif can_build; then die "Building the helper failed."
else
  xcode-select --install >/dev/null 2>&1 || true
  die "The ready-made helper couldn't be downloaded, so it has to be built with Xcode Command Line Tools. A macOS window has opened to install them; run this installer again when it finishes."
fi
mv -f "$BIN.new" "$BIN"
NEW_VERSION=$("$BIN" version)
if [[ -n "$OLD_VERSION" && "$OLD_VERSION" != "$NEW_VERSION" ]]; then
  ok "Helper installed ($OLD_VERSION → $NEW_VERSION)"
else
  ok "Helper installed ($NEW_VERSION)"
fi

# 4. Widget files (your position, size, order and projects are kept)
mkdir -p "$WIDGET"
cp "$SRC/index.jsx" "$SRC/make-room.py" "$WIDGET/"
rm -rf "$WIDGET/bridge" "$WIDGET/src"            # files from version 1.0
ok "Widget installed"

# 5. Reminders access
say "Checking Reminders access (click Allow if macOS asks)…"
if "$BIN" list >/dev/null 2>&1; then ok "Reminders access"; else
  warn "No Reminders access yet. Allow it in System Settings → Privacy & Security → Reminders."
fi

# 6. AI assistants
say "Connecting AI assistants (they can add, update and delete tasks; deleted tasks can be restored)"
CONNECTED=()
if have_claude_desktop || [[ "$CD" == "1" ]]; then
  if decide "$CD" "Connect Claude Desktop?" 1; then
    edit_config json add "$CLAUDE_CFG" && ok "Claude Desktop (restart Claude to load it)" && CONNECTED+=("Claude Desktop")
  fi
fi
if have_claude_code || [[ "$CC" == "1" ]]; then
  if decide "$CC" "Connect Claude Code (terminal and Claude app)?" 1; then
    connect_claude_code && ok "Claude Code (available in new sessions)" && CONNECTED+=("Claude Code")
  fi
fi
if have_codex || [[ "$CX" == "1" ]]; then
  if decide "$CX" "Connect Codex / ChatGPT desktop?" 1; then
    connect_codex && ok "Codex / ChatGPT desktop" && CONNECTED+=("Codex")
  fi
fi
if [[ ${#CONNECTED[@]} -eq 0 ]]; then warn "No AI app connected. See README → \"Connect other AI apps\" for manual setup."; fi

# 7. Start at login
if decide "$LOGIN" "Start Übersicht automatically when you log in?" 1; then
  if osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null | grep -q "Übersicht"; then
    ok "Übersicht already starts at login"
  elif osascript -e 'tell application "System Events" to make login item at end with properties {path:"'"$UB"'", hidden:false}' >/dev/null 2>&1; then
    ok "Übersicht starts at login"
  else
    warn "Couldn't add the login item. Add Übersicht in System Settings → General → Login Items."
  fi
fi

# 8. Start / reload
if pgrep -x "Übersicht" >/dev/null; then osascript -e 'tell application id "tracesOf.Uebersicht" to refresh' >/dev/null 2>&1 || true
else open "$UB"; fi

echo
"$BIN" doctor || true
echo
say "Done! The widget is on your desktop. Drag its header to move it, or its bottom-right corner to resize it."
if [[ ${#CONNECTED[@]} -gt 0 ]]; then
  echo "    Try asking your AI: \"Add a task to my Kanban: call the dentist tomorrow at 10am\""
fi
