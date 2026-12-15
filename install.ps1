<#
.SYNOPSIS
    Cross-Platform Dotfiles, Packages & PowerShell Terminal Setup for Windows
.DESCRIPTION
    Interactive CLI checklist to install your desktop & terminal apps via winget,
    install JetBrainsMono Nerd Font, link your dotfiles (Starship & Neovim configs),
    configure PowerShell ($PROFILE), and optionally launch Chris Titus Tech's
    Windows Utility (WinUtil).
.EXAMPLE
    irm https://raw.githubusercontent.com/Jan-Bober/dotfiles/main/install.ps1 | iex
#>

[CmdletBinding()]
param(
    [switch]$InstallAll,
    [string]$RepoUrl = "https://github.com/Jan-Bober/dotfiles.git",
    [string]$DotfilesDir = "$HOME\dotfiles"
)

$ErrorActionPreference = "Stop"

function Write-Info { param([string]$Msg) Write-Host "[INFO] $Msg" -ForegroundColor Cyan }
function Write-Warn { param([string]$Msg) Write-Host "[WARN] $Msg" -ForegroundColor Yellow }
function Write-Err  { param([string]$Msg) Write-Host "[ERR ] $Msg" -ForegroundColor Red }

# ------------------------------------------------------------------------------
# 1. Interactive App Choice Menu
# ------------------------------------------------------------------------------
$AppItems = @(
    [PSCustomObject]@{ Key = "pwsh_core";     Label = "PowerShell 7 + Git + Windows Terminal (Core)"; Selected = $true;  WingetId = "Microsoft.PowerShell,Git.Git,Microsoft.WindowsTerminal" }
    [PSCustomObject]@{ Key = "neovim";        Label = "Neovim (Text editor)";                         Selected = $true;  WingetId = "Neovim.Neovim" }
    [PSCustomObject]@{ Key = "htop";          Label = "btop (htop equivalent for Windows)";           Selected = $true;  WingetId = "aristocratos.btop4win" }
    [PSCustomObject]@{ Key = "fastfetch";     Label = "fastfetch (Fast system info tool)";            Selected = $true;  WingetId = "Fastfetch-cli.Fastfetch" }
    [PSCustomObject]@{ Key = "vlc";           Label = "VLC Media Player";                             Selected = $true;  WingetId = "VideoLAN.VLC" }
    [PSCustomObject]@{ Key = "spotify";       Label = "Spotify Desktop";                              Selected = $true;  WingetId = "Spotify.Spotify" }
    [PSCustomObject]@{ Key = "zen_browser";   Label = "Zen Browser";                                  Selected = $true;  WingetId = "Zen-Team.Zen-Browser" }
    [PSCustomObject]@{ Key = "powertoys";     Label = "Microsoft PowerToys (Windows utilities)";      Selected = $true;  WingetId = "Microsoft.PowerToys" }
    [PSCustomObject]@{ Key = "windhawk";      Label = "Windhawk (Windows & Explorer mods)";           Selected = $true;  WingetId = "RamenSoftware.Windhawk" }
    [PSCustomObject]@{ Key = "fzf";           Label = "fzf (Fuzzy finder)";                           Selected = $true;  WingetId = "junegunn.fzf" }
    [PSCustomObject]@{ Key = "eza";           Label = "eza (Modern ls replacement)";                  Selected = $true;  WingetId = "eza-community.eza" }
    [PSCustomObject]@{ Key = "bat";           Label = "bat (Syntax-highlighted cat)";                 Selected = $true;  WingetId = "sharkdp.bat" }
    [PSCustomObject]@{ Key = "fd";            Label = "fd (Fast find replacement)";                   Selected = $true;  WingetId = "sharkdp.fd" }
    [PSCustomObject]@{ Key = "ripgrep";       Label = "ripgrep / rg (Fast grep replacement)";         Selected = $true;  WingetId = "BurntSushi.ripgrep.MSVC" }
    [PSCustomObject]@{ Key = "zoxide";        Label = "zoxide (Smarter cd)";                          Selected = $true;  WingetId = "ajeetdsouza.zoxide" }
    [PSCustomObject]@{ Key = "starship";      Label = "Starship (Cross-shell prompt)";                Selected = $true;  WingetId = "Starship.Starship" }
    [PSCustomObject]@{ Key = "gh";            Label = "GitHub CLI (gh)";                              Selected = $true;  WingetId = "GitHub.cli" }
    [PSCustomObject]@{ Key = "nerdfont";      Label = "JetBrainsMono Nerd Font";                      Selected = $true;  WingetId = "DEVCOM.JetBrainsMonoNerdFont" }
    [PSCustomObject]@{ Key = "dotfiles_link"; Label = "Clone Dotfiles & Link Starship + Neovim";      Selected = $true;  WingetId = "" }
    [PSCustomObject]@{ Key = "ps_profile";    Label = "Configure PowerShell Profile & Modules";       Selected = $true;  WingetId = "" }
    [PSCustomObject]@{ Key = "ctt_winutil";   Label = "Run Chris Titus Tech WinUtil (Tweaks/Debloat)"; Selected = $false; WingetId = "" }
)

