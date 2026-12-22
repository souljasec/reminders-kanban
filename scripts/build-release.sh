#!/bin/bash
# Builds the files attached to a GitHub release, into dist/:
#   reminders-kanban-helper          universal (Apple silicon + Intel) helper, so users don't need Xcode tools
#   reminders-kanban-helper.sha256   its checksum, verified by install.sh
#   reminders-kanban.mcpb            one-click extension for Claude Desktop (AI tools only, not the widget)
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=kanban.widget/src
VERSION=$(sed -n 's/^let VERSION = "\(.*\)"/\1/p' "$SRC/bridge.swift")
rm -rf dist && mkdir -p dist/tmp/server
for arch in arm64 x86_64; do
  xcrun swiftc -O -target "$arch-apple-macos14.0" "$SRC/bridge.swift" -o "dist/tmp/$arch" \
    -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker "$SRC/Info.plist"
done
lipo -create dist/tmp/arm64 dist/tmp/x86_64 -output dist/reminders-kanban-helper
codesign --force --sign - --identifier com.souljasec.reminders-kanban dist/reminders-kanban-helper
[[ "$(dist/reminders-kanban-helper version)" == "$VERSION" ]]
(cd dist && shasum -a 256 reminders-kanban-helper > reminders-kanban-helper.sha256)

cp dist/reminders-kanban-helper dist/tmp/server/reminders-kanban
/usr/bin/python3 -I - "$VERSION" > dist/tmp/manifest.json <<'PY'
import json, sys
tools = {"list_tasks": "List tasks", "add_task": "Add a task", "update_task": "Change a task",
         "move_task": "Move a task between columns", "complete_task": "Mark a task as done",
         "delete_task": "Delete a task (a copy is kept)", "restore_task": "Bring back a deleted task",
         "list_projects": "List projects and their colours", "edit_project": "Create, rename, recolour or remove a project"}
print(json.dumps({
    "manifest_version": "0.3", "name": "reminders-kanban", "display_name": "Reminders Kanban", "version": sys.argv[1],
    "description": "Lets Claude list, add, update, complete, delete and restore tasks in Apple Reminders.",
    "author": {"name": "souljasec", "url": "https://github.com/souljasec"},
    "repository": {"type": "git", "url": "https://github.com/souljasec/reminders-kanban"},
    "license": "MIT",
    "server": {"type": "binary", "entry_point": "server/reminders-kanban",
               "mcp_config": {"command": "${__dirname}/server/reminders-kanban", "args": ["mcp"], "env": {}}},
    "tools": [{"name": n, "description": d} for n, d in tools.items()],
    "compatibility": {"platforms": ["darwin"]}}, indent=2))
PY
(cd dist/tmp && zip -q -X -r ../reminders-kanban.mcpb manifest.json server)
rm -rf dist/tmp
ls -l dist
