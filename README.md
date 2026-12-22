# Reminders Kanban

A compact, Apple-style **Kanban board for Apple Reminders** that lives on your Mac desktop.
Just say it, and it's on your board.

> 🎙️ **“Hey Siri, remind me to call the dentist tomorrow at 10.”**
>
> ✨ **“Claude, add ‘renew passport’ for Monday 9am, with a checklist of what to bring.”**

Siri works from your iPhone, Apple Watch or Mac with nothing to set up, because everything is stored in Apple Reminders.

<p align="center">
  <img src="docs/demo.gif" width="440" alt="An AI adds a task, the detail view opens, a task is completed and another moves to Doing">
</p>

<table>
  <tr>
    <td align="center"><img src="docs/list.png" width="260" alt="Task list"><br><sub>Deadlines, projects, links and notes at a glance</sub></td>
    <td align="center"><img src="docs/detail.png" width="260" alt="Task detail view"><br><sub>Click a task for details</sub></td>
    <td align="center"><img src="docs/menu.png" width="260" alt="Right-click menu"><br><sub>Right-click to snooze, set a project and more</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/light.png" width="260" alt="Light mode"><br><sub>Follows light and dark mode</sub></td>
    <td align="center"><img src="docs/doing.png" width="260" alt="Doing column"><br><sub>To Do · Doing · Done</sub></td>
    <td align="center"><img src="docs/mini.png" width="260" alt="Mini mode"><br><sub>Mini mode: click the big number</sub></td>
  </tr>
</table>

## Install

**Easiest: ask your AI.** If you use an assistant that can run commands on your Mac (Claude Code, Claude Desktop,
Cursor, Codex…), paste this:

> Install the Reminders Kanban widget from https://github.com/souljasec/reminders-kanban (follow its AGENTS.md)
> and connect it to yourself so I can add tasks by talking to you.

**Or run one command in Terminal:**

```bash
curl -fsSL https://raw.githubusercontent.com/souljasec/reminders-kanban/main/install.sh | bash
```

