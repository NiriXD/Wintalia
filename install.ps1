#Requires -Version 5.1
$ErrorActionPreference = "Stop"

$Owner      = "NiriXD"
$Repo       = "Wintalia"
$Branch     = "main"
$Proto      = "https:/"
$HostWeb    = @("github", "com") -join "."
$HostApi    = @("api", "github", "com") -join "."
$ZipUrl     = @($Proto, $HostWeb, $Owner, $Repo, "archive/refs/heads/$Branch.zip") -join "/"
$ReleaseApi = @($Proto, $HostApi, "repos", $Owner, $Repo, "releases") -join "/"
$ReleaseWeb = @($Proto, $HostWeb, $Owner, $Repo, "releases") -join "/"

$TempRepoDir = $null
if ([string]::IsNullOrEmpty($PSScriptRoot)) {
    Write-Host "Downloading $Repo repository..." -ForegroundColor Cyan
    $TempRepoDir = Join-Path ([System.IO.Path]::GetTempPath()) "$Repo-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    $ZipPath = "$TempRepoDir.zip"
    Invoke-WebRequest -Uri $ZipUrl -OutFile $ZipPath -UseBasicParsing
    Expand-Archive -Path $ZipPath -DestinationPath $TempRepoDir -Force
    Remove-Item -LiteralPath $ZipPath -Force
    $RepoRoot = Join-Path $TempRepoDir "$Repo-$Branch"
} else {
    $RepoRoot = $PSScriptRoot
}

$UserHome  = [Environment]::GetFolderPath("UserProfile")
$AppData   = [Environment]::GetFolderPath("ApplicationData")
$BackupDir = Join-Path $UserHome ".rice-backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"

function Ask-YesNo([string]$Prompt, [bool]$Default = $true) {
    $hint = if ($Default) { "[Y/n]" } else { "[y/N]" }
    $res = Read-Host "$Prompt $hint"
    if ([string]::IsNullOrWhiteSpace($res)) { return $Default }
    return $res.Trim().ToLower() -in @("y", "yes")
}

function Copy-Config([string]$Src, [string]$Dst, [string]$Label) {
    if (-not (Test-Path -LiteralPath $Src)) {
        Write-Host "  Skipped: '$Label' folder not found." -ForegroundColor DarkYellow
        return
    }
    if (Test-Path -LiteralPath $Dst) {
        New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
        Copy-Item -LiteralPath $Dst -Destination (Join-Path $BackupDir (Split-Path $Dst -Leaf)) -Recurse -Force
    }
    New-Item -ItemType Directory -Path $Dst -Force | Out-Null
    Copy-Item -Path (Join-Path $Src "*") -Destination $Dst -Recurse -Force
    Write-Host "  Deployed $Label to $Dst" -ForegroundColor Green
}

try {
    Clear-Host
    Write-Host "=== WINTALIA INSTALLER (PS $($PSVersionTable.PSVersion)) ===" -ForegroundColor Cyan
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw "winget is not installed." }

    $DoApps  = Ask-YesNo "1. Install YASB, GlazeWM, and Flow Launcher via winget?" $true
    $DoYasb  = Ask-YesNo "2. Deploy YASB config (~/.config/yasb)?" $true
    $DoGlaze = Ask-YesNo "3. Deploy GlazeWM config (~/.glzr/glazewm)?" $true
    $DoFlow  = Ask-YesNo "4. Deploy Flow Launcher config (%APPDATA%/FlowLauncher)?" $true
    $DoWall  = Ask-YesNo "5. Apply repository wallpaper?" $true
    $DoStart = Ask-YesNo "6. Enable autostart for YASB and GlazeWM?" $true
    $DoTheme = Ask-YesNo "7. Download Catppuccin theme from Releases to Desktop?" $false

    if ($DoApps) {
        foreach ($Id in @("AmN.yasb", "glzr-io.glazewm", "Flow-Launcher.Flow-Launcher")) {
            Write-Host "  Installing $Id..." -ForegroundColor Cyan
            & winget install --id $Id -e --silent --accept-package-agreements --accept-source-agreements
        }
        $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
    }

    if ($DoYasb)  { Copy-Config (Join-Path $RepoRoot "yasb") (Join-Path $UserHome ".config\yasb") "YASB" }
    if ($DoGlaze) { Copy-Config (Join-Path $RepoRoot "glazewm") (Join-Path $UserHome ".glzr\glazewm") "GlazeWM" }
    if ($DoFlow)  { Copy-Config (Join-Path $RepoRoot "flow-launcher") (Join-Path $AppData "FlowLauncher") "Flow Launcher" }

    if ($DoWall) {
        $WallDir = if (Test-Path -LiteralPath (Join-Path $RepoRoot "wallpapers")) { Join-Path $RepoRoot "wallpapers" } else { Join-Path $RepoRoot "wallpaper" }
        $Wall = Get-ChildItem -LiteralPath $WallDir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in @(".png", ".jpg", ".jpeg", ".bmp") } | Select-Object -First 1
        if ($Wall) {
            if (-not ("Win32.Wall" -as [type])) {
                Add-Type -Namespace Win32 -Name Wall -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Auto)]public static extern int SystemParametersInfo(int a,int b,string c,int d);'
            }
            [Win32.Wall]::SystemParametersInfo(20, 0, $Wall.FullName, 3) | Out-Null
            Write-Host "  Applied wallpaper: $($Wall.Name)" -ForegroundColor Green
        }
    }

    if ($DoStart) {
        if (Get-Command yasbc -ErrorAction SilentlyContinue) { & yasbc enable-autostart }
        $Exe = @("ProgramFiles", "LocalApplicationData") | ForEach-Object { Join-Path ([Environment]::GetFolderPath($_)) "Programs\glzr.io\GlazeWM\glazewm.exe"; Join-Path ([Environment]::GetFolderPath($_)) "glzr.io\GlazeWM\glazewm.exe" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if ($Exe) {
            $Sc = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath("Startup")) "GlazeWM.lnk"))
            $Sc.TargetPath = $Exe; $Sc.Save()
            Write-Host "  Added GlazeWM to Startup." -ForegroundColor Green
        }
    }

    if ($DoTheme) {
        $Latest = Invoke-RestMethod -Uri $ReleaseApi -Headers @{ "User-Agent" = "Wintalia" } | Select-Object -First 1
        $Asset  = if ($Latest) { $Latest.assets | Select-Object -First 1 } else { $null }
        if ($Asset) {
            $Out = Join-Path ([Environment]::GetFolderPath("Desktop")) $Asset.name
            Invoke-WebRequest -Uri $Asset.browser_download_url -OutFile $Out -UseBasicParsing
            Write-Host "  Downloaded $($Asset.name) to Desktop." -ForegroundColor Green
        } else {
            Write-Host "  No release asset found. Check $ReleaseWeb" -ForegroundColor DarkYellow
        }
    }

    Write-Host "`nDone! Launch YASB, GlazeWM, and Flow Launcher to see your rice." -ForegroundColor Cyan
}
finally {
    if ($TempRepoDir -and (Test-Path -LiteralPath $TempRepoDir)) {
        Remove-Item -LiteralPath $TempRepoDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
