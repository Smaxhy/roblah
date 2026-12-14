# BitLeveling: start Claude Code on this PC, connected to the open Roblox Studio (its own MCP server).
# Start-Claude.cmd runs this. It shows every step and never closes on its own.
$ErrorActionPreference = 'Continue'
Set-Location -LiteralPath $PSScriptRoot
function Say([string]$t) { Write-Host "  $t" }
function Has([string]$cmd) { [bool](Get-Command $cmd -ErrorAction SilentlyContinue) }

Write-Host ""
Say "BitLeveling: Claude in your Roblox Studio"
Write-Host ""

if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'TASK.md'))) {
    Say "[!!] TASK.md isn't next to this file. Right-click Claude-Studio.zip > Extract All,"
    Say "     open the extracted folder and run Start-Claude.cmd from there."
    return
}

# 1. Roblox Studio and its MCP server
if (-not (Get-Process -Name 'RobloxStudioBeta' -ErrorAction SilentlyContinue)) {
    Say "[!!] Roblox Studio isn't running. Open your BitLeveling place first."
}
$robloxDir = Join-Path $env:LOCALAPPDATA 'Roblox'
$server = $null
$bat = Join-Path $robloxDir 'mcp.bat'
if (Test-Path -LiteralPath $bat) {
    $server = [ordered]@{ command = 'cmd.exe'; args = @('/c', $bat) }
} else {
    $exe = Get-ChildItem -LiteralPath $robloxDir -Recurse -Filter 'StudioMCP*.exe' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($exe) { $server = [ordered]@{ command = $exe.FullName; args = @() } }
}
if (-not $server) {
    Say "[!!] Couldn't find Roblox Studio's MCP server on this PC."
    Say "     In Studio: Assistant Settings > MCP Servers > turn on 'Studio as MCP server',"
    Say "     update Studio if that option is missing, then run this again."
    Say "     (Looked for $bat and StudioMCP.exe under $robloxDir.)"
    return
}
Say ("[ok] Studio's MCP server: " + $server.command + ' ' + ($server.args -join ' '))
$config = [ordered]@{ mcpServers = [ordered]@{ Roblox_Studio = $server } }
$configPath = Join-Path $PSScriptRoot 'studio-mcp.json'
[System.IO.File]::WriteAllText($configPath, ($config | ConvertTo-Json -Depth 6))

# 2. Git (Claude Code on Windows needs it)
if (-not (Has 'git')) {
    if (Test-Path -LiteralPath "$env:ProgramFiles\Git\cmd\git.exe") {
        $env:Path = "$env:ProgramFiles\Git\cmd;$env:Path"
    } else {
        Say "Installing Git for Windows once (winget)..."
        winget install -e --id Git.Git --accept-package-agreements --accept-source-agreements
        $env:Path = "$env:ProgramFiles\Git\cmd;$env:Path"
    }
}
if (Has 'git') { Say "[ok] Git found." } else { Say "[!!] Git still isn't found. Install it from git-scm.com, then run this again."; return }

# 3. Claude Code
if (-not (Has 'claude')) { $env:Path = "$env:USERPROFILE\.local\bin;$env:Path" }
if (-not (Has 'claude')) {
    Say "Installing Claude Code once (official installer from claude.ai)..."
    Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
    $env:Path = "$env:USERPROFILE\.local\bin;$env:Path"
}
if (-not (Has 'claude')) {
    Say "[!!] Claude Code isn't found yet. Close this window and run Start-Claude.cmd again."
    return
}
Say "[ok] Claude Code found."

# 4. Start Claude
Write-Host ""
Say "Starting Claude. The first time it asks you to sign in: use the same account as your Claude chat."
Write-Host ""
& claude "Read TASK.md in this folder and do the BitLeveling task in my open Roblox Studio through the Roblox_Studio MCP tools." --mcp-config $configPath
Write-Host ""
Say "Claude closed (exit code $LASTEXITCODE)."
