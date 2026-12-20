# Vyron installer for Windows (PowerShell 5.1+).
#   irm https://vyron-official.github.io/Vyron-Public/install.ps1 | iex
$ErrorActionPreference = 'Stop'
$Repo = 'vyron-official/Vyron-Public'
$Base = 'https://vyron-official.github.io/Vyron-Public'

$version = $env:VYRON_VERSION
if (-not $version) { $version = (Invoke-RestMethod "$Base/latest.txt").Trim() }

$arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'windows-aarch64' } else { 'windows-x86_64' }
$file = "Vyron-$version-$arch.zip"
$url  = "https://github.com/$Repo/releases/download/v$version"

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("vyron-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
  Write-Host "Downloading Vyron $version for $arch..."
  Invoke-WebRequest "$url/$file" -OutFile "$tmp\$file"
  Invoke-WebRequest "$url/SHA256SUMS" -OutFile "$tmp\SHA256SUMS"
  $line = Get-Content "$tmp\SHA256SUMS" | Where-Object { $_ -match [regex]::Escape($file) } | Select-Object -First 1
  if (-not $line) { throw "No checksum listed for $file" }
  $want = ($line -split '\s+')[0].ToLower()
  $got = (Get-FileHash "$tmp\$file" -Algorithm SHA256).Hash.ToLower()
  if ($want -ne $got) { throw "Checksum mismatch for $file" }

  $dest = Join-Path $env:LOCALAPPDATA "Vyron\$version"
  if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
  New-Item -ItemType Directory -Path $dest -Force | Out-Null
  Expand-Archive "$tmp\$file" -DestinationPath "$tmp\x"
  $root = Get-ChildItem "$tmp\x" -Directory | Select-Object -First 1
  Copy-Item "$($root.FullName)\*" $dest -Recurse -Force

  $bin = Join-Path $dest 'bin'
  $path = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (($path -split ';') -notcontains $bin) {
    [Environment]::SetEnvironmentVariable('Path', "$bin;$path", 'User')
  }
  # Old overrides would point at a previous version.
  [Environment]::SetEnvironmentVariable('VYRON_STDLIB_ROOT', $null, 'User')
  $env:VYRON_STDLIB_ROOT = $null
  # Remove older versions from PATH so this one is used.
  $keep = [Environment]::GetEnvironmentVariable('Path', 'User') -split ';' |
    Where-Object { $_ -eq $bin -or $_ -notlike (Join-Path $env:LOCALAPPDATA 'Vyron\*') }
  [Environment]::SetEnvironmentVariable('Path', ($keep -join ';'), 'User')
  & (Join-Path $bin 'vyron.exe') doctor --fix
  if ($LASTEXITCODE -ne 0) { Write-Warning "Some optional native modules are unavailable." }
  Write-Host "Installed to $dest"
  Write-Host "Open a new terminal and run: vyron --version"
} finally {
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
