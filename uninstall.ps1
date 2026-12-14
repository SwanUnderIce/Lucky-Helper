<#
  Lucky Helper: removes the Prowlarr that install.ps1 set up (stops it, takes
  it out of Windows start-up, deletes %LOCALAPPDATA%\Lucky-Helper).
  -KeepData keeps Prowlarr's settings and indexers.
#>
[CmdletBinding()]
param(
  [switch]$KeepData,
  [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Lucky-Helper')
)
$ErrorActionPreference = 'Stop'
$appDir = Join-Path $InstallDir 'Prowlarr'
Get-Process Prowlarr -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$appDir*" } | Stop-Process -Force
Start-Sleep -Seconds 2
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'Prowlarr (Lucky Helper).lnk') -Force -ErrorAction SilentlyContinue
if (Test-Path $appDir) { Remove-Item $appDir -Recurse -Force }
if (-not $KeepData -and (Test-Path $InstallDir)) { Remove-Item $InstallDir -Recurse -Force }
Write-Output '[Lucky Helper] Removed.'
