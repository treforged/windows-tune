# Gate for wtcli.ps1 (GUS-88): the real read-only run, advisor inventory with a planted HKCU Run entry (removed in finally), planted revert/failure state in a temp copy, and the null rule.
# Exit 0 all pass, 1 a check failed, 2 checked nothing.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$cli = Join-Path $repo 'wtcli.ps1'
$script:fails = 0
$script:checks = 0
function Check([string]$What,[bool]$Ok) { $script:checks++; if ($Ok) { Write-Host "PASS $What" } else { Write-Host "FAIL $What" -ForegroundColor Red; $script:fails++ } }
function Invoke-Cli([string]$Path,[string[]]$CliArgs) { $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Path @CliArgs; return @{ Code = $LASTEXITCODE; Text = ($out -join "`n") } }
function Get-Tweak($json, $id) { return @($json.tweaks | Where-Object { $_.id -eq $id })[0] }
$r = Invoke-Cli $cli @('tune','list')
Check -What 'Exit code 0' -Ok ($r.Code -eq 0)
$j = $r.Text | ConvertFrom-Json
Check -What 'j.ok is true' -Ok ($j.ok -eq $true)
Check -What 'tweaks list' -Ok ((($j.tweaks.id -join ',') -eq 'power-min,core-unpark,nic,game-mode'))
$tweaks = $j.tweaks
foreach ($tweak in $tweaks) { Check -What "tweak state $($tweak.id) is valid" -Ok ($tweak.state -in @('on','off','partial','unknown')); if ($tweak.state -eq 'unknown') { Check -What "unknown tweak $($tweak.id) has null current" -Ok ($null -eq $tweak.current) } }
$groups = @('power-min','core-unpark','nic','game-mode')
foreach ($group in $groups) { $tweak = $tweaks | Where-Object { $_.id -eq $group }; if ($group -eq 'game-mode') { Check -What "group $group is gaming" -Ok ($tweak.group -eq 'gaming') } else { Check -What "group $group is speed" -Ok ($tweak.group -eq 'speed') } }
$tmp = Join-Path $env:TEMP ("wtcli-test-" + [guid]::NewGuid().ToString('N'))
try {
    New-Item -ItemType Directory -Path (Join-Path $tmp 'scripts') | Out-Null
    $tmpCli = Join-Path $tmp 'wtcli.ps1'
    Copy-Item $cli -Destination $tmp
    Copy-Item (Join-Path $repo 'VERSION') -Destination $tmp
    Copy-Item (Join-Path $repo 'scripts\01-network-tune.ps1') -Destination (Join-Path $tmp 'scripts')
    $r = Invoke-Cli $tmpCli @('tune','list')
    Check -What 'Initial tune list exit 0' -Ok ($r.Code -eq 0)
    Check -What 'power-min undo_ready false' -Ok ((Get-Tweak ($r.Text | ConvertFrom-Json) 'power-min').undo_ready -eq $false)
    Set-Content -Path (Join-Path $tmp 'scripts\02-power-tune-revert.ps1') -Value '# planted'
    $r = Invoke-Cli $tmpCli @('tune','list')
    Check -What 'After revert script' -Ok ($r.Code -eq 0)
    Check -What 'power-min undo_ready true' -Ok ((Get-Tweak ($r.Text | ConvertFrom-Json) 'power-min').undo_ready -eq $true)
    Set-Content -Path (Join-Path $tmp 'scripts\01-network-tune.ps1') -Value 'function Nothing {}'
    $r = Invoke-Cli $tmpCli @('tune','list')
    Check -What 'Exit code 1 after overwriting' -Ok ($r.Code -eq 1)
    $j = $r.Text | ConvertFrom-Json
    Check -What 'ok false' -Ok ($j.ok -eq $false)
    Check -What 'reason not empty' -Ok ($j.reason -ne $null)
    $r = Invoke-Cli $tmpCli @('bogus','cmd')
    Check -What 'Exit code 2 for bogus command' -Ok ($r.Code -eq 2)
} finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
$ast = [System.Management.Automation.Language.Parser]::ParseFile($cli, [ref]$null, [ref]$null)
$functions = $ast.FindAll({$args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst]},$false)
foreach ($f in $functions) { . ([scriptblock]::Create($f.Extent.Text)) }
$row = New-TweakRow -Id 'x' -Group 'speed' -Name 'x' -Current $null -Recommended '0%' -State 'unknown' -UndoReady $false -NeedsAdmin $true -Why 'x'
Check -What 'a null current stays null' -Ok ((($row | ConvertTo-Json -Compress) -match '"current":null'))
$n = Get-NicTweakRow -Pending $null -Total 15 -UndoReady $false
Check -What 'n.state unknown' -Ok ($n.state -eq 'unknown')
Check -What 'n.current null' -Ok ($null -eq $n.current)
Check -What 'Get-SideState null null 0' -Ok ((Get-SideState -Ac $null -Dc $null -Target 0) -eq 'unknown')
Check -What 'Get-SideState 0 0 0' -Ok ((Get-SideState 0 0 0) -eq 'on')
Check -What 'Get-SideState 5 0 0' -Ok ((Get-SideState 5 0 0) -eq 'partial')
Check -What 'Get-SideState null 0 0' -Ok ((Get-SideState $null 0 0) -eq 'partial')
Check -What 'Get-SideState 5 5 0 is off' -Ok ((Get-SideState 5 5 0) -eq 'off')
# stage 4
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$apKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
$plant = 'wtcli-test-' + [guid]::NewGuid().ToString('N')
try {
    New-ItemProperty -Path $runKey -Name $plant -Value 'cmd.exe /c rem' -PropertyType String -Force | Out-Null
    $r = Invoke-Cli $cli @('advisor','inventory')
    Check -What 'inventory exit 0' -Ok ($r.Code -eq 0)
    $inv = $r.Text | ConvertFrom-Json
    Check -What 'inventory ok' -Ok ($inv.ok -eq $true)
    Check -What 'inventory has processes, services, drivers' -Ok ((@($inv.processes).Count -gt 0) -and (@($inv.services).Count -gt 0) -and (@($inv.drivers).Count -gt 0))
    $e = @($inv.startup | Where-Object { $_.name -eq $plant })
    Check -What 'planted Run entry is listed once as user/run' -Ok (($e.Count -eq 1) -and ($e[0].scope -eq 'user') -and ($e[0].kind -eq 'run'))
    Check -What 'planted entry with no approval byte reads enabled' -Ok ($e[0].state -eq 'enabled')
    if (-not (Test-Path -LiteralPath $apKey)) { New-Item -Path $apKey -Force | Out-Null }
    New-ItemProperty -Path $apKey -Name $plant -Value ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) -PropertyType Binary -Force | Out-Null
    $inv = (Invoke-Cli $cli @('advisor','inventory')).Text | ConvertFrom-Json
    $e = @($inv.startup | Where-Object { $_.name -eq $plant })
    Check -What 'approval byte 03 reads disabled' -Ok ($e[0].state -eq 'disabled')
} finally {
    Remove-ItemProperty -Path $runKey -Name $plant -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $apKey -Name $plant -ErrorAction SilentlyContinue
}
Check -What 'planted entry removed' -Ok ($null -eq (Get-ItemProperty -Path $runKey -Name $plant -ErrorAction SilentlyContinue))
# stage 5: apply then undo round-trip on a FIXTURE (Sam 11-25: never on live settings)
$fx = Join-Path $env:TEMP ('wtcli-fx-' + [guid]::NewGuid().ToString('N'))
try
{
    New-Item -ItemType Directory -Path (Join-Path $fx 'privacy') | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $fx 'scripts') | Out-Null
    Copy-Item $cli -Destination $fx
    Copy-Item (Join-Path $repo 'VERSION') -Destination $fx
    Copy-Item (Join-Path $repo 'scripts\01-network-tune.ps1') -Destination (Join-Path $fx 'scripts')
    Set-Content (Join-Path $fx 'scripts\restore-point.ps1') -Value 'function Invoke-RealRestoreGate { param([bool]$Preview) [PSCustomObject]@{ ok = $true; point = $null } }; function Format-RestoreLine { param($Gate) "RP-STANDIN" }' -Encoding ascii # stand-in: the real gate needs admin and a real restore point (tested in tests\restore-point.ps1)
    $fxCli = Join-Path $fx 'wtcli.ps1'
    $marker = Join-Path $fx 'privacy\applied.txt'
    $privacyScript = Join-Path $fx 'privacy\privacy-tune.ps1'
    $scriptContent = @'
