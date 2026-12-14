<#
  Lucky Helper: installs Prowlarr for Lucky, with no admin rights needed.

  What it does:
    1. Stops if Prowlarr is already on this PC (Lucky finds that one by itself).
    2. Downloads the official portable Prowlarr for Windows from Prowlarr's own
       GitHub releases (github.com/Prowlarr/Prowlarr) and checks it against the
       SHA-256 checksum GitHub publishes for that file.
    3. Unpacks it to %LOCALAPPDATA%\Lucky-Helper\Prowlarr (data in ...\data).
    4. Starts it in the background and adds it to Windows start-up, so it runs
       whenever you sign in. Lucky then connects to it automatically.

  Prowlarr is free software (GPL-3.0) by the Prowlarr team. This script only
  downloads and starts it; it doesn't add any indexers. Add those yourself in
  Prowlarr (http://localhost:9696 -> Indexers).

  Options:
    -DryRun          Show what would happen; download and install nothing.
    -IgnoreExisting  Testing only: don't stop when Prowlarr is already installed.
    -InstallDir   Where to put it (default %LOCALAPPDATA%\Lucky-Helper).
#>
[CmdletBinding()]
param(
  [switch]$DryRun,
  # Testing only: carry on even when Prowlarr is already installed.
  [switch]$IgnoreExisting,
  [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Lucky-Helper')
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Much faster downloads in Windows PowerShell.
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Say([string]$text) { Write-Output "[Lucky Helper] $text" }

$appDir = Join-Path $InstallDir 'Prowlarr'
$dataDir = Join-Path $InstallDir 'data'
$startup = Join-Path ([Environment]::GetFolderPath('Startup')) 'Prowlarr (Lucky Helper).lnk'

# 1. Already installed? (the usual installer, or an earlier run of this script)
$existing = @(@(
  (Join-Path $env:ProgramData 'Prowlarr\config.xml'),
  (Join-Path $env:LOCALAPPDATA 'Prowlarr\config.xml'),
  (Join-Path $env:APPDATA 'Prowlarr\config.xml'),
  (Join-Path $dataDir 'config.xml')
) | Where-Object { Test-Path $_ })
if ($existing.Count -gt 0 -and -not $IgnoreExisting) {
  Say "Prowlarr is already installed ($($existing[0])). Lucky connects to it by itself."
  exit 0
}

# 2. The latest official release, and its checksum.
$arch = if ([Environment]::Is64BitOperatingSystem) { 'x64' } else { 'x86' }
Say "Looking up the latest Prowlarr release..."
$release = Invoke-RestMethod 'https://api.github.com/repos/Prowlarr/Prowlarr/releases/latest' -Headers @{ 'User-Agent' = 'Lucky-Helper' }
$asset = $release.assets | Where-Object { $_.name -like "*.windows-core-$arch.zip" } | Select-Object -First 1
if (-not $asset) { throw "No Windows ($arch) download in Prowlarr $($release.tag_name)." }
if (-not $asset.digest -or $asset.digest -notmatch '^sha256:([0-9a-f]{64})$') { throw 'GitHub did not publish a checksum for this download, so it is not installed.' }
$expected = $Matches[1]
Say ("Prowlarr {0}: {1} ({2:N0} MB)" -f $release.tag_name, $asset.name, ($asset.size / 1MB))

if ($DryRun) {
  Say "Dry run: would download $($asset.browser_download_url)"
  Say "Dry run: would check SHA-256 $expected"
  Say "Dry run: would unpack to $appDir (data in $dataDir), start it, and add $startup"
  exit 0
}

# 3. Download, check, unpack.
$zip = Join-Path ([IO.Path]::GetTempPath()) $asset.name
Say 'Downloading...'
Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
$actual = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
if ($actual -ne $expected) {
  Remove-Item $zip -Force
  throw "The download's checksum doesn't match ($actual). Nothing was installed."
}
Say 'Checksum OK. Unpacking...'
if (Test-Path $appDir) { Remove-Item $appDir -Recurse -Force }
New-Item -ItemType Directory -Force $appDir, $dataDir | Out-Null
$unpack = Join-Path ([IO.Path]::GetTempPath()) "lucky-helper-$([guid]::NewGuid())"
Expand-Archive $zip -DestinationPath $unpack -Force
$exe = Get-ChildItem $unpack -Recurse -Filter 'Prowlarr.exe' | Select-Object -First 1
if (-not $exe) { throw 'Prowlarr.exe was not in the download.' }
Get-ChildItem $exe.DirectoryName | Move-Item -Destination $appDir
Remove-Item $unpack -Recurse -Force
Remove-Item $zip -Force
$exePath = Join-Path $appDir 'Prowlarr.exe'

# 4. Start with Windows, and now.
$arguments = "/nobrowser /data=`"$dataDir`""
$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($startup)
$link.TargetPath = $exePath
$link.Arguments = $arguments
$link.WorkingDirectory = $appDir
$link.WindowStyle = 7   # Minimised.
$link.Description = 'Prowlarr, started for Lucky'
$link.Save()
Say 'Starting Prowlarr...'
Start-Process -FilePath $exePath -ArgumentList $arguments -WorkingDirectory $appDir -WindowStyle Hidden

# Prowlarr writes its settings (with its API key) on first start.
$config = Join-Path $dataDir 'config.xml'
for ($i = 0; $i -lt 60 -and -not ((Test-Path $config) -and (Select-String -Path $config -Pattern '<ApiKey>\w+</ApiKey>' -Quiet)); $i++) { Start-Sleep -Seconds 1 }
if (-not (Test-Path $config)) { throw 'Prowlarr was installed but did not start. Try starting it from the Start menu shortcut.' }
Say 'Done. Prowlarr is running at http://localhost:9696 . Add your indexers there; Lucky connects to it by itself.'
