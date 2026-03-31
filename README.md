# Status Line

A custom status bar for AI CLI tools that displays live session information below the input box.

```
🤖 Claude Sonnet 4.6 | 🧠 ██░░░░░░░░ 23% | 💰 $0.0142 | ⏱️ 5h ██░░░░░░░░ 15% resets 7:20PM
📁 my-repo | 🌳 main | 🌿 feature/my-branch +2 ~1 #my-session
```

## What it shows

| Segment | Description |
|---|---|
| 🤖 Model | Active AI model name |
| 🧠 Context bar | Context window usage with colour-coded progress bar (green → yellow → red) |
| 💰 Cost | Cumulative session cost in USD |
| ⏱️ Rate limit | 5-hour and 7-day rate limit usage and reset time (only shown when data is available) |
| Vim mode | `[N]` / `[I]` / `[V]` indicator when vim mode is active |
| 📁 Directory | Root repository (or working directory) name |
| 🌳 Worktree | Active git worktree name (only shown when present) |
| 🌿 Branch | Git branch with staged (`+`), modified (`~`), and untracked (`?`) file counts |
| Session | Short session name or ID suffix |

## Files

| File | Tool | Description |
|---|---|---|
| `claude-statusline.ps1` | Claude Code | Status line script for Claude Code |
| `claude-statusline.cmd` | Claude Code | Launcher for `claude-statusline.ps1` via `pwsh` |
| `statusline.ps1` | GitHub Copilot CLI | Status line script for GitHub Copilot CLI |
| `statusline.cmd` | GitHub Copilot CLI | Launcher for `statusline.ps1` via `pwsh` |

## Requirements

- PowerShell 7+ (`pwsh`)
- Windows Terminal or any terminal with UTF-8 and emoji support

---

## Claude Code Setup

### 1. Place the files

Copy the `status-line` folder somewhere permanent, e.g.:

```
C:\Sanjesh\Code\status-line\
├── claude-statusline.ps1
├── claude-statusline.cmd
├── statusline.ps1
├── statusline.cmd
└── README.md
```

### 2. Configure Claude Code

Edit `~/.claude/settings.json` and add the `statusLine` block:

```json
{
  "statusLine": {
    "type": "command",
    "command": "pwsh -NoProfile -NonInteractive -File C:/Sanjesh/Code/status-line/claude-statusline.ps1"
  }
}
```

> **Important:** Use forward slashes in the path — Claude Code runs commands via bash on Windows, and backslashes in paths cause the command to fail silently.

> Update the path to match wherever you placed the folder.

### 3. Restart Claude Code

Fully exit and relaunch. The status bar will appear below the input box.

---

## GitHub Copilot CLI Setup

### 1. Place the files

Same folder as above.

### 2. Configure Copilot CLI

Edit `~/.copilot/config.json` and add the `statusLine` block:

```json
{
  "statusLine": {
    "type": "command",
    "command": "C:\\Sanjesh\\Code\\status-line\\statusline.cmd"
  }
}
```

### 3. Enable experimental mode

The status line requires experimental mode. Inside an active Copilot CLI session run:

```
/experimental on
```

Then restart the CLI.

### 4. Restart Copilot CLI

Fully exit (`Ctrl+D` or `/exit`) and relaunch:

```
copilot
```

---

## Customisation

All display logic is in the respective `.ps1` script. Common tweaks:

**Change progress bar width** — edit the `Bar` function's `$w` default:
```powershell
function Bar([int]$pct, [int]$w = 10) { ... }
```

**Change colour thresholds** — edit the `$ctx_color` block:
```powershell
$ctx_color = if ($ctx_pct -ge 90) { $R } elseif ($ctx_pct -ge 70) { $Y } else { $G }
```

**Remove emojis** — replace the emoji characters in the `$line1` / `$line2` lines at the bottom of the script with plain text labels.

## Troubleshooting

| Problem | Fix |
|---|---|
| Icons show as `??` | Ensure your terminal uses UTF-8 (`chcp 65001`) and a font with emoji support (e.g. Cascadia Code, Segoe UI Emoji) |
| Status bar not visible (Claude Code) | Ensure the path in `settings.json` uses forward slashes; restart Claude Code |
| Status bar not visible (Copilot CLI) | Confirm experimental mode is on (`/experimental`) and restart the CLI |
| Config error on load | Make sure `"type": "command"` is present in the `statusLine` block |
| Script not found | Use an absolute path — relative paths are not supported |