Set-Content -LiteralPath (Join-Path $PSScriptRoot 'applied.txt') -Value 'on'
Set-Content -LiteralPath (Join-Path $PSScriptRoot 'privacy-tune-revert.ps1') -Value 'Remove-Item -LiteralPath (Join-Path $PSScriptRoot ''applied.txt''); Remove-Item -LiteralPath $PSCommandPath'
exit 0
'@
    Set-Content -LiteralPath $privacyScript -Value $scriptContent
    $r = Invoke-Cli $fxCli @('net','undo','privacy')
    Check -What 'undo before apply refuses: no undo recorded, exit 1' -Ok (($r.Code -eq 1) -and (($r.Text | ConvertFrom-Json).reason -eq 'no undo recorded'))
    $out = Join-Path $fx 'out.json'
    $r = Invoke-Cli $fxCli @('net','apply','privacy','-Out',$out)
    $j = $r.Text | ConvertFrom-Json
    Check -What 'fixture apply exit 0 and ok' -Ok (($r.Code -eq 0) -and ($j.ok -eq $true))
    Check -What 'fixture apply changed the fixture' -Ok ((Test-Path -LiteralPath $marker) -and ($j.changed -eq $true))
    Check -What 'apply names its undo file' -Ok ([string]$j.undo).EndsWith('privacy-tune-revert.ps1')
    Check -What '-Out file equals stdout' -Ok ((Test-Path -LiteralPath $out) -and ((Get-Content -LiteralPath $out -Raw).Trim().TrimStart([char]0xFEFF) -eq $r.Text.Trim()))
    $r = Invoke-Cli $fxCli @('net','undo','privacy')
    Check -What 'fixture undo exit 0 and the change is gone' -Ok (($r.Code -eq 0) -and -not (Test-Path -LiteralPath $marker))
    Check -What 'undo readback says no undo file' -Ok ((($r.Text | ConvertFrom-Json).readback) -eq 'no undo file')
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin)
    {
        $r = Invoke-Cli $fxCli @('tune','apply','power-min')
        Check -What 'admin action unelevated returns needs_admin, exit 3' -Ok (($r.Code -eq 3) -and (($r.Text | ConvertFrom-Json).reason -eq 'needs_admin'))
    }
}
finally
{
    Remove-Item -LiteralPath $fx -Recurse -Force -ErrorAction SilentlyContinue
}
# stage 6: preview changes nothing (GUS-89, Vera VERA-1198)
$pf = Join-Path $env:TEMP ('wtcli-pv-' + [guid]::NewGuid().ToString('N'))
try {
  New-Item -ItemType Directory -Path (Join-Path $pf 'privacy') | Out-Null
  New-Item -ItemType Directory -Path (Join-Path $pf 'scripts') | Out-Null
  Copy-Item $cli -Destination $pf
  Copy-Item (Join-Path $repo 'VERSION') -Destination $pf
  Copy-Item (Join-Path $repo 'scripts\01-network-tune.ps1') -Destination (Join-Path $pf 'scripts')
  $pfCli = Join-Path $pf 'wtcli.ps1'
  $marker = Join-Path $pf 'privacy\applied.txt'
  Set-Content -LiteralPath (Join-Path $pf 'privacy\privacy-tune.ps1') -Value 'Set-Content -LiteralPath (Join-Path $PSScriptRoot ''applied.txt'') -Value ''on'''
  $r = Invoke-Cli $pfCli @('net','preview','privacy')
  $j = $r.Text | ConvertFrom-Json
  Check -What 'preview exit 0, ok, changed false' -Ok (($r.Code -eq 0) -and ($j.ok -eq $true) -and ($j.changed -eq $false))
  Check -What 'preview did NOT run the script' -Ok (-not (Test-Path -LiteralPath $marker))
  Check -What 'preview says what it would do and where the undo goes' -Ok ((-not [string]::IsNullOrEmpty($j.would)) -and ([string]$j.undo_path).EndsWith('privacy-tune-revert.ps1'))
  Check -What 'privacy preview needs_admin false' -Ok ($j.needs_admin -eq $false)
  $r = Invoke-Cli $pfCli @('tune','preview','power-min')
  $j = $r.Text | ConvertFrom-Json
  Check -What 'power-min preview exit 0 and needs_admin true, unelevated' -Ok (($r.Code -eq 0) -and ($j.needs_admin -eq $true) -and ([string]$j.would).Contains('->'))
  $r = Invoke-Cli $pfCli @('tune','preview','bogus')
  Check -What 'unknown preview exit 2' -Ok ($r.Code -eq 2)
} finally {
  Remove-Item -LiteralPath $pf -Recurse -Force -ErrorAction SilentlyContinue
}
# stage 7: advisor trims on a fixture (GUS-88 slice 3; Sam 11-25: exact picks, hard deny list, undo first)
$oldLad = $env:LOCALAPPDATA
$lad = Join-Path $env:TEMP ('wtcli-lad-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $lad | Out-Null
$undoFile = Join-Path $lad 'windows-tune\advisor-undo.json'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$apKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
$plant = 'wtcli-trim-' + [guid]::NewGuid().ToString('N')
$ping = $null
try {
  $env:LOCALAPPDATA = $lad
  $r = Invoke-Cli $cli @('advisor','service-manual','WinDefend'); Check -What 'deny: WinDefend refused, exit 4' -Ok ($r.Code -eq 4)
  $r = Invoke-Cli $cli @('advisor','service-manual','vgc'); Check -What 'deny: Vanguard vgc refused, exit 4' -Ok ($r.Code -eq 4)
  $r = Invoke-Cli $cli @('advisor','disable-startup','electron.app.Bitwarden'); Check -What 'deny: Bitwarden startup refused, exit 4' -Ok ($r.Code -eq 4)
  $ol = Get-Process ollama -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($null -ne $ol) { $r = Invoke-Cli $cli @('advisor','stop',[string]$ol.Id); Check -What 'deny: ollama stop refused, exit 4, still running' -Ok (($r.Code -eq 4) -and ($null -ne (Get-Process -Id $ol.Id -ErrorAction SilentlyContinue))) }
  Check -What 'refusals wrote no undo file' -Ok (-not (Test-Path -LiteralPath $undoFile))
  $r = Invoke-Cli $cli @('advisor','stop'); Check -What 'no target: refused, exit 2' -Ok ($r.Code -eq 2)
  New-ItemProperty -Path $runKey -Name $plant -Value 'cmd.exe /c rem' -PropertyType String -Force | Out-Null
  $r = Invoke-Cli $cli @('advisor','enable-startup',$plant); Check -What 'enable before disable: no undo recorded, exit 1' -Ok ($r.Code -eq 1)
  $r = Invoke-Cli $cli @('advisor','disable-startup',$plant); $j = $r.Text | ConvertFrom-Json
  Check -What 'disable-startup exit 0 and readback disabled' -Ok (($r.Code -eq 0) -and ($j.readback -eq 'disabled'))
  Check -What 'undo record written with the entry name' -Ok ((Test-Path -LiteralPath $undoFile) -and ((Get-Content -LiteralPath $undoFile -Raw) -match [regex]::Escape($plant)))
  $r = Invoke-Cli $cli @('advisor','enable-startup',$plant); $j = $r.Text | ConvertFrom-Json
  Check -What 'enable-startup exit 0 and readback enabled' -Ok (($r.Code -eq 0) -and ($j.readback -eq 'enabled'))
  Check -What 'approval value removed again (prior was none)' -Ok ($null -eq (Get-ItemProperty -Path $apKey -Name $plant -ErrorAction SilentlyContinue))
  Check -What 'undo record removed after enable' -Ok (-not ((Get-Content -LiteralPath $undoFile -Raw) -match [regex]::Escape($plant)))
  $ping = Start-Process -FilePath 'ping.exe' -ArgumentList '-n','60','127.0.0.1' -WindowStyle Hidden -PassThru
  Start-Sleep -Milliseconds 500
  $r = Invoke-Cli $cli @('advisor','stop',[string]$ping.Id); $j = $r.Text | ConvertFrom-Json
  Check -What 'stop dummy ping: exit 0, readback stopped, process gone' -Ok (($r.Code -eq 0) -and ($j.readback -eq 'stopped') -and ($null -eq (Get-Process -Id $ping.Id -ErrorAction SilentlyContinue)))
  Check -What 'stop recorded the path before stopping' -Ok ((Get-Content -LiteralPath $undoFile -Raw) -match 'PING\.EXE|ping\.exe')
} finally {
  $env:LOCALAPPDATA = $oldLad
  Remove-ItemProperty -Path $runKey -Name $plant -ErrorAction SilentlyContinue
  Remove-ItemProperty -Path $apKey -Name $plant -ErrorAction SilentlyContinue
  if ($null -ne $ping) { Stop-Process -Id $ping.Id -ErrorAction SilentlyContinue }
  Remove-Item -LiteralPath $lad -Recurse -Force -ErrorAction SilentlyContinue
}
$nd = Join-Path $env:TEMP ('wtcli-nodeny-' + [guid]::NewGuid().ToString('N'))
try {
  New-Item -ItemType Directory -Path (Join-Path $nd 'scripts') | Out-Null
  Copy-Item $cli -Destination $nd
  Copy-Item (Join-Path $repo 'VERSION') -Destination $nd
  $r = Invoke-Cli (Join-Path $nd 'wtcli.ps1') @('advisor','service-manual','Spooler')
  Check -What 'deny list missing: refuses everything (fails closed), exit 1' -Ok (($r.Code -eq 1) -and (($r.Text | ConvertFrom-Json).reason -match 'deny list'))
} finally {
  Remove-Item -LiteralPath $nd -Recurse -Force -ErrorAction SilentlyContinue
}
# stage 8: GUS-90 denied field on every inventory row (fixture rows, real run, and no deny list)
. ([scriptblock]::Create((Get-FunctionText -Path (Join-Path $repo (Join-Path "scripts" "09-game-mode.ps1")) -Name "Test-GameModeProtected")))
$fx = @( @{ Kind = "App"; Name = "electron.app.Bitwarden"; Want = $true }, @{ Kind = "Process"; Name = "ollama"; Want = $true }, @{ Kind = "Process"; Name = "claude"; Want = $true }, @{ Kind = "Service"; Name = "vgc"; Want = $true }, @{ Kind = "Process"; Name = "WindowsTerminal"; Want = $true }, @{ Kind = "Process"; Name = "notepad"; Want = $false }, @{ Kind = "Service"; Name = "Spooler"; Want = $false } )
foreach ($f in $fx) { $row = @(Add-DenyFields -Rows @([ordered]@{ name = $f.Name }) -Kind $f.Kind -DenyReady $true)[0]; Check -What ("fixture " + $f.Name + " denied=" + $f.Want) -Ok (($row.denied -eq $f.Want) -and (($null -ne $row.denied_reason) -eq $f.Want)) }
$row = @(Add-DenyFields -Rows @([ordered]@{ name = "MyUpdater"; command = "`"C:\Apps\Ollama\ollama app.exe`" --hide" }) -Kind "App" -DenyReady $true)[0]; Check -What "startup row denied by its command exe" -Ok ($row.denied -eq $true)
$row = @(Add-DenyFields -Rows @([ordered]@{ name = "notepad" }) -Kind "Process" -DenyReady $false)[0]; Check -What "no deny list: ordinary row denied" -Ok ($row.denied -eq $true)
$r = Invoke-Cli $cli @("advisor","inventory"); $inv = $r.Text | ConvertFrom-Json; Check -What "inventory deny_list true" -Ok ($inv.deny_list -eq $true)
$rows = @($inv.processes) + @($inv.services) + @($inv.startup) + @($inv.drivers); $missing = @($rows | Where-Object { -not ($_.denied -is [bool]) }); Check -What ("every inventory row has a bool denied (" + $rows.Count + " rows)") -Ok (($rows.Count -gt 0) -and ($missing.Count -eq 0))
Check -What "drivers are all denied" -Ok (@($inv.drivers | Where-Object { $_.denied -ne $true }).Count -eq 0)
Check -What "real run: some process is trimmable" -Ok (@($inv.processes | Where-Object { $_.denied -eq $false }).Count -gt 0)
$nd2 = Join-Path $env:TEMP ("wtcli-nodeny2-" + [guid]::NewGuid().ToString("N")); try { New-Item -ItemType Directory -Path (Join-Path $nd2 "scripts") | Out-Null; Copy-Item $cli -Destination $nd2; Copy-Item (Join-Path $repo "VERSION") -Destination $nd2; $r = Invoke-Cli (Join-Path $nd2 "wtcli.ps1") @("advisor","inventory"); $inv2 = $r.Text | ConvertFrom-Json; $open = @(@($inv2.processes) + @($inv2.services) + @($inv2.startup) | Where-Object { $_.denied -ne $true }); Check -What "no deny list: inventory exit 0, deny_list false, every row denied" -Ok (($r.Code -eq 0) -and ($inv2.deny_list -eq $false) -and (@($inv2.processes).Count -gt 0) -and ($open.Count -eq 0)) } finally { Remove-Item -LiteralPath $nd2 -Recurse -Force -ErrorAction SilentlyContinue }
# VERA-1908 / lane N: the engine prints its own contract (Escanor system_routes.ACTIONS must equal it)
$r = Invoke-Cli $cli @('contract','-Json'); $c = $r.Text | ConvertFrom-Json
Check -What 'contract: exit 0 and ok true' -Ok ($r.Code -eq 0 -and $c.ok -eq $true)
Check -What 'contract: tune ids' -Ok ((@($c.areas.tune) -join ',') -eq 'core-unpark,game-mode,nic,power-min')
Check -What 'contract: net ids' -Ok ((@($c.areas.net) -join ',') -eq 'dns,privacy,profile')
Check -What 'contract: verbs' -Ok ((@($c.verbs) -join ',') -eq 'preview,apply,undo')
Check -What 'contract: version equals the VERSION file' -Ok ($c.version -eq (Get-Content -LiteralPath (Join-Path $repo 'VERSION') -TotalCount 1).Trim())
$r = Invoke-Cli $cli @('contract'); Check -What 'contract without -Json is refused with exit 2' -Ok ($r.Code -eq 2)
foreach ($a in 'tune','net') { foreach ($id in @($c.areas.$a)) { $p = Invoke-Cli $cli @($a,'preview',$id); Check -What "contract: $a $id previews" -Ok ($p.Code -eq 0) } }
$p = Invoke-Cli $cli @('net','preview','zzz'); Check -What 'contract: an id not in the list is refused' -Ok ($p.Code -eq 2)
if ($script:checks -eq 0) { Write-Host 'FAIL checked nothing'; exit 2 }
Write-Host "$($script:checks) checks, $($script:fails) failed"
if ($script:fails -gt 0) { exit 1 } else { exit 0 }
