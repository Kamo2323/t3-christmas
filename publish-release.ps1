# One-command release publisher for Maximilian (updates manifest, theme, and GitHub Release)
# Usage:
#   .\publish-release.ps1 -Version "1.1.0" -Notes "Initial Christmas Edition release"

param(
  [Parameter(Mandatory = $true)]
  [string]$Version,
  [string]$Notes = "Christmas Edition update.",
  [string]$WorktreeDir = "C:\Users\maxha\code\t3code-wt\christmas-edition",
  [string]$ScratchDir = "C:\Users\maxha\.t3\scratch\2026-12-10-https-x-com-jullerino-status-2f5bf303",
  [string]$ReleaseRepoDir = "",
  [string]$Repo = "Kamo2323/t3-christmas",
  [switch]$DryRun
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($ReleaseRepoDir)) {
  $ReleaseRepoDir = $PSScriptRoot
}

$env:PATH = "$env:LOCALAPPDATA\vite-plus\bin;$env:PATH"

Write-Host "1. Updating CHRISTMAS_EDITION_VERSION to $Version in christmasStore.ts..."
$storePath = Join-Path $WorktreeDir "apps\web\src\christmas\christmasStore.ts"
$storeContent = Get-Content -LiteralPath $storePath -Raw
$updatedStore = [regex]::Replace(
  $storeContent,
  'export const CHRISTMAS_EDITION_VERSION = "[^"]+";',
  "export const CHRISTMAS_EDITION_VERSION = `"$Version`";"
)
Set-Content -LiteralPath $storePath -Value $updatedStore -NoNewline -Encoding UTF8

Write-Host "2. Building production apps/web/dist..."
Push-Location (Join-Path $WorktreeDir "apps\web")
try {
  vp build
  if ($LASTEXITCODE -ne 0) { throw "vp build failed with exit code $LASTEXITCODE" }
} finally {
  Pop-Location
}

Write-Host "3. Packaging t3-christmas-frontend-dist.zip (POSIX forward-slash paths, excluding source maps)..."
$distDir = Join-Path $WorktreeDir "apps\web\dist"
$zipPath = Join-Path $ReleaseRepoDir "t3-christmas-frontend-dist.zip"

if (Test-Path $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zipStream = [System.IO.File]::Create($zipPath)
try {
  $archive = New-Object System.IO.Compression.ZipArchive($zipStream, [System.IO.Compression.ZipArchiveMode]::Create)
  try {
    $distRoot = (Resolve-Path $distDir).Path.TrimEnd("\", "/")
    Get-ChildItem -LiteralPath $distRoot -Recurse -File | Where-Object { $_.Extension -ne ".map" } | ForEach-Object {
      $rel = $_.FullName.Substring($distRoot.Length + 1).Replace("\", "/")
      [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, $rel, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
  } finally {
    $archive.Dispose()
  }
} finally {
  $zipStream.Dispose()
}

Write-Host "4. Copying fresh t3-christmas-dark.json and updating manifest.json..."
$themeSrc = Join-Path $ScratchDir "t3-christmas-dark.json"
$themeDst = Join-Path $ReleaseRepoDir "t3-christmas-dark.json"
if (Test-Path $themeSrc) {
  Copy-Item -LiteralPath $themeSrc -Destination $themeDst -Force
}

$pkgJson = Get-Content -LiteralPath (Join-Path $WorktreeDir "apps\desktop\package.json") -Raw | ConvertFrom-Json
$manifest = [ordered]@{
  version     = $Version
  t3Version   = [string]$pkgJson.version
  publishedAt = [DateTime]::UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ")
  zipUrl      = "https://github.com/$Repo/releases/latest/download/t3-christmas-frontend-dist.zip"
  themeUrl    = "https://raw.githubusercontent.com/$Repo/main/t3-christmas-dark.json"
  notes       = $Notes
}
$manifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $ReleaseRepoDir "manifest.json") -Encoding UTF8

if ($DryRun) {
  Write-Host "DryRun complete. Zip built at: $zipPath"
  exit 0
}

Write-Host "5. Pushing manifest and publishing GitHub release v$Version..."
Push-Location $ReleaseRepoDir
try {
  git add manifest.json t3-christmas-dark.json install.ps1 install.sh index.html README.md AGENTS.md LICENSE docs
  git commit -m "release: v$Version"
  git push origin main
  gh release create "v$Version" $zipPath --repo $Repo --title "T3 Code Christmas Edition v$Version" --notes $Notes
} finally {
  Pop-Location
}

Write-Host "Done! Users with auto-update enabled will pull v$Version automatically and T3 Code will hot-reload."