function Show-AppChoiceMenu {
    if ($InstallAll -or $env:INSTALL_ALL -eq "1") {
        Write-Info "InstallAll enabled; installing default selections (WinUtil opt-in via menu)."
        return
    }

    while ($true) {
        try { Clear-Host } catch { Write-Host "" }
        Write-Host "==================================================================" -ForegroundColor Cyan
        Write-Host "  Windows Dotfiles & PowerShell Setup — Select Components" -ForegroundColor Cyan
        Write-Host "==================================================================" -ForegroundColor Cyan

        for ($i = 0; $i -lt $AppItems.Count; $i++) {
            $item = $AppItems[$i]
            $num  = "{0,2}" -f ($i + 1)
            if ($item.Selected) {
                Write-Host "  $num) " -NoNewline
                Write-Host "[x]" -ForegroundColor Green -NoNewline
                Write-Host " $($item.Label)"
            } else {
                Write-Host "  $num) " -NoNewline
                Write-Host "[ ]" -ForegroundColor Red -NoNewline
                Write-Host " $($item.Label)"
            }
        }

        Write-Host ""
        Write-Host "Commands: [1-$($AppItems.Count)] toggle (space-separated) | [a] all | [n] none | [ENTER] start | [q] quit"
        $choice = Read-Host ">"

        switch -Regex ($choice.Trim()) {
            "^$" { return }
            "^[aA]$" {
                foreach ($item in $AppItems) { $item.Selected = $true }
            }
            "^[nN]$" {
                foreach ($item in $AppItems) { $item.Selected = $false }
            }
            "^[qQ]$" {
                Write-Err "Installation cancelled by user."
                exit 0
            }
            default {
                $tokens = $choice -split "\s+"
                foreach ($tok in $tokens) {
                    if ($tok -match "^\d+$") {
                        $idx = [int]$tok - 1
                        if ($idx -ge 0 -and $idx -lt $AppItems.Count) {
                            $AppItems[$idx].Selected = -not $AppItems[$idx].Selected
                        }
                    }
                }
            }
        }
    }
}

function Is-Selected {
    param([string]$Key)
    $found = $AppItems | Where-Object { $_.Key -eq $Key } | Select-Object -First 1
    return ($null -ne $found -and $found.Selected)
}

# ------------------------------------------------------------------------------
# 2. Install Selected Apps via Winget
# ------------------------------------------------------------------------------
function Install-WingetPackages {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Err "winget (App Installer) is not available. Please install 'App Installer' from Microsoft Store first."
        exit 1
    }

    Write-Info "Updating winget sources..."
    winget source update | Out-Null

    foreach ($item in $AppItems) {
        if (-not $item.Selected -or [string]::IsNullOrWhiteSpace($item.WingetId)) {
            continue
        }

        $ids = $item.WingetId -split ","
        foreach ($pkgId in $ids) {
            Write-Info "Installing $pkgId ($($item.Label))..."
            winget install --id $pkgId --exact --silent --accept-package-agreements --accept-source-agreements
            if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) {
                Write-Warn "winget returned exit code $LASTEXITCODE for $pkgId (may already be installed)."
            }
        }
    }

    $machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath    = [System.Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path    = "$userPath;$machinePath"
}

