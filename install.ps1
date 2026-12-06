#Requires -Version 5.1
<#
.SYNOPSIS
    Complete cross-version interactive installer for Wintalia (PowerShell 5.1 & 7+).
    Works both locally and remotely via: irm https://githubusercontent.com | iex
#>

$ErrorActionPreference = "Stop"

# --- Remote vs. Local Repo Resolution ---
$TempRepoDir = $null
if ([string]::IsNullOrEmpty($PSScriptRoot)) {
    Write-Host "Downloading Wintalia repository..." -ForegroundColor Cyan
    $TempRepoDir = Join-Path ([System.IO.Path]::GetTempPath()) "Wintalia-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    $ZipPath = "$TempRepoDir.zip"
    Invoke-WebRequest -Uri "https://github.com" -OutFile $ZipPath -UseBasicParsing
    Expand-Archive -Path $ZipPath -DestinationPath $TempRepoDir -Force
    Remove-Item -LiteralPath $ZipPath -Force
    $RepoRoot = Join-Path $TempRepoDir "Wintalia-main"
} else {
    $RepoRoot = $PSScriptRoot
}

$UserHome  = [Environment]::GetFolderPath("UserProfile")
$AppData   = [Environment]::GetFolderPath("ApplicationData")
$BackupDir = Join-Path $UserHome ".rice-backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"

function Write-Banner {
    Clear-Host
    Write-Host "==============================================" -ForegroundColor Magenta
    Write-Host "           WINTALIA RICE INSTALLER            " -ForegroundColor Cyan
    Write-Host "   YASB | GlazeWM | Flow Launcher | Wallpaper " -ForegroundColor DarkGray
    Write-Host "==============================================" -ForegroundColor Magenta
    Write-Host "Running on PowerShell $($PSVersionTable.PSVersion)" -ForegroundColor DarkGray
    Write-Host ""
}

function Ask-YesNo {
    param([string]$Prompt, [bool]$Default = $true)
    $hint = if ($Default) { "[Y/n]" } else { "[y/N]" }
    $response = Read-Host "$Prompt $hint"
    if ([string]::IsNullOrWhiteSpace($response)) { return $Default }
    return $response.Trim().ToLower() -in @("y", "yes")
}

function Refresh-SessionPath {
    $MachinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $UserPath    = [Environment]::GetEnvironmentVariable("Path", "User")
    $env:Path    = "$MachinePath;$UserPath"
}

function Backup-Path {
    param([string]$TargetPath)
    if (Test-Path -LiteralPath $TargetPath) {
        if (-not (Test-Path -LiteralPath $BackupDir)) {
            New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
        }
        $leaf = Split-Path $TargetPath -Leaf
        Copy-Item -LiteralPath $TargetPath -Destination (Join-Path $BackupDir $leaf) -Recurse -Force
        Write-Host "  [Backup] Saved existing $leaf to $BackupDir" -ForegroundColor Yellow
    }
}

function Install-WingetApp {
    param([string]$Name, [string]$Id)
    Write-Host "  Installing $Name ($Id)..." -ForegroundColor Cyan
    & winget install --id $Id -e --silent --accept-package-agreements --accept-source-agreements
}

function Set-DesktopWallpaper {
    param([string]$ImagePath)
    $ResolvedPath = (Resolve-Path -LiteralPath $ImagePath).Path
    if (-not ("Win32.Wallpaper" -as [type])) {
        Add-Type -Namespace Win32 -Name Wallpaper -MemberDefinition @"
[DllImport("user32.dll", CharSet = CharSet.Auto)]
public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
"@
    }
    [Win32.Wallpaper]::SystemParametersInfo(20, 0, $ResolvedPath, 3) | Out-Null
}

