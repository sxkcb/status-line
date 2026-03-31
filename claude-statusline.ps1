#!/usr/bin/env pwsh
# Claude Code status line script
# Receives session JSON via stdin, outputs a formatted 2-line status bar.
# Configure in ~/.claude/settings.json:
#   "statusLine": { "type": "command", "command": "C:\\path\\to\\claude-statusline.cmd" }

$OutputEncoding = [Console]::InputEncoding = [Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$raw = [Console]::In.ReadToEnd()
$data = $raw | ConvertFrom-Json

# ── Extract fields from Claude Code JSON schema ───────────────────────────────
$model      = if ($data.model.display_name) { $data.model.display_name } else { "Claude" }
$ctx_pct    = if ($null -ne $data.context_window.used_percentage) { [int]$data.context_window.used_percentage } else { 0 }
$total_cost = $data.cost.total_cost_usd
$worktree   = if ($data.worktree.name) { $data.worktree.name } else { $null }
$cwd        = if ($data.worktree.original_cwd) { $data.worktree.original_cwd } `
              elseif ($data.workspace.current_dir) { $data.workspace.current_dir } `
              elseif ($data.cwd) { $data.cwd } `
              else { $PWD.Path }
$sess_name  = if ($data.session_name) { $data.session_name } `
              elseif ($data.session_id) { $data.session_id.Substring(0, [Math]::Min(8, $data.session_id.Length)) } `
              else { "" }
$rl_5h_pct  = if ($null -ne $data.rate_limits.five_hour.used_percentage) { [int]$data.rate_limits.five_hour.used_percentage } else { 0 }
$rl_5h_rst  = $data.rate_limits.five_hour.resets_at
$rl_7d_pct  = if ($null -ne $data.rate_limits.seven_day.used_percentage) { [int]$data.rate_limits.seven_day.used_percentage } else { 0 }
$vim_mode   = $data.vim.mode

# ── ANSI colours ─────────────────────────────────────────────────────────────
$G = "`e[32m"; $Y = "`e[33m"; $R = "`e[31m"
$C = "`e[36m"; $M = "`e[35m"; $DIM = "`e[2m"; $X = "`e[0m"

# ── Progress bar ─────────────────────────────────────────────────────────────
function Bar([int]$pct, [int]$w = 10) {
    $f = [int]($pct * $w / 100)
    return ("█" * $f) + ("░" * ($w - $f))
}

# ── Context window ────────────────────────────────────────────────────────────
$ctx_color = if ($ctx_pct -ge 90) { $R } elseif ($ctx_pct -ge 70) { $Y } else { $G }

# ── Cost ─────────────────────────────────────────────────────────────────────
$cost_str = if ($total_cost) { "`$" + ("{0:F4}" -f [double]$total_cost) } else { "`$0.0000" }

# ── Rate limits ───────────────────────────────────────────────────────────────
$rl_str = ""
if ($null -ne $data.rate_limits.five_hour) {
    $rl_color = if ($rl_5h_pct -ge 90) { $R } elseif ($rl_5h_pct -ge 70) { $Y } else { $G }
    $rl_bar   = Bar $rl_5h_pct
    $reset_str = ""
    if ($rl_5h_rst) {
        try { $reset_str = " resets " + [DateTimeOffset]::FromUnixTimeSeconds($rl_5h_rst).LocalDateTime.ToString("h:mmtt") }
        catch { }
    }
    $rl_str = "${rl_color}5h ${rl_bar} ${rl_5h_pct}%${reset_str}${X}"
}

if ($null -ne $data.rate_limits.seven_day) {
    $rl7_color = if ($rl_7d_pct -ge 90) { $R } elseif ($rl_7d_pct -ge 70) { $Y } else { $G }
    $rl7_bar   = Bar $rl_7d_pct
    $rl7_part  = "${rl7_color}7d ${rl7_bar} ${rl_7d_pct}%${X}"
    $rl_str    = if ($rl_str) { "${rl_str}  ${rl7_part}" } else { $rl7_part }
}

# ── Vim mode ──────────────────────────────────────────────────────────────────
$vim_str = ""
if ($vim_mode) {
    $vim_str = switch ($vim_mode) {
        "NORMAL" { "${C}[N]${X}" }
        "INSERT" { "${G}[I]${X}" }
        "VISUAL" { "${M}[V]${X}" }
        default  { "${DIM}[$vim_mode]${X}" }
    }
}

# ── Git info ─────────────────────────────────────────────────────────────────
$git_str     = "no git"
$dir_display = Split-Path $cwd -Leaf

try {
    Push-Location $cwd -ErrorAction Stop
    try {
        $null = git rev-parse --git-dir 2>$null
        if ($LASTEXITCODE -eq 0) {
            $branch = git branch --show-current 2>$null
            if (-not $branch) { $branch = git rev-parse --abbrev-ref HEAD 2>$null }

            $staged    = (git diff --cached --numstat --no-optional-locks 2>$null | Measure-Object -Line).Lines
            $modified  = (git diff --numstat --no-optional-locks 2>$null | Measure-Object -Line).Lines
            $untracked = (git ls-files --others --exclude-standard 2>$null | Measure-Object -Line).Lines

            $git_str = $branch
            if ($staged    -gt 0) { $git_str += " ${G}+${staged}${X}" }
            if ($modified  -gt 0) { $git_str += " ${Y}~${modified}${X}" }
            if ($untracked -gt 0) { $git_str += " ${R}?${untracked}${X}" }

            $repo_root = git rev-parse --show-toplevel 2>$null
            if ($repo_root) { $dir_display = Split-Path $repo_root -Leaf }
        }
    } finally { Pop-Location }
} catch { }

# ── Session label ─────────────────────────────────────────────────────────────
$sess_str = if ($sess_name) { " ${DIM}#${sess_name}${X}" } else { "" }

# ── Worktree label ────────────────────────────────────────────────────────────
$wt_str = if ($worktree) { " | 🌳 ${worktree}" } else { "" }

# ── Assemble lines ────────────────────────────────────────────────────────────
$line1 = "🤖 ${model} | 🧠 ${ctx_color}$(Bar $ctx_pct) ${ctx_pct}%${X} | 💰 ${cost_str}"
if ($rl_str)  { $line1 += " | ⏱️  ${rl_str}" }
if ($vim_str) { $line1 += " | ${vim_str}" }

$line2 = "📁 ${C}${dir_display}${X}${wt_str} | 🌿 ${git_str}${sess_str}"

Write-Host $line1
Write-Host $line2