# ------------------------------------------------------------------------------
# 3. Clone/Update Dotfiles & Link Starship + Neovim Configs
# ------------------------------------------------------------------------------
function Setup-DotfilesLinks {
    if (-not (Is-Selected "dotfiles_link")) { return }

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Warn "Git is not in PATH yet; skipping dotfiles clone."
        return
    }

    if (Test-Path "$DotfilesDir\.git") {
        Write-Info "Updating existing dotfiles repo at $DotfilesDir..."
        git -C $DotfilesDir pull --ff-only
    } else {
        Write-Info "Cloning dotfiles repo into $DotfilesDir..."
        git clone $RepoUrl $DotfilesDir
    }

    $configDir = Join-Path $HOME ".config"
    if (-not (Test-Path $configDir)) {
        New-Item -ItemType Directory -Path $configDir -Force | Out-Null
    }

    $starshipSrc  = Join-Path $DotfilesDir "zsh\.config\zsh\starship.toml"
    $starshipDest = Join-Path $configDir "starship.toml"
    if (Test-Path $starshipSrc) {
        Write-Info "Linking Starship config -> $starshipDest"
        Copy-Item -Path $starshipSrc -Destination $starshipDest -Force
    }

    $nvimSrc  = Join-Path $DotfilesDir "nvim\.config\nvim"
    $nvimDest = Join-Path $env:LOCALAPPDATA "nvim"
    $hasRealNvimFiles = (Test-Path $nvimSrc) -and (
        Get-ChildItem -Path $nvimSrc -Force | Where-Object { $_.Name -ne ".gitkeep" } | Measure-Object
    ).Count -gt 0

    if ($hasRealNvimFiles) {
        if ((Test-Path $nvimDest) -and -not ((Get-Item $nvimDest).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            $backup = "$nvimDest.backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
            Write-Warn "Backing up existing Neovim config to $backup"
            Move-Item -Path $nvimDest -Destination $backup
        }
        Write-Info "Linking Neovim config -> $nvimDest"
        try {
            if (Test-Path $nvimDest) { Remove-Item $nvimDest -Force -Recurse }
            New-Item -ItemType SymbolicLink -Path $nvimDest -Target $nvimSrc -Force | Out-Null
        } catch {
            Write-Warn "Developer Mode not enabled for symlinks; creating Directory Junction instead..."
            cmd /c mklink /J "`"$nvimDest`"" "`"$nvimSrc`"" | Out-Null
        }
    } else {
        Write-Info "Skipping Neovim link (scaffold only; add your Neovim config to repo first)."
    }
}

# ------------------------------------------------------------------------------
# 4. Configure PowerShell Profile ($PROFILE) & Modules
# ------------------------------------------------------------------------------
function Setup-PowerShellProfile {
    if (-not (Is-Selected "ps_profile")) { return }

    Write-Info "Installing PowerShell modules (PSReadLine, PSFzf, Terminal-Icons)..."
    try {
        if (-not (Get-PackageProvider -Name NuGet -ErrorAction SilentlyContinue)) {
            Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null
        }
        Set-PSRepository -Name PSGallery -InstallationPolicy Trusted -ErrorAction SilentlyContinue
        foreach ($mod in @("PSReadLine", "PSFzf", "Terminal-Icons")) {
            if (-not (Get-Module -ListAvailable -Name $mod)) {
                Install-Module -Name $mod -Scope CurrentUser -Force -AllowClobber
            }
        }
    } catch {
        Write-Warn "Could not install some PSGallery modules automatically: $_"
    }

    $profileDir = Split-Path -Parent $PROFILE
    if (-not (Test-Path $profileDir)) {
        New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
    }

    if (Test-Path $PROFILE) {
        $backupProfile = "$PROFILE.backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
        Write-Warn "Backing up existing PowerShell profile to $backupProfile"
        Copy-Item -Path $PROFILE -Destination $backupProfile -Force
    }

    $profileContent = @'
# ==============================================================================
# PowerShell Profile — Cross-Platform Dotfiles Setup
# ==============================================================================

$env:EDITOR          = "nvim"
$env:VISUAL          = "nvim"
$env:STARSHIP_CONFIG = "$HOME\.config\starship.toml"
$env:BAT_THEME       = "gruvbox-dark"

if (Get-Module -ListAvailable -Name Terminal-Icons) {
    Import-Module Terminal-Icons
}

if (Get-Module -ListAvailable -Name PSReadLine) {
    Import-Module PSReadLine
    Set-PSReadLineOption -PredictionSource HistoryAndPlugin
    Set-PSReadLineOption -PredictionViewStyle ListView
    Set-PSReadLineOption -EditMode Windows
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
}

if ((Get-Command fzf -ErrorAction SilentlyContinue) -and (Get-Module -ListAvailable -Name PSFzf)) {
    Import-Module PSFzf
    Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
}

Set-Alias -Name vim  -Value nvim -ErrorAction SilentlyContinue
Set-Alias -Name vi   -Value nvim -ErrorAction SilentlyContinue
Set-Alias -Name grep -Value rg   -ErrorAction SilentlyContinue
Set-Alias -Name find -Value fd   -ErrorAction SilentlyContinue

if (Get-Command bat -ErrorAction SilentlyContinue) {
    Set-Alias -Name cat -Value bat -Option AllScope -Force
}

if (Get-Command eza -ErrorAction SilentlyContinue) {
    function ls  { eza --icons --group-directories-first @args }
    function ll  { eza -lh --icons --git --group-directories-first @args }
    function la  { eza -lah --icons --git --group-directories-first @args }
    function lt  { eza --tree --level=2 --icons @args }
}

function ..   { Set-Location .. }
function ...  { Set-Location ..\.. }
function .... { Set-Location ..\..\.. }

if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init powershell | Out-String) })
}

