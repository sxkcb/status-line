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
| 💰 Cost / 🎫 AI Credit | Claude shows the client-reported session cost, or a `~` token-based estimate when the provider reports zero. Copilot shows live session AI Credits from `ai_used`. |
| ⏱️ Rate limit | 5-hour and 7-day rate limit usage and reset time (only shown when data is available) |
| Vim mode | `[N]` / `[I]` / `[V]` indicator when vim mode is active |
| 📁 Directory | Root repository (or working directory) name |
| 🌳 Worktree | Active git worktree name (only shown when present) |
| 🌿 Branch | Git branch with staged (`+`), modified (`~`), and untracked (`?`) file counts |
| Session | Short session name or ID suffix |

## Files

| File | Platform | Tool | Description |
|---|---|---|---|
| `claude-statusline.ps1` | All | Claude Code | Status line script for Claude Code |
| `claude-statusline.cmd` | Windows | Claude Code | Launcher for `claude-statusline.ps1` |
| `claude-statusline.sh` | Mac / Linux | Claude Code | Launcher for `claude-statusline.ps1` |
| `statusline.ps1` | All | GitHub Copilot CLI | Status line script for GitHub Copilot CLI |
| `statusline.cmd` | Windows | GitHub Copilot CLI | Launcher for `statusline.ps1` |
| `statusline.sh` | Mac / Linux | GitHub Copilot CLI | Launcher for `statusline.ps1` |

## Requirements

- PowerShell 7+ (`pwsh`)
  - Windows: included or install from [aka.ms/powershell](https://aka.ms/powershell)
  - Mac: `brew install --cask powershell`
  - Linux: see [PowerShell install docs](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-linux)
- A terminal with UTF-8 and emoji support

---

## Claude Code Setup

### 1. Place the files

Copy the `status-line` folder somewhere permanent, e.g.:

**Windows**
```
C:\Users\you\status-line\
├── claude-statusline.ps1
├── claude-statusline.cmd
├── claude-statusline.sh
├── statusline.ps1
├── statusline.cmd
├── statusline.sh
└── README.md
```

**Mac / Linux**
```
~/status-line/
├── claude-statusline.ps1
├── claude-statusline.sh
├── statusline.ps1
├── statusline.sh
└── README.md
```

### 2. Make the shell scripts executable (Mac / Linux only)

```bash
chmod +x ~/status-line/claude-statusline.sh
chmod +x ~/status-line/statusline.sh
```

### 3. Configure Claude Code

Edit `~/.claude/settings.json` and add the `statusLine` block.

**Windows**
```json
{
  "statusLine": {
    "type": "command",
    "command": "pwsh -NoProfile -NonInteractive -File C:/Users/you/status-line/claude-statusline.ps1"
  }
}
```
> Use forward slashes in the path — Claude Code runs commands via bash on Windows, and backslashes cause the command to fail silently.

**Mac / Linux**
```json
{
  "statusLine": {
    "type": "command",
    "command": "/Users/you/status-line/claude-statusline.sh"
  }
}
```

> Update the path to match wherever you placed the folder.

### 4. Restart Claude Code

Fully exit and relaunch. The status bar will appear below the input box.

---

## GitHub Copilot CLI Setup

### 1. Place the files

Same folder as above.

### 2. Configure Copilot CLI

Edit `~/.copilot/config.json` and add the `statusLine` block.

**Windows**
```json
{
  "statusLine": {
    "type": "command",
    "command": "C:\\Users\\you\\status-line\\statusline.cmd"
  }
}
```

**Mac / Linux**
```json
{
  "statusLine": {
    "type": "command",
    "command": "/Users/you/status-line/statusline.sh"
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
| Icons show as `??` | Ensure your terminal uses UTF-8 (Windows: `chcp 65001`) and a font with emoji support (e.g. Cascadia Code, Segoe UI Emoji) |
| Status bar not visible (Claude Code) | Ensure the path in `settings.json` uses forward slashes; restart Claude Code |
| Status bar not visible (Copilot CLI) | Confirm experimental mode is on (`/experimental`) and restart the CLI |
| Config error on load | Make sure `"type": "command"` is present in the `statusLine` block |
| Script not found | Use an absolute path — relative paths are not supported |