try {
    # --- Interactive Menu ---
    Write-Banner

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "Error: winget is not installed. Please install 'App Installer' from the Microsoft Store first." -ForegroundColor Red
        exit 1
    }

    Write-Host "Select components to install and configure:" -ForegroundColor White
    $InstallApps     = Ask-YesNo "1. Install packages via winget (YASB, GlazeWM, Flow Launcher)?" $true
    $DeployYasb      = Ask-YesNo "2. Deploy YASB configuration (~/.config/yasb)?" $true
    $DeployGlazeWM   = Ask-YesNo "3. Deploy GlazeWM configuration (~/.glzr/glazewm)?" $true
    $DeployFlow      = Ask-YesNo "4. Deploy Flow Launcher themes/settings (%APPDATA%/FlowLauncher)?" $true
    $ApplyWallpaper  = Ask-YesNo "5. Apply repository wallpaper?" $true
    $EnableAutostart = Ask-YesNo "6. Enable autostart for YASB and GlazeWM?" $true

    Write-Host ""
    Write-Host "Starting installation..." -ForegroundColor Green
    Write-Host ""

    # 1. Install Packages
    if ($InstallApps) {
        Write-Host "[1/6] Installing applications..." -ForegroundColor Magenta
        Install-WingetApp -Name "YASB" -Id "AmN.yasb"
        Install-WingetApp -Name "GlazeWM" -Id "glzr-io.glazewm"
        Install-WingetApp -Name "Flow Launcher" -Id "Flow-Launcher.Flow-Launcher"
        Refresh-SessionPath
    }

    # 2. YASB Config
    if ($DeployYasb) {
        Write-Host "[2/6] Configuring YASB..." -ForegroundColor Magenta
        $YasbSrc = Join-Path $RepoRoot "yasb"
        $YasbDst = Join-Path $UserHome ".config\yasb"
        if (Test-Path -LiteralPath $YasbSrc) {
            Backup-Path $YasbDst
            New-Item -ItemType Directory -Path $YasbDst -Force | Out-Null
            Copy-Item -Path (Join-Path $YasbSrc "*") -Destination $YasbDst -Recurse -Force
            Write-Host "  Copied YASB config to $YasbDst" -ForegroundColor Green
        } else {
            Write-Host "  Skipped: 'yasb' folder not found in repo." -ForegroundColor DarkYellow
        }
    }

    # 3. GlazeWM Config
    if ($DeployGlazeWM) {
        Write-Host "[3/6] Configuring GlazeWM..." -ForegroundColor Magenta
        $GlazeSrc = Join-Path $RepoRoot "glazewm"
        $GlazeDst = Join-Path $UserHome ".glzr\glazewm"
        if (Test-Path -LiteralPath $GlazeSrc) {
            Backup-Path $GlazeDst
            New-Item -ItemType Directory -Path $GlazeDst -Force | Out-Null
            Copy-Item -Path (Join-Path $GlazeSrc "*") -Destination $GlazeDst -Recurse -Force
            Write-Host "  Copied GlazeWM config to $GlazeDst" -ForegroundColor Green
        } else {
            Write-Host "  Skipped: 'glazewm' folder not found in repo." -ForegroundColor DarkYellow
        }
    }

    # 4. Flow Launcher Config
    if ($DeployFlow) {
        Write-Host "[4/6] Configuring Flow Launcher..." -ForegroundColor Magenta
        $FlowSrc = Join-Path $RepoRoot "flow-launcher"
        $FlowDst = Join-Path $AppData "FlowLauncher"
        if (Test-Path -LiteralPath $FlowSrc) {
            Backup-Path $FlowDst
            New-Item -ItemType Directory -Path $FlowDst -Force | Out-Null
            Copy-Item -Path (Join-Path $FlowSrc "*") -Destination $FlowDst -Recurse -Force
            Write-Host "  Copied Flow Launcher files to $FlowDst" -ForegroundColor Green
        } else {
            Write-Host "  Skipped: 'flow-launcher' folder not found in repo." -ForegroundColor DarkYellow
        }
    }

    # 5. Wallpaper
    if ($ApplyWallpaper) {
        Write-Host "[5/6] Setting wallpaper..." -ForegroundColor Magenta
        $WallDir = Join-Path $RepoRoot "wallpaper"
        if (Test-Path -LiteralPath $WallDir) {
            $WallFile = Get-ChildItem -LiteralPath $WallDir -Recurse -File |
                Where-Object { $_.Extension -in @(".png", ".jpg", ".jpeg", ".bmp") } |
                Select-Object -First 1
            if ($WallFile) {
                Set-DesktopWallpaper -ImagePath $WallFile.FullName
                Write-Host "  Applied wallpaper: $($WallFile.Name)" -ForegroundColor Green
            } else {
                Write-Host "  Skipped: No image found in 'wallpaper' folder." -ForegroundColor DarkYellow
            }
        } else {
            Write-Host "  Skipped: 'wallpaper' folder not found in repo." -ForegroundColor DarkYellow
        }
    }

    # 6. Autostart
    if ($EnableAutostart) {
        Write-Host "[6/6] Enabling autostart..." -ForegroundColor Magenta
        Refresh-SessionPath
        if (Get-Command yasbc -ErrorAction SilentlyContinue) {
            & yasbc enable-autostart
            Write-Host "  Enabled YASB autostart." -ForegroundColor Green
        }
        $StartupFolder = [Environment]::GetFolderPath("Startup")
        $GlazePaths = @(
            (Join-Path ([Environment]::GetFolderPath("ProgramFiles")) "glzr.io\GlazeWM\glazewm.exe"),
            (Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "Programs\glzr.io\GlazeWM\glazewm.exe")
        )
        $GlazeExe = $GlazePaths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if ($GlazeExe) {
            $WshShell = New-Object -ComObject WScript.Shell
            $Shortcut = $WshShell.CreateShortcut((Join-Path $StartupFolder "GlazeWM.lnk"))
            $Shortcut.TargetPath = $GlazeExe
            $Shortcut.Save()
            Write-Host "  Added GlazeWM shortcut to Startup folder." -ForegroundColor Green
        }
    }

    Write-Host ""
    Write-Host "Done! Restart or launch YASB, GlazeWM, and Flow Launcher to see your rice." -ForegroundColor Cyan
}
finally {
    if ($TempRepoDir -and (Test-Path -LiteralPath $TempRepoDir)) {
        Remove-Item -LiteralPath $TempRepoDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