if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (& starship init powershell)
}
'@

    Set-Content -Path $PROFILE -Value $profileContent -Encoding UTF8
    Write-Info "PowerShell profile written to $PROFILE"
}

# ------------------------------------------------------------------------------
# 5. Configure Windows Terminal to Use JetBrainsMono Nerd Font
# ------------------------------------------------------------------------------
function Setup-WindowsTerminalFont {
    if (-not (Is-Selected "nerdfont")) { return }

    $wtSettingsPaths = @(
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json"
    )

    foreach ($settingsPath in $wtSettingsPaths) {
        if (Test-Path $settingsPath) {
            try {
                $json = Get-Content -Path $settingsPath -Raw | ConvertFrom-Json
                if (-not $json.profiles.defaults) {
                    $json.profiles | Add-Member -MemberType NoteProperty -Name "defaults" -Value ([PSCustomObject]@{})
                }
                if (-not $json.profiles.defaults.font) {
                    $json.profiles.defaults | Add-Member -MemberType NoteProperty -Name "font" -Value ([PSCustomObject]@{})
                }
                $json.profiles.defaults.font | Add-Member -MemberType NoteProperty -Name "face" -Value "JetBrainsMono Nerd Font" -Force
                $json | ConvertTo-Json -Depth 10 | Set-Content -Path $settingsPath -Encoding UTF8
                Write-Info "Set Windows Terminal default font to 'JetBrainsMono Nerd Font' in $settingsPath"
            } catch {
                Write-Warn "Could not update Windows Terminal settings automatically: $_"
            }
        }
    }
}

# ------------------------------------------------------------------------------
# 6. Optional: Run Chris Titus Tech's Windows Utility (WinUtil)
# ------------------------------------------------------------------------------
function Invoke-ChrisTitusWinUtil {
    if (-not (Is-Selected "ctt_winutil")) { return }

    Write-Warn "Launching Chris Titus Tech's Windows Utility (WinUtil)..."
    Write-Info "Tip: Create a System Restore Point first and review tweaks before applying."

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Info "Requesting Administrator elevation for WinUtil..."
        Start-Process -FilePath "powershell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -Command `"irm 'https://christitus.com/win' | iex`"" -Verb RunAs -Wait
    } else {
        irm "https://christitus.com/win" | iex
    }
}

# ------------------------------------------------------------------------------
# Main
# ------------------------------------------------------------------------------
Show-AppChoiceMenu
Install-WingetPackages
Setup-DotfilesLinks
Setup-PowerShellProfile
Setup-WindowsTerminalFont
Invoke-ChrisTitusWinUtil

Write-Host ""
Write-Info "Windows setup complete!"
Write-Host "  • PowerShell Profile: $PROFILE"
Write-Host "  • Starship Config:    $HOME\.config\starship.toml"
Write-Host "  • Neovim Config:      $env:LOCALAPPDATA\nvim"
Write-Host ""
Write-Host "Open a new Windows Terminal / PowerShell 7 tab to see your Starship prompt and tools!" -ForegroundColor Green
