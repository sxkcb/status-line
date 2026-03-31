@echo off
chcp 65001 > nul
pwsh -NoProfile -File "%~dp0statusline.ps1"
