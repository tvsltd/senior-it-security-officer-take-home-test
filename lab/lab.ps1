# Tessaro Pay practice lab. Usage: .\lab.ps1 start | stop | reset | shell | get | status | handback | delete
param([string]$Command = "")
Set-Location $PSScriptRoot
$servers = "secpc","waz01","indexer","dashboard","gateway","storage","web01","db01","fs01","vpn01","dc01"
$images = $servers | ForEach-Object { "tessaro/$_" }
$log = Join-Path ([IO.Path]::GetTempPath()) "tessaro-lab.log"
$script:step = ""
function DC { docker compose -f compose.yaml @args }
function Need-Docker { docker info *> $null; if ($LASTEXITCODE -ne 0) { Write-Host "Docker is not running. Start Docker Desktop and try again."; exit 1 } }
function Say($text) { Write-Host "[$(Get-Date -Format HH:mm:ss)] $text" }
function Read-Log($path) { # the file is still being written, so open it shared
  if (-not (Test-Path -LiteralPath $path)) { return }
  $f = [IO.File]::Open($path, "Open", "Read", "ReadWrite"); $r = New-Object IO.StreamReader($f)
  try { $r.ReadToEnd() -split "\r?\n" } finally { $r.Dispose() }
}
function Get-BuildProgress {
  $n = 0; $got = @{}; $size = @{}; $unit = @{ B = 0.000001; kB = 0.001; MB = 1; GB = 1000 }
  $num = { param($t) [double]::Parse($t, [Globalization.CultureInfo]::InvariantCulture) }
  foreach ($l in @(Read-Log "$log.err") + @(Read-Log "$log.out")) {
    if ($l -match '^#\d+ (DONE|CACHED)') { $n++ }
    elseif ($l -match '^#\d+ (sha256:\w+) ([\d.]+)([kMG]?B) / ([\d.]+)([kMG]?B)') {
      $got[$Matches[1]] = (& $num $Matches[2]) * $unit[$Matches[3]]; $size[$Matches[1]] = (& $num $Matches[4]) * $unit[$Matches[5]]
    }
  }
  $a = ($got.Values | Measure-Object -Sum).Sum; $b = ($size.Values | Measure-Object -Sum).Sum
  $text = "Build steps finished: $n."
  if ($b -ge 1) { $text += " Downloaded $([math]::Floor($a)) MB of $([math]::Floor($b)) MB found so far." }
  $text
}
function Get-StartProgress {
  $ready = @(DC ps -a --format "{{.Service}} {{.State}} {{.Health}}" | ForEach-Object { $name, $state, $health = $_.Trim() -split "\s+"; if ($health -eq "healthy" -or ($state -eq "running" -and -not $health)) { $name } })
  $waiting = @($servers | Where-Object { $ready -notcontains $_ })
  $text = "Ready: $($servers.Count - $waiting.Count) of $($servers.Count)."
  if ($waiting.Count) { $text += " Waiting for: $($waiting -join ' ')" }
  $text
}
# Runs docker with its output in the log, and reports every 15 seconds until it ends. Returns true if it worked.
function Run-Step([scriptblock]$Progress, [string]$Arguments) {
  Remove-Item -LiteralPath "$log.out", "$log.err" -Force -ErrorAction SilentlyContinue
  $watch = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process docker -ArgumentList $Arguments -WorkingDirectory $PSScriptRoot -NoNewWindow -PassThru -RedirectStandardOutput "$log.out" -RedirectStandardError "$log.err"
  $null = $p.Handle # without this, Windows PowerShell does not record the exit code
  while (-not $p.WaitForExit(15000)) { Say ("  still working, {0}m {1}s so far. {2}" -f [math]::Floor($watch.Elapsed.TotalMinutes), $watch.Elapsed.Seconds, (& $Progress)) }
  $p.WaitForExit()
  Add-Content -LiteralPath $log -Value (@("", "===== docker $Arguments") + @(Read-Log "$log.out") + @(Read-Log "$log.err"))
  Remove-Item -LiteralPath "$log.out", "$log.err" -Force -ErrorAction SilentlyContinue
  if ($p.ExitCode -ne 0) { return $false }
  Say ("  done in {0}m {1}s" -f [math]::Floor($watch.Elapsed.TotalMinutes), $watch.Elapsed.Seconds)
  return $true
}
function Stop-Failed($text) { Write-Host "`nLast lines of the log:"; Get-Content -LiteralPath $log -Tail 20 | Out-Host; Write-Host "`n$text`nFull log: $log"; exit 1 }
function Build-Lab {
  docker image inspect @images *> $null
  if ($LASTEXITCODE -eq 0) { return }
  $stop = "The build stopped. Check your internet connection and run the same command again; it carries on where it stopped."
  Write-Host "First start: downloading and building the lab. This happens once and can take 10 to 30 minutes."
  Write-Host "You will see a progress line every 15 seconds. Some steps are large downloads, so the step count can stay the same for several minutes while the download count goes up."
  Write-Host "Full log (updated after each step): $log"
  Say "Step 1 of 4: building the base system"
  if (-not (Run-Step ${function:Get-BuildProgress} "build --progress=plain -t tessaro/base images/base")) { Stop-Failed $stop }
  Say "Step 2 of 4: adding the Wazuh agent"
  if (-not (Run-Step ${function:Get-BuildProgress} "build --progress=plain -t tessaro/agent images/agent")) { Stop-Failed $stop }
  Say "Step 3 of 4: downloading and building the 11 servers (the longest step)"
  $env:BUILDKIT_PROGRESS = "plain"
  if (-not (Run-Step ${function:Get-BuildProgress} "compose -f compose.yaml build")) { Stop-Failed $stop }
  $script:step = "Step 4 of 4: "
}
function Start-Lab {
  $m = [int64](docker info --format '{{.MemTotal}}')
  if ($m -gt 0 -and $m -lt 3700000000) { Write-Host "Warning: Docker has less than 4 GB of memory. See the setup guide." }
  Say "$($script:step)starting the servers. This takes about 2 minutes."
  if (-not (Run-Step ${function:Get-StartProgress} "compose -f compose.yaml up -d --wait --no-build")) { Write-Host (Get-StartProgress); Stop-Failed "Something did not start. Run: .\lab.ps1 status" }
  Write-Host "`nThe lab is ready.`n  Wazuh dashboard:  https://localhost:8443`n  Customer portal:  http://localhost:8080`n  Your workstation: .\lab.ps1 shell"
}
switch ($Command) {
  "start" { Need-Docker; Set-Content -LiteralPath $log -Value ""; Build-Lab; Start-Lab }
  "stop" { Need-Docker; DC stop; Write-Host "Stopped. Your changes are kept." }
  "reset" { Need-Docker; Set-Content -LiteralPath $log -Value ""; Write-Host "Putting every server back to its original state."; DC down -v --remove-orphans; Build-Lab; Start-Lab }
  "shell" { Need-Docker; docker exec -it -u secadmin -w /home/secadmin/work tessaro-secpc-1 bash -l }
  "get" { Need-Docker; New-Item -ItemType Directory -Force work | Out-Null; docker cp tessaro-secpc-1:/home/secadmin/work/. work; Write-Host "Copied to the work folder." }
  "status" { Need-Docker; DC ps -a --format "table {{.Service}}\t{{.Status}}" }
  "handback" {
    Need-Docker; Remove-Item -Recurse -Force handback -ErrorAction SilentlyContinue; New-Item -ItemType Directory handback | Out-Null
    foreach ($h in "dc01","vpn01","fs01","db01","web01","waz01","storage","secpc") {
      Write-Host "Saving $h"; docker exec "tessaro-$h-1" /usr/local/sbin/host-snapshot /var/tmp/snap.tar.zst
      if ($LASTEXITCODE -eq 0) { docker cp -q "tessaro-${h}-1:/var/tmp/snap.tar.zst" "handback/$h.tar.zst" }
      if ($LASTEXITCODE -ne 0) { Write-Host "Could not save $h. Is the lab running?"; exit 1 }
      docker exec "tessaro-$h-1" rm -f /var/tmp/snap.tar.zst
    }
    tar -cf handback.tar handback; Remove-Item -Recurse -Force handback; Write-Host "Send us this file: $PSScriptRoot\handback.tar"
  }
  "delete" { Need-Docker; DC down -v --rmi all --remove-orphans; docker image rm -f tessaro/base tessaro/agent; Write-Host "The lab has been removed. You can delete this folder." }
  default { Write-Host "Usage: .\lab.ps1 start | stop | reset | shell | get | status | handback | delete" }
}
