<#
.SYNOPSIS
    MyAIs Ultimate Environment Deployer
    Handles installation checks, Windows Terminal profiles, prompt setup, and conditional AI panes.
#>

param (
    [Parameter(Mandatory = $true)]
    [ValidateSet("check", "repair", "install-all")]
    [string]$Action
)

$ErrorActionPreference = "Stop"

$TerminalSettingsCandidates = @(
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
)

$ManagedPoshStart = "# >>> my-ais-terminal: oh-my-posh >>>"
$ManagedPoshEnd = "# <<< my-ais-terminal: oh-my-posh <<<"
$ManagedFunctionStart = "# >>> my-ais-terminal: myAIs >>>"
$ManagedFunctionEnd = "# <<< my-ais-terminal: myAIs <<<"

function Test-CommandAvailable {
    param([Parameter(Mandatory = $true)][string]$Name)
    return $null -ne (Get-Command $Name -ErrorAction SilentlyContinue)
}

function Get-TerminalSettingsPath {
    return $TerminalSettingsCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
}

function Get-ComponentStatus {
    $terminalSettingsPath = Get-TerminalSettingsPath

    return [ordered]@{
        Winget = Test-CommandAvailable "winget"
        PowerShell7 = Test-CommandAvailable "pwsh"
        WindowsTerminal = Test-CommandAvailable "wt"
        OhMyPosh = Test-CommandAvailable "oh-my-posh"
        Claude = Test-CommandAvailable "claude"
        Gemini = Test-CommandAvailable "gemini"
        Codex = Test-CommandAvailable "codex"
        TerminalSettings = [bool]$terminalSettingsPath
        TerminalSettingsPath = $terminalSettingsPath
    }
}

function Install-WingetPackage {
    param(
        [Parameter(Mandatory = $true)][string]$Id,
        [Parameter(Mandatory = $true)][string]$Label
    )

    if (-not (Test-CommandAvailable "winget")) {
        throw "winget is required to install $Label."
    }

    Write-Host "Installing $Label..." -ForegroundColor Cyan
    & winget install --id $Id --exact --accept-package-agreements --accept-source-agreements --silent
}

function Ensure-BaseDependencies {
    $status = Get-ComponentStatus

    if (-not $status.Winget) {
        throw "winget is not available. Install App Installer first, then rerun install-all."
    }

    if (-not $status.PowerShell7) {
        Install-WingetPackage -Id "Microsoft.PowerShell" -Label "PowerShell 7"
    }

    if (-not $status.WindowsTerminal) {
        Install-WingetPackage -Id "Microsoft.WindowsTerminal" -Label "Windows Terminal"
    }

    if (-not $status.OhMyPosh) {
        Install-WingetPackage -Id "JanDeDobbeleer.OhMyPosh" -Label "Oh My Posh"
    }
}

function Ensure-NerdFont {
    if (-not (Test-CommandAvailable "oh-my-posh")) {
        Write-Warning "Skipping Nerd Font install because oh-my-posh is not available yet."
        return
    }

    Write-Host "Installing Meslo Nerd Font via Oh My Posh..." -ForegroundColor Cyan
    try {
        & oh-my-posh font install meslo
    } catch {
        Write-Warning "Nerd Font install failed: $($_.Exception.Message)"
    }
}

function Get-MyAIsFunction {
    return @'
function myAIs {
    $availablePanes = @()

    if (Get-Command claude -ErrorAction SilentlyContinue) {
        $availablePanes += @{ Profile = "Blue Pane"; Command = "claude"; Split = $null }
    }
    if (Get-Command gemini -ErrorAction SilentlyContinue) {
        $availablePanes += @{ Profile = "Green Pane"; Command = "gemini"; Split = "-V" }
    }
    if (Get-Command codex -ErrorAction SilentlyContinue) {
        $availablePanes += @{ Profile = "Purple Pane"; Command = "codex"; Split = "-H" }
    }

    if ($availablePanes.Count -eq 0) {
        Write-Warning "No AI CLI found. Expected one or more of: claude, gemini, codex."
        return
    }

    $firstPane = $availablePanes[0]
    $wtArgs = @("-p", $firstPane.Profile, "-d", ".", "pwsh", "-NoExit", "-Command", $firstPane.Command)

    for ($i = 1; $i -lt $availablePanes.Count; $i++) {
        $pane = $availablePanes[$i]
        $wtArgs += ";"
        $wtArgs += "split-pane"
        $wtArgs += "-p"
        $wtArgs += $pane.Profile
        if ($pane.Split) {
            $wtArgs += $pane.Split
        }
        $wtArgs += "-d"
        $wtArgs += "."
        $wtArgs += "pwsh"
        $wtArgs += "-NoExit"
        $wtArgs += "-Command"
        $wtArgs += $pane.Command
    }

    & wt @wtArgs
}
'@
}

