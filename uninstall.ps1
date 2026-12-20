# irm https://vyron-official.github.io/Vyron-Public/uninstall.ps1 | iex
$ErrorActionPreference = 'Stop'
$root = Join-Path $env:LOCALAPPDATA 'Vyron'
if (Test-Path $root) { Remove-Item $root -Recurse -Force }
[Environment]::SetEnvironmentVariable('VYRON_STDLIB_ROOT', $null, 'User')
$env:VYRON_STDLIB_ROOT = $null
$keep = [Environment]::GetEnvironmentVariable('Path', 'User') -split ';' |
  Where-Object { $_ -notlike "$root\*" }
[Environment]::SetEnvironmentVariable('Path', ($keep -join ';'), 'User')
Write-Host "Vyron removed. Open a new terminal."
