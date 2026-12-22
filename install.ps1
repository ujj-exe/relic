# Install relic on Windows: memory for AI agents.
#   irm https://github.com/ujj-exe/relic/releases/latest/download/install.ps1 | iex
# Env:
#   RELIC_VERSION       tag to install (default: latest release)
#   RELIC_INSTALL_DIR   where to put relic.exe (default: ~\.local\bin)
#   RELIC_NO_MODEL      set to skip the embedding model (639 MB)
#   RELIC_SETUP         yes or no: connect the agents found here without asking
& {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'  # the progress bar makes Windows PowerShell downloads very slow
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

  if (-not [Environment]::Is64BitOperatingSystem) { throw 'relic needs 64-bit Windows' }
  $name = 'relic-x86_64-pc-windows-gnu'  # Windows on ARM runs it too
  $base = 'https://github.com/ujj-exe/relic/releases'
  $from = if ($env:RELIC_VERSION) { "$base/download/$env:RELIC_VERSION" } else { "$base/latest/download" }
  $dir = if ($env:RELIC_INSTALL_DIR) { $env:RELIC_INSTALL_DIR } else { Join-Path $env:USERPROFILE '.local\bin' }
  $exe = Join-Path $dir 'relic.exe'

  $tmp = Join-Path ([IO.Path]::GetTempPath()) "relic-$([Guid]::NewGuid())"
  New-Item -ItemType Directory $tmp | Out-Null
  try {
    Write-Host "downloading $name.tar.gz"
    Invoke-WebRequest -UseBasicParsing "$from/$name.tar.gz" -OutFile "$tmp\$name.tar.gz"
    Invoke-WebRequest -UseBasicParsing "$from/$name.tar.gz.sha256" -OutFile "$tmp\sum"
    $want = ((Get-Content "$tmp\sum" -Raw) -split '\s+')[0]
    if ((Get-FileHash "$tmp\$name.tar.gz" -Algorithm SHA256).Hash -ne $want) { throw 'the download is damaged (checksum mismatch); run this again' }
    & "$env:SystemRoot\System32\tar.exe" -xzf "$tmp\$name.tar.gz" -C $tmp
    if ($LASTEXITCODE) { throw 'could not unpack the download' }
    New-Item -ItemType Directory -Force $dir | Out-Null
    # A relic that is running can be renamed but not replaced.
    Remove-Item "$exe.old-*" -Force -ErrorAction SilentlyContinue
    if (Test-Path $exe) { Move-Item $exe "$exe.old-$([Guid]::NewGuid())" }
    Copy-Item "$tmp\$name\relic.exe" $exe
  } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
  Write-Host "installed $exe"

  $path = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (($path -split ';') -notcontains $dir) {
    [Environment]::SetEnvironmentVariable('Path', (@($path, $dir) | Where-Object { $_ }) -join ';', 'User')
    Write-Host "added $dir to your PATH; open a new terminal to use relic"
  }
  if (($env:Path -split ';') -notcontains $dir) { $env:Path += ";$dir" }

  if (-not $env:RELIC_NO_MODEL) {
    & $exe embed --setup
    if ($LASTEXITCODE) { Write-Host 'model download failed; retry later with: relic embed --setup' }
  }

  $agents = @('claude', 'codex', 'cursor', 'opencode') | Where-Object { Get-Command $_ -ErrorAction SilentlyContinue }
  $answer = $env:RELIC_SETUP
  if ($agents -and -not $answer) {
    $answer = Read-Host "Connect relic to $($agents -join ', ')? It registers relic in each, and records sessions where supported. [Y/n]"
    if (-not $answer) { $answer = 'yes' }
  }
  if ($agents -and $answer -match '^y') {
    foreach ($a in $agents) {
      & $exe setup $a --hooks
      if ($LASTEXITCODE) { Write-Host "setup $a failed" }
    }
  } else { Write-Host 'connect it to your agent with: relic setup claude   (or codex, cursor, opencode)' }
}