The installer:
1. installs [Übersicht](https://tracesof.net/uebersicht/) (the free app that shows desktop widgets) if needed; Homebrew isn't required,
2. installs a small native helper, ready-made (no Xcode needed),
3. asks once for access to your Reminders (click **Allow**),
4. connects **Claude Desktop**, **Claude Code** and **Codex / ChatGPT desktop** if you have them. The `claude` and `codex`
   command-line tools aren't needed,
5. can start Übersicht at login, and finishes with a health check.

Run it again any time to update to the latest release (or ask your AI to "update Reminders Kanban").
Your tasks, projects, order, widget position and size are kept.

Requirements: macOS 14 Sonoma or newer.

## Features

- **To Do · Doing · Done** with a sliding tab switch. **Swipe left or right with two fingers** to switch columns
  (swipe right in a task's details to go back); drag a task onto a tab to move it
- **Drag to reorder** your tasks; new ones go to the end, like in Reminders
- **Click a task for details**: title, status, deadline, project, link and description (links are clickable)
- **Markdown descriptions**: headings, bold, lists, quotes, code, links and **checkboxes you can tick** (the task shows
  progress, like 2/5). Apple Reminders shows the same text unformatted. HTML and images are never loaded
- **Deadlines with real notifications** on your Mac and iPhone. Quick picks: *Today · Tomorrow · This weekend · Next week*
- **Smart add**: `Pay rent tomorrow 3pm` sets the deadline for you, and ending with `!` puts it in Doing
- **Overdue and today** at a glance: red “2d late”, orange “3 PM”, plus a summary in the header
- **Undo** after every change, including delete
- **Right-click** to snooze, set a deadline, open the link, set a project, open in Reminders or delete
- **Pick a project as you add**: the right one lights up while you type. Click another, or type `#work`
- **Projects in colour**: the bar on a task shows its project; click a dot at the top to see only that one
- **Resize** it from the bottom-right corner; double-click the corner for the default size
- **Mini mode**: click the big number to fold it into a small pill
- Drag it anywhere: it **snaps to a grid** and **moves desktop icons out of the way**
- Smooth animations, and it follows macOS **light and dark** mode
- **AI connection (MCP)**: your assistant can list, add, update, move, complete, delete and restore tasks

## Steps and notes

Open a task, click its description and type:

```markdown
## Pack for the trip
- [ ] Passport
- [ ] Charger
- [x] Book the **hotel**
```

Press **⌘↩** to save. The steps become checkboxes you can tick, and the task shows your progress: **1/3**.

| Type | To get |
| --- | --- |
| `- [ ] step` | a checkbox (**Enter** adds the next one) |
| `- item` or `1. item` | a list |
| `## Title` | a heading |
| `**bold**` or **⌘B**, `*italic*` or **⌘I** | **bold**, *italic* |
| `[name](https://…)` | a link |
| `> text` | a quote |
| `` `code` `` | code |

Or let your AI write it: “Add ‘plan the trip’ with a checklist of what to pack.”

## Talking to your AI

Once connected (restart Claude Desktop after installing), try:

- “Add a task: call the dentist tomorrow at 10am.”
- “Add ‘prepare pitch deck’ for Friday 5pm in Work, put it in Doing, link https://… and a note with the outline.”
- “What's overdue?” · “What am I working on?” · “Show my Work tasks this week.”
- “Move the pitch deck to Done.” · “Push the dentist to next Tuesday.”
- “Delete the dentist task.” · “Bring it back.”
- “Set up projects for University, Band and Gym, and make Gym green.”

The AI tools are `list_tasks`, `add_task`, `update_task`, `move_task`, `complete_task`,
`delete_task`, `restore_task`, `list_projects` and `edit_project`.

**Deleting is one task at a time**, and is refused if the name matches several tasks. The last 50 deleted tasks are kept in
`deleted.json` next to `data.json`, so “bring it back” works. Subtasks, tags, flags and attachments can't be restored,
because Apple doesn't let other apps read them.

### Claude Desktop without the installer

Download `reminders-kanban.mcpb` from the [latest release](https://github.com/souljasec/reminders-kanban/releases/latest)
and open it with Claude Desktop. This adds the AI tools only; the desktop widget needs the installer. If you used the
installer, Claude Desktop is already connected and you don't need this file.

### Connect other AI apps

Any app that supports MCP (Model Context Protocol) servers can use the helper. Point it at:

```json
{
  "mcpServers": {
    "reminders-kanban": {
      "command": "/Users/YOU/Library/Application Support/Reminders Kanban/reminders-kanban",
      "args": ["mcp"]
    }
  }
}
```

| App | How |
| --- | --- |
| Claude Desktop | automatic (`install.sh --claude-desktop`), then restart Claude |
| Claude Code (terminal or Claude app) | automatic (`install.sh --claude-code`), then start a new session |
| Codex CLI | automatic (`install.sh --codex`) |
| ChatGPT desktop | may work through the Codex connection, depending on your ChatGPT version. ChatGPT on the web can't reach apps on your Mac. |
| Cursor, Windsurf, others | add the JSON above in the app's MCP settings |
| Siri | nothing to connect: anything you add to Reminders shows on the widget |

Windows and Linux aren't supported, because Apple Reminders only exists on Apple devices.

## How it maps to Reminders

| Column | Stored in Reminders as |
| ------ | ---------------------- |
| To Do  | open reminder |
| Doing  | open reminder with **high priority** (`!!!`) |
| Done   | completed (the last 3 days are shown) |

Deadlines are Reminders due dates with an alert and descriptions are its notes, so they show up in the Reminders
app and on your iPhone too. **Links** are added as the last line of the notes (`🔗 https://…`), where they're
clickable everywhere. Apple's Reminders app doesn't show links saved by other apps in its own URL field, so this is
the reliable way. Delete that line in Reminders and the link is removed from the widget too.
Apple doesn't let other apps read the flag or the Reminders sort order, so **Doing** uses high priority and your
**manual order** and **projects** are kept by the widget (see below).

## Customise

- **Projects**: you start with Work, Personal, Home and Admin. Tell your AI what you'd like instead, or right-click a task to
  pick its project. Otherwise the title decides: a task that mentions the project's name or one of its words gets its colour.
  Everything, including your manual order, lives in
  `~/Library/Application Support/Reminders Kanban/data.json`. Edit the `projects` list, or just ask your AI to put a
  task in a new project and it's created automatically.
- **Size**: drag the bottom-right corner.
- **Defaults and behaviour**: `VISIBLE_ROWS`, `WIDTH`, `GRID` and `refreshFrequency` at the top of
  `~/Library/Application Support/Übersicht/widgets/kanban.widget/index.jsx`. Übersicht reloads it when you save.

## Troubleshooting

```bash
~/Library/Application\ Support/Reminders\ Kanban/reminders-kanban doctor
```

checks Reminders access, Übersicht, the widget and the AI connections, and tells you how to fix anything that's off.

- **“Can't reach Reminders”**: allow Übersicht (and your AI app) under System Settings → Privacy & Security → Reminders.
- **“data.json can't be read”**: there's a typo in the file. Your projects and order are paused, not lost; fix the typo and
  they come back.
- **AI doesn't see the tools**: restart Claude Desktop after installing. In Claude Code, check with `claude mcp list`.
- **Widget gone after restart**: add Übersicht to System Settings → General → Login Items (or rerun the installer).

## Screenshots without your own tasks

To take screenshots or record a demo, create an empty file called `demo` in
`~/Library/Application Support/Reminders Kanban/`. While it exists, the widget and the AI tools only use a separate
Reminders list called **Kanban Demo** (created automatically), with its own projects file, so your real tasks never
appear. Delete the `demo` file to switch back.

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/souljasec/reminders-kanban/main/install.sh | bash -s -- --uninstall
```

This removes the widget, the helper and the AI connections. Your tasks stay in Apple Reminders.
Add `--purge` to also delete the projects and order data.

## Files

```
install.sh             installer / updater / uninstaller
AGENTS.md              install guide for AI assistants
scripts/build-release.sh   builds the ready-made helper and the Claude Desktop extension
kanban.widget/
├── index.jsx          the widget (React, rendered by Übersicht)
├── make-room.py       moves desktop icons out from under the widget
└── src/
    ├── bridge.swift   native helper: Reminders (EventKit) + MCP server + CLI + doctor
    └── Info.plist     lets macOS ask for Reminders access
```

The helper also works as a command-line tool: `reminders-kanban list | add | add-to | move | update | delete | restore | doctor | mcp`.

## License

[MIT](LICENSE). Free to use, change and share.

Übersicht is a separate open-source project by Felix Hageloh and isn't affiliated with this widget.
