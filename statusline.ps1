#!/usr/bin/env pwsh
# Copilot CLI status line script
# Receives session JSON via stdin, outputs a formatted 2-line status bar.
# Configure in ~/.copilot/config.json:
#   "statusLine": { "type": "command", "command": "C:\\path\\to\\statusline.cmd" }

$OutputEncoding = [Console]::InputEncoding = [Console]::OutputEncoding = [System.Text.Encoding]::UTF8


$raw = [Console]::In.ReadToEnd()
$data = $raw | ConvertFrom-Json

function Get-NumericField($obj, [string[]]$names) {
    if ($null -eq $obj) { return $null }

    foreach ($name in $names) {
        $prop = $obj.PSObject.Properties[$name]
        if ($null -ne $prop -and $null -ne $prop.Value -and $prop.Value -ne '') {
            try { return [double]$prop.Value } catch { }
        }
    }

    return $null
}

function Get-PercentageField($obj) {
    if ($null -eq $obj) { return 0 }

    $pct = Get-NumericField $obj @(
        'current_context_used_percentage',
        'currentContextUsedPercentage',
        'used_percentage',
        'usedPercent',
        'usedPercentage',
        'used_percent',
        'percentage_used',
        'percent_used',
        'percentageUsed'
    )

    if ($null -eq $pct) {
        $used = Get-NumericField $obj @('current_context_tokens', 'currentContextTokens')
        $limit = Get-NumericField $obj @(
            'displayed_context_limit',
            'displayedContextLimit',
            'context_window_size',
            'contextWindowSize'
        )
        if ($null -ne $used -and $null -ne $limit -and $limit -gt 0) {
            $pct = ($used / $limit) * 100
        }
    }

    if ($null -eq $pct) { return 0 }
    return [int][Math]::Floor([Math]::Max(0.0, [Math]::Min(100.0, $pct)))
}

$model      = if ($data.model.display_name) { $data.model.display_name } else { "Copilot" }
$ctx_pct    = Get-PercentageField $data.context_window
$worktree   = if ($data.worktree.name) { $data.worktree.name } else { $null }
$cwd        = if ($data.worktree.original_cwd) { $data.worktree.original_cwd } `
              elseif ($data.workspace.current_dir) { $data.workspace.current_dir } `
              elseif ($data.cwd) { $data.cwd } `
              else { $PWD.Path }
$sess_name  = if ($data.session_name) { $data.session_name } elseif ($data.session_id) { $data.session_id.Substring(0, [Math]::Min(8, $data.session_id.Length)) } else { "" }
$rl_5h_pct  = Get-PercentageField $data.rate_limits.five_hour
$rl_5h_rst  = $data.rate_limits.five_hour.resets_at
$rl_7d_pct  = Get-PercentageField $data.rate_limits.seven_day
$vim_mode   = $data.vim.mode

# ── ANSI colours ─────────────────────────────────────────────────────────────
$G = "`e[32m"; $Y = "`e[33m"; $R = "`e[31m"
$C = "`e[36m"; $M = "`e[35m"; $DIM = "`e[2m"; $X = "`e[0m"

# ── Progress bar ─────────────────────────────────────────────────────────────
function Bar([int]$pct, [int]$w = 10) {
    $f = [int][Math]::Floor($pct * $w / 100.0)
    return ("█" * $f) + ("░" * ($w - $f))
}

# ── Context window ────────────────────────────────────────────────────────────
$ctx_color = if ($ctx_pct -ge 90) { $R } elseif ($ctx_pct -ge 70) { $Y } else { $G }

# ── AI credit usage ───────────────────────────────────────────────────────────
$credit_str = $null
if ($data.ai_used.formatted) {
    $credit_str = [string]$data.ai_used.formatted
} else {
    $nano_aiu = Get-NumericField $data.ai_used @('total_nano_aiu', 'totalNanoAiu')
    if ($null -ne $nano_aiu) {
        $credit_str = "{0:0.####}" -f ($nano_aiu / 1000000000)
    }
}

if (-not $credit_str) {
    $premium_requests = Get-NumericField $data.cost @('total_premium_requests', 'totalPremiumRequests')
    if ($null -ne $premium_requests) {
        $credit_str = "{0:0.##} premium req" -f $premium_requests
    }
}

if (-not $credit_str) { $credit_str = "n/a" }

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
        "normal" { "${C}[N]${X}" }
        "insert" { "${G}[I]${X}" }
        "visual" { "${M}[V]${X}" }
        default  { "${DIM}[$vim_mode]${X}" }
    }
}

# ── Git info ─────────────────────────────────────────────────────────────────
$git_str    = "no git"
$dir_display = Split-Path $cwd -Leaf

try {
    Push-Location $cwd -ErrorAction Stop
    try {
        $null = git rev-parse --git-dir 2>$null
        if ($LASTEXITCODE -eq 0) {
            $branch = git branch --show-current 2>$null
            if (-not $branch) { $branch = git rev-parse --abbrev-ref HEAD 2>$null }

            $staged   = (git --no-optional-locks diff --cached --numstat 2>$null | Measure-Object -Line).Lines
            $modified = (git --no-optional-locks diff --numstat 2>$null | Measure-Object -Line).Lines
            $untracked = (git ls-files --others --exclude-standard 2>$null | Measure-Object -Line).Lines

            $aheadRaw  = git rev-list --count "@{u}..HEAD" 2>$null
            $behindRaw = git rev-list --count "HEAD..@{u}" 2>$null
            $ahead  = if ($aheadRaw  -match '^\d+$') { [int]$aheadRaw }  else { 0 }
            $behind = if ($behindRaw -match '^\d+$') { [int]$behindRaw } else { 0 }

            $git_str = $branch
            if ($staged   -gt 0) { $git_str += " ${G}+${staged}${X}" }
            if ($modified -gt 0) { $git_str += " ${Y}~${modified}${X}" }
            if ($untracked -gt 0) { $git_str += " ${R}?${untracked}${X}" }
            if ($ahead    -gt 0) { $git_str += " ${C}↑${ahead}${X}" }
            if ($behind   -gt 0) { $git_str += " ${M}↓${behind}${X}" }

            $repo_root   = git rev-parse --show-toplevel 2>$null
            if ($repo_root) { $dir_display = Split-Path $repo_root -Leaf }
        }
    } finally { Pop-Location }
} catch { }

# ── Session label ─────────────────────────────────────────────────────────────
$sess_str = if ($sess_name) { " ${DIM}#${sess_name}${X}" } else { "" }

# ── Worktree label ────────────────────────────────────────────────────────────
$wt_str = if ($worktree) { " | 🌳 ${worktree}" } else { "" }

# ── Assemble lines ────────────────────────────────────────────────────────────
$line1 = "🤖 ${model} | 🧠 ${ctx_color}$(Bar $ctx_pct) ${ctx_pct}%${X} | 🎫 ${credit_str}"
if ($rl_str)  { $line1 += " | ⏱️  ${rl_str}" }
if ($vim_str) { $line1 += " | ${vim_str}" }

$line2 = "📁 ${C}${dir_display}${X}${wt_str} | 🌿 ${git_str}${sess_str}"

Write-Host "${line1} | ${line2}"