function Set-OrReplaceManagedBlock {
    param(
        [Parameter(Mandatory = $true)][string]$Content,
        [Parameter(Mandatory = $true)][string]$StartMarker,
        [Parameter(Mandatory = $true)][string]$EndMarker,
        [Parameter(Mandatory = $true)][string]$BlockBody
    )

    $escapedStart = [regex]::Escape($StartMarker)
    $escapedEnd = [regex]::Escape($EndMarker)
    $block = "$StartMarker`r`n$BlockBody`r`n$EndMarker"

    if ($Content -match $escapedStart) {
        return [regex]::Replace($Content, "$escapedStart[\s\S]*?$escapedEnd", $block)
    }

    if ([string]::IsNullOrWhiteSpace($Content)) {
        return $block
    }

    return ($Content.TrimEnd() + "`r`n`r`n" + $block)
}

function Repair-Settings {
    $terminalSettingsPath = Get-TerminalSettingsPath
    if (-not $terminalSettingsPath) {
        throw "Windows Terminal settings.json not found."
    }

    $settings = Get-Content $terminalSettingsPath -Raw | ConvertFrom-Json
    if (-not $settings.profiles) {
        throw "Windows Terminal settings.json does not contain a profiles section."
    }
    if (-not $settings.profiles.list) {
        $settings.profiles | Add-Member -NotePropertyName list -NotePropertyValue @()
    }

    $profilesToEnsure = @(
        @{ name = "Blue Pane"; bg = "#002B36" },
        @{ name = "Green Pane"; bg = "#013220" },
        @{ name = "Purple Pane"; bg = "#2E0854" }
    )

    foreach ($pInfo in $profilesToEnsure) {
        $p = $settings.profiles.list | Where-Object { $_.name -eq $pInfo.name } | Select-Object -First 1
        if (-not $p) {
            $p = [pscustomobject]@{ name = $pInfo.name }
            $settings.profiles.list += $p
        }

        $p.background = $pInfo.bg
        $p.commandline = "pwsh.exe"
        $p.useAcrylic = $true
        $p.acrylicOpacity = 0.6
        $p.font = @{
            face = "MesloLGM Nerd Font"
            size = 12
        }
    }

    $settings | ConvertTo-Json -Depth 100 | Set-Content $terminalSettingsPath -Encoding utf8
    Write-Host "Updated Windows Terminal settings: $terminalSettingsPath" -ForegroundColor Green
}

function Repair-Profile {
    $psProfile = "$env:USERPROFILE\Documents\PowerShell\Microsoft.PowerShell_profile.ps1"
    $dir = Split-Path $psProfile
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    $content = if (Test-Path $psProfile) { Get-Content $psProfile -Raw } else { "" }

    if (Test-CommandAvailable "oh-my-posh") {
        $poshBlock = 'oh-my-posh init pwsh --config "$env:POSH_THEMES_PATH\jandedobbeleer.omp.json" | Invoke-Expression'
        $content = Set-OrReplaceManagedBlock -Content $content -StartMarker $ManagedPoshStart -EndMarker $ManagedPoshEnd -BlockBody $poshBlock
    } else {
        Write-Warning "oh-my-posh not found. Skipping prompt initialization block."
    }

    $content = Set-OrReplaceManagedBlock -Content $content -StartMarker $ManagedFunctionStart -EndMarker $ManagedFunctionEnd -BlockBody (Get-MyAIsFunction)

    Set-Content -Path $psProfile -Value $content.Trim() -Encoding utf8
    Write-Host "Updated PowerShell profile: $psProfile" -ForegroundColor Green
}

function Show-Status {
    $status = Get-ComponentStatus
    $ready = $status.PowerShell7 -and $status.WindowsTerminal -and $status.OhMyPosh -and $status.TerminalSettings

    Write-Host "Environment status:" -ForegroundColor Cyan
    foreach ($entry in $status.GetEnumerator()) {
        if ($entry.Key -eq "TerminalSettingsPath") {
            if ($entry.Value) {
                Write-Host ("  {0}: {1}" -f $entry.Key, $entry.Value)
            } else {
                Write-Host ("  {0}: missing" -f $entry.Key)
            }
            continue
        }

        $label = if ($entry.Value) { "OK" } else { "Missing" }
        Write-Host ("  {0}: {1}" -f $entry.Key, $label)
    }

    if ($ready) {
        Write-Host "Overall: Ready" -ForegroundColor Green
    } else {
        Write-Host "Overall: Not ready" -ForegroundColor Yellow
    }
}

try {
    switch ($Action) {
        "install-all" {
            Ensure-BaseDependencies
            Ensure-NerdFont
            Repair-Settings
            Repair-Profile
            Show-Status
            Write-Host "Restart Terminal or run '. `$PROFILE' to apply." -ForegroundColor Green
        }
        "repair" {
            Repair-Settings
            Repair-Profile
            Show-Status
            Write-Host "Restart Terminal or run '. `$PROFILE' to apply." -ForegroundColor Green
        }
        "check" {
            Show-Status
        }
    }
} catch {
    Write-Error $_.Exception.Message
    exit 1
}
