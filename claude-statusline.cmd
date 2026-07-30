@echo off
chcp 65001 > nul
pwsh -NoProfile -NonInteractive -File "%~dp0claude-statusline.ps1"
