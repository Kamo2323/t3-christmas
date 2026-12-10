# T3 Code Christmas Edition installer for Windows (PowerShell 5.1+)
# Background auto-updates are OFF by default (opt-in only).
#
# Standard install (auto-update OFF):
#   irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1 | iex
# Non-interactive install (for AI agents, auto-update OFF):
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1))) -NoAutoUpdate
# Opt-in background auto-updates (checks manifest.json every 6 hours + logon):
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1))) -AutoUpdate
# Uninstall:
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Kamo2323/t3-christmas/main/install.ps1))) -Uninstall

param(
  [string]$InstallDir = (Join-Path $HOME ".t3-christmas"),
  [string]$ThemeDir = (Join-Path $HOME ".t3\userdata\themes"),
  [string]$Repo = "Kamo2323/t3-christmas",
  [string]$Branch = "main",
  [switch]$AutoUpdate,
  [switch]$NoAutoUpdate,
  [switch]$WithTheme,
  [switch]$CheckOnly,
  [switch]$Uninstall,
  [string]$LocalZip = "",
  [string]$LocalTheme = ""
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$TaskName = "T3ChristmasAutoUpdate"
$DistDir = Join-Path $InstallDir "dist"
$VersionFile = Join-Path $InstallDir "version.json"
$SelfScriptPath = Join-Path $InstallDir "install.ps1"

function Write-Info([string]$Message) {
  if (-not $CheckOnly) {
    Write-Host $Message
  }
}

if ($Uninstall) {
  try {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue | Out-Null
  } catch {
    # Ignore if ScheduledTasks module or task is unavailable.
  }
  if (Test-Path $InstallDir) {
    Remove-Item -LiteralPath $InstallDir -Recurse -Force
  }
  $themeFile = Join-Path $ThemeDir "t3-christmas-dark.json"
  if (Test-Path $themeFile) {
    Remove-Item -LiteralPath $themeFile -Force
  }
  Write-Host "Removed T3 Code Christmas Edition files and any scheduled auto-updater."
  Write-Host "In T3 Code, click View > Restore Bundled Frontend to return to the stock build."
  exit 0
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$manifestUrl = "https://raw.githubusercontent.com/$Repo/$Branch/manifest.json"
$remoteScriptUrl = "https://raw.githubusercontent.com/$Repo/$Branch/install.ps1"
$manifest = $null
$targetVersion = "local"
$zipUrl = ""
$themeUrl = ""

if ([string]::IsNullOrWhiteSpace($LocalZip)) {
  $manifest = Invoke-RestMethod -Uri $manifestUrl -Headers @{ "Cache-Control" = "no-cache" }
  $targetVersion = [string]$manifest.version
  $zipUrl = [string]$manifest.zipUrl
  $themeUrl = [string]$manifest.themeUrl

  if ($CheckOnly -and (Test-Path $VersionFile)) {
    try {
      $installed = Get-Content -LiteralPath $VersionFile -Raw | ConvertFrom-Json
      if ([string]$installed.version -eq $targetVersion -and (Test-Path (Join-Path $DistDir "index.html"))) {
        exit 0
      }
    } catch {
      # Proceed with repair install if version.json is malformed.
    }
  }
} else {
  $targetVersion = "local-test"
}

New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
New-Item -ItemType Directory -Path $DistDir -Force | Out-Null

$stamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$tempZip = Join-Path $InstallDir ("payload-$stamp.zip")
$stagingDir = Join-Path $InstallDir ("staging-$stamp")
$enableAutoUpdate = [bool]$AutoUpdate

try {
  if (-not [string]::IsNullOrWhiteSpace($LocalZip)) {
    Copy-Item -LiteralPath $LocalZip -Destination $tempZip -Force
  } else {
    Write-Info "Downloading T3 Code Christmas Edition v$targetVersion..."
    Invoke-WebRequest -Uri $zipUrl -OutFile $tempZip -UseBasicParsing
  }

  New-Item -ItemType Directory -Path $stagingDir -Force | Out-Null
  Expand-Archive -LiteralPath $tempZip -DestinationPath $stagingDir -Force

  $sourceRoot = $stagingDir
  if (-not (Test-Path (Join-Path $sourceRoot "index.html"))) {
    $nestedDist = Join-Path $stagingDir "dist"
    if (Test-Path (Join-Path $nestedDist "index.html")) {
      $sourceRoot = $nestedDist
    } else {
      throw "Archive did not contain index.html."
    }
  }

  # Copy new assets first so T3 Code's index.html watcher never reloads mid-copy.
  $stagedItems = Get-ChildItem -LiteralPath $sourceRoot -Force | Where-Object { $_.Name -ne "index.html" }
  foreach ($item in $stagedItems) {
    $destPath = Join-Path $DistDir $item.Name
    if ($item.PSIsContainer) {
      New-Item -ItemType Directory -Path $destPath -Force | Out-Null
      if (Get-ChildItem -LiteralPath $item.FullName -Force) {
        Copy-Item -Path (Join-Path $item.FullName "*") -Destination $destPath -Recurse -Force
      }
    } else {
      Copy-Item -LiteralPath $item.FullName -Destination $destPath -Force
    }
  }

  # Replace index.html last to trigger a single clean hot-reload in Electron.
  $stagedIndex = Join-Path $sourceRoot "index.html"
  $targetIndex = Join-Path $DistDir "index.html"
  Copy-Item -LiteralPath $stagedIndex -Destination $targetIndex -Force

  # Prune stale hashed files under assets/ no longer part of this release.
  $stagedAssetsDir = Join-Path $sourceRoot "assets"
  $destAssetsDir = Join-Path $DistDir "assets"
  if ((Test-Path $stagedAssetsDir) -and (Test-Path $destAssetsDir)) {
    $keepNames = @{}
    Get-ChildItem -LiteralPath $stagedAssetsDir -File | ForEach-Object { $keepNames[$_.Name] = $true }
    Get-ChildItem -LiteralPath $destAssetsDir -File | ForEach-Object {
      if (-not $keepNames.ContainsKey($_.Name)) {
        Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
      }
    }
  }

  # Only install standalone theme JSON if explicitly requested (-WithTheme or -LocalTheme).
  if ($WithTheme -or (-not [string]::IsNullOrWhiteSpace($LocalTheme))) {
    New-Item -ItemType Directory -Path $ThemeDir -Force | Out-Null
    $tmpTheme = Join-Path $ThemeDir ".t3-christmas-dark.json.tmp"
    $finalTheme = Join-Path $ThemeDir "t3-christmas-dark.json"
    if (-not [string]::IsNullOrWhiteSpace($LocalTheme)) {
      Copy-Item -LiteralPath $LocalTheme -Destination $tmpTheme -Force
    } elseif (-not [string]::IsNullOrWhiteSpace($themeUrl)) {
      Invoke-WebRequest -Uri $themeUrl -OutFile $tmpTheme -UseBasicParsing
    }
    if (Test-Path $tmpTheme) {
      Move-Item -LiteralPath $tmpTheme -Destination $finalTheme -Force
    }
  }

  $meta = [ordered]@{
    version   = $targetVersion
    updatedAt = [DateTime]::UtcNow.ToString("o")
    distPath  = $DistDir
  }
  $meta | ConvertTo-Json | Set-Content -LiteralPath $VersionFile -Encoding UTF8

  # Ask once when running interactively in a terminal (default: No).
  $canPrompt = (-not $CheckOnly) -and (-not $AutoUpdate) -and (-not $NoAutoUpdate) -and [Environment]::UserInteractive
  if ($canPrompt) {
    try {
      if (-not [Console]::IsInputRedirected) {
        $reply = Read-Host "Enable optional background auto-updates every 6 hours? [y/N]"
        if ($reply -match '^(y|yes)$') {
          $enableAutoUpdate = $true
        }
      }
    } catch {
      # Non-interactive host; keep auto-update OFF.
    }
  }

  if ($enableAutoUpdate) {
    if ($PSCommandPath -and (Test-Path $PSCommandPath)) {
      Copy-Item -LiteralPath $PSCommandPath -Destination $SelfScriptPath -Force
    } elseif ([string]::IsNullOrWhiteSpace($LocalZip)) {
      Invoke-WebRequest -Uri $remoteScriptUrl -OutFile $SelfScriptPath -UseBasicParsing
    }

    if (Test-Path $SelfScriptPath) {
      $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$SelfScriptPath`" -CheckOnly -InstallDir `"$InstallDir`" -ThemeDir `"$ThemeDir`" -Repo `"$Repo`" -Branch `"$Branch`""
      $triggerLogon = New-ScheduledTaskTrigger -AtLogOn
      $triggerRepeat = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(10) -RepetitionInterval (New-TimeSpan -Hours 6)
      $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
      Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger @($triggerLogon, $triggerRepeat) -Settings $settings -Description "Optional background updater for T3 Code Christmas Edition." -Force | Out-Null
      Write-Info "Background auto-updates enabled (checks manifest.json every 6 hours and on logon)."
    }
  }
} finally {
  if (Test-Path $tempZip) { Remove-Item -LiteralPath $tempZip -Force -ErrorAction SilentlyContinue }
  if (Test-Path $stagingDir) { Remove-Item -LiteralPath $stagingDir -Recurse -Force -ErrorAction SilentlyContinue }
}

if (-not $CheckOnly) {
  try {
    Set-Clipboard -Value $DistDir
    $clipboardNote = " (copied to your clipboard)"
  } catch {
    $clipboardNote = ""
  }

  Write-Host ""
  Write-Host "T3 Code Christmas Edition v$targetVersion installed."
  Write-Host ""
  Write-Host "1. In T3 Code Desktop, open View > Use Custom Frontend... (tap Alt to show the menu)."
  Write-Host "2. Paste this path${clipboardNote} and click Trust and Use:"
  Write-Host "   $DistDir"
  Write-Host ""
  Write-Host "Use the stock T3 Code dark theme (use one mode at a time)."
  if (-not $enableAutoUpdate) {
    Write-Host "Background auto-updates are OFF. Re-run this command anytime to update, or pass -AutoUpdate to opt in."
  }
}
