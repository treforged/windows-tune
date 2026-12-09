# Gate for scripts\restore-point.ps1 (VERA-1908). Pure functions, then the stopping rules. Exit 0 all pass, 1 a check failed, 2 checked nothing.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$script:fails = 0
$script:checks = 0
function Check([string]$What,[bool]$Ok) { $script:checks++; if ($Ok) { Write-Host "PASS $What" } else { Write-Host "FAIL $What" -ForegroundColor Red; $script:fails++ } }
. (Join-Path $repo 'scripts\restore-point.ps1')
$now = [datetime]'2026-12-08T12:00:00'
function New-Wmi([datetime]$When) { return [System.Management.ManagementDateTimeConverter]::ToDmtfDateTime($When) }
Check -What 'protection null reading is unknown' -Ok ((Get-ProtectionState -Reading $null) -eq 'unknown')
Check -What 'protection DisableSR 1 is off' -Ok ((Get-ProtectionState -Reading @{ DisableSR = 1; ShadowMaxBytes = 100 }) -eq 'off')
Check -What 'protection unreadable storage is unknown, never off' -Ok ((Get-ProtectionState -Reading @{ DisableSR = $null; ShadowMaxBytes = $null }) -eq 'unknown')
Check -What 'protection storage over 0 is on' -Ok ((Get-ProtectionState -Reading @{ DisableSR = $null; ShadowMaxBytes = 5000 }) -eq 'on')
Check -What 'protection storage 0 is off' -Ok ((Get-ProtectionState -Reading @{ DisableSR = $null; ShadowMaxBytes = 0 }) -eq 'off')
$p1 = $null
$n1 = Get-NewestPoint -Points $p1 -Now $now
Check -What 'newest of null is null' -Ok ($null -eq $n1)
$p2 = @()
$n2 = Get-NewestPoint -Points $p2 -Now $now
Check -What 'newest of empty array is null' -Ok ($null -eq $n2)
$p3a = [PSCustomObject]@{ SequenceNumber = 3; Description = 'a'; CreationTime = (New-Wmi ($now.AddHours(-50))) }
$p3b = [PSCustomObject]@{ SequenceNumber = 9; Description = 'b'; CreationTime = (New-Wmi ($now.AddHours(-10))) }
$p3c = [PSCustomObject]@{ SequenceNumber = 5; Description = 'c'; CreationTime = (New-Wmi ($now.AddHours(-30))) }
$p3 = @($p3a, $p3b, $p3c)
$n3 = Get-NewestPoint -Points $p3 -Now $now
Check -What 'newest picks highest sequence number' -Ok (($n3.Seq -eq 9) -and ($n3.Name -eq 'b'))
$p4 = [PSCustomObject]@{ SequenceNumber = 4; Description = 'd'; CreationTime = (New-Wmi ($now.AddHours(-3))) }
$n4 = Get-NewestPoint -Points $p4 -Now $now
Check -What 'newest age in hours from WMI date' -Ok ($n4.AgeHours -eq 3)
$p5 = [PSCustomObject]@{ SequenceNumber = 4; Description = 'e'; CreationTime = (New-Wmi ($now.AddHours(-2))) }
$n5 = Get-NewestPoint -Points $p5 -Now $now
Check -What 'newest single point not in an array works' -Ok ($n5.Seq -eq 4)
$p6 = [PSCustomObject]@{ SequenceNumber = 4; Description = 'f'; CreationTime = 'garbage' }
$n6 = Get-NewestPoint -Points $p6 -Now $now
Check -What 'newest bad date gives null age, not zero' -Ok (($null -eq $n6.AgeHours) -and ($n6.Seq -eq 4))
Check -What 'plan preview skips' -Ok ((Resolve-RestorePlan -Protection 'on' -Preview $true) -eq 'skip-preview')
Check -What 'plan preview skips even when unknown' -Ok ((Resolve-RestorePlan -Protection 'unknown' -Preview $true) -eq 'skip-preview')
Check -What 'plan unknown stops' -Ok ((Resolve-RestorePlan -Protection 'unknown' -Preview $false) -eq 'stop')
Check -What 'plan empty stops' -Ok ((Resolve-RestorePlan -Protection '' -Preview $false) -eq 'stop')
Check -What 'plan off enables then creates' -Ok ((Resolve-RestorePlan -Protection 'off' -Preview $false) -eq 'enable-then-create')
Check -What 'plan on creates' -Ok ((Resolve-RestorePlan -Protection 'on' -Preview $false) -eq 'create')

function New-Point([int]$Seq,[double]$HoursOld) {
    return [PSCustomObject]@{
        SequenceNumber = $Seq
        Description = 'windows-tune test'
        CreationTime = (New-Wmi ($now.AddHours(-$HoursOld)))
    }
}

function Reset-Counters {
    $script:createCalls = 0
    $script:enableCalls = 0
    $script:listCalls = 0
    $script:readCalls = 0
    $script:made = $false
}

Reset-Counters
$listA = {
    $script:listCalls++
    if ($script:made) { return @(New-Point 6 0) } else { return @(New-Point 5 40) }
}
$createA = {
    $script:createCalls++
    $script:made = $true
}
$r = New-TuneRestorePoint -Plan 'create' -List $listA -Create $createA -Now $now
Check -What 'new: ok when a new sequence number appears' -Ok ($r.ok)
Check -What 'new: created true' -Ok ($r.created)
Check -What 'new: seq is 6' -Ok ($r.seq -eq 6)
Check -What 'new: Create ran once' -Ok ($script:createCalls -eq 1)
Check -What 'new: Enable not called' -Ok ($script:enableCalls -eq 0)

Reset-Counters
$listB = { $script:listCalls++; return @(New-Point 5 30) }
$createB = { $script:createCalls++; throw 'access denied' }
$r = New-TuneRestorePoint -Plan 'create' -List $listB -Create $createB -Now $now
Check -What 'new: create throws and newest is 30 h old is NOT ok' -Ok ($r.ok -eq $false)
Check -What 'new: failure reason names the error' -Ok ($r.reason -like '*access denied*')
Check -What 'new: failure still shows the old point seq' -Ok ($r.seq -eq 5)

Reset-Counters
$listC = { $script:listCalls++; return @(New-Point 5 3) }
$createC = { $script:createCalls++ }
$r = New-TuneRestorePoint -Plan 'create' -List $listC -Create $createC -Now $now
Check -What 'new: 24 hour limit with a 3 h old point is ok' -Ok ($r.ok)
Check -What 'new: not created' -Ok ($r.created -eq $false)
Check -What 'new: age shown is 3' -Ok ($r.ageHours -eq 3)

Reset-Counters
$listD = { $script:listCalls++; return @() }
$createD = { $script:createCalls++ }
$r = New-TuneRestorePoint -Plan 'create' -List $listD -Create $createD -Now $now
Check -What 'new: no point at all is NOT ok' -Ok ($r.ok -eq $false)
Check -What 'new: reason is not empty' -Ok ($r.reason.Length -gt 0)

Reset-Counters
$listE = {
    $script:listCalls++
    if ($script:made) { return @(New-Point 1 0) } else { return @() }
}
$enableE = { $script:enableCalls++ }
$createE = { $script:createCalls++; $script:made = $true }
$r = New-TuneRestorePoint -Plan 'enable-then-create' -List $listE -Enable $enableE -Create $createE -Now $now
Check -What 'new: protection off calls Enable once' -Ok ($script:enableCalls -eq 1)
Check -What 'new: enabledNow true' -Ok ($r.enabledNow)
Check -What 'new: ok after enabling' -Ok ($r.ok)

Reset-Counters
$listF = { $script:listCalls++; return @() }
$enableF = { $script:enableCalls++; throw 'policy blocks it' }
$createF = { $script:createCalls++ }
$r = New-TuneRestorePoint -Plan 'enable-then-create' -List $listF -Enable $enableF -Create $createF -Now $now
Check -What 'new: Enable throws is NOT ok' -Ok ($r.ok -eq $false)
Check -What 'new: Create never ran after Enable failed' -Ok ($script:createCalls -eq 0)
Check -What 'new: reason names the Enable error' -Ok ($r.reason -like '*policy blocks it*')

Reset-Counters
$listG = { $script:listCalls++; throw 'wmi down' }
$createG = { $script:createCalls++ }
$r = New-TuneRestorePoint -Plan 'create' -List $listG -Create $createG -Now $now
Check -What 'new: unreadable list is NOT ok' -Ok ($r.ok -eq $false)
Check -What 'new: Create never ran when list unreadable' -Ok ($script:createCalls -eq 0)

Reset-Counters
$readH = { $script:readCalls++; return @{ DisableSR = $null; ShadowMaxBytes = 100 } }
$enableH = { $script:enableCalls++ }
$createH = { $script:createCalls++ }
$listH = { $script:listCalls++ }
$gate = Invoke-RestoreGate -Preview $true -Read $readH -Enable $enableH -Create $createH -List $listH -Now $now
Check -What 'gate: preview is ok and skipped' -Ok ($gate.ok -and $gate.skipped)
Check -What 'gate: preview made 0 restore points' -Ok ($script:createCalls -eq 0)
Check -What 'gate: preview never listed' -Ok ($script:listCalls -eq 0)

Reset-Counters
$readI = { $script:readCalls++; throw 'cim failed' }
$createI = { $script:createCalls++ }
$gate = Invoke-RestoreGate -Preview $false -Read $readI -Create $createI -Now $now
Check -What 'gate: unreadable protection STOPS' -Ok ($gate.ok -eq $false)
Check -What 'gate: stop made 0 restore points' -Ok ($script:createCalls -eq 0)
Check -What 'gate: stop reason carries the read error' -Ok ($gate.reason -like '*cim failed*')
Check -What 'gate: stop reason says nothing was changed' -Ok ($gate.reason -like '*Nothing was changed*')

Reset-Counters
$readJ = { $script:readCalls++; return @{ DisableSR = 1; ShadowMaxBytes = 0 } }
$enableJ = { $script:enableCalls++ }
$createJ = { $script:createCalls++; $script:made = $true }
$listJ = {
    $script:listCalls++
    if ($script:made) { return @(New-Point 7 0) } else { return @() }
}
$gate = Invoke-RestoreGate -Preview $false -Read $readJ -Enable $enableJ -Create $createJ -List $listJ -Now $now
Check -What 'gate: protection off enables once' -Ok ($script:enableCalls -eq 1)
Check -What 'gate: ok' -Ok ($gate.ok)
Check -What 'gate: point seq 7' -Ok ($gate.point.seq -eq 7)

Reset-Counters
$readK = { $script:readCalls++; return @{ DisableSR = $null; ShadowMaxBytes = 100 } }
$createK = { $script:createCalls++; throw 'boom' }
$listK = { $script:listCalls++; return @(New-Point 2 90) }
$gate = Invoke-RestoreGate -Preview $false -Read $readK -Create $createK -List $listK -Now $now
Check -What 'gate: create failure with an old point is NOT ok' -Ok ($gate.ok -eq $false)

Check -What 'line: preview says no restore point' -Ok ((Format-RestoreLine -Gate @{ skipped = $true }).ToString() -eq 'Preview: no restore point made.')
Check -What 'line: failure says STOPPED and carries the reason' -Ok ((Format-RestoreLine -Gate @{ ok = $false; reason = 'because X' }).ToString() -like 'STOPPED*' -and (Format-RestoreLine -Gate @{ ok = $false; reason = 'because X' }).ToString() -like '*because X*')
Check -What 'line: created names the number and rstrui' -Ok ((Format-RestoreLine -Gate @{ ok = $true; point = @{ seq = 12; name = 'n1'; created = $true; enabledNow = $false } }).ToString() -like '*Restore point 12*' -and (Format-RestoreLine -Gate @{ ok = $true; point = @{ seq = 12; name = 'n1'; created = $true; enabledNow = $false } }).ToString() -like '*rstrui*')
Check -What 'line: 24 hour case shows the age' -Ok ((Format-RestoreLine -Gate @{ ok = $true; point = @{ seq = 3; created = $false; ageHours = 3.5 } }).ToString() -like '*24 hours*' -and (Format-RestoreLine -Gate @{ ok = $true; point = @{ seq = 3; created = $false; ageHours = 3.5 } }).ToString() -like '*3.5 hours old*' -and (Format-RestoreLine -Gate @{ ok = $true; point = @{ seq = 3; created = $false; ageHours = 3.5 } }).ToString() -like '*rstrui*')
Check -What 'line: enabling is stated' -Ok ((Format-RestoreLine -Gate @{ ok = $true; point = @{ created = $true; enabledNow = $true } }).ToString() -like '*turned on*')

function Invoke-Ps([string[]]$PsArgs) {
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass @PsArgs 2>&1 | Out-String
    $code = $LASTEXITCODE
    return @{ Code = $code; Text = $out }
}

function New-Sandbox() {
    $name = 'rp-test-' + [guid]::NewGuid().ToString('N')
    $path = Join-Path $env:TEMP $name
    New-Item -ItemType Directory -Path $path | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $path 'scripts') | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $path 'privacy') | Out-Null
    return $path
}

function Write-FakeLib([string]$Dir,[bool]$Ok) {
    $okToken = if ($Ok) { '$true' } else { '$false' }
    $content = @'
function Invoke-RealRestoreGate {
    param([bool]$Preview)
    Add-Content (Join-Path $PSScriptRoot 'gate.marker') 'gate'
    return [PSCustomObject]@{
        ok = __OK__
        skipped = $false
        plan = 'create'
        point = $null
        reason = 'stand-in refused'
    }
}
function Format-RestoreLine {
    param($Gate)
    if (__OK__) { return 'RP-LINE-STANDIN' } else { return 'STOPPED stand-in' }
}
'@
    $content = $content.Replace('__OK__', $okToken)
    $file = Join-Path $Dir 'scripts\restore-point.ps1'
    Set-Content -Path $file -Value $content -Encoding ASCII
}

function Write-Marker([string]$Path) {
    $content = @'
Set-Content (Join-Path $PSScriptRoot 'ran.marker') 'ran'
'@
    Set-Content -Path $Path -Value $content -Encoding ASCII
}

$sandboxes = @()
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Check -What 'integration runs unelevated (run this gate from a normal prompt)' -Ok (-not $isAdmin)

try {
    $sb = New-Sandbox
    $sandboxes += $sb
    Copy-Item (Join-Path $repo 'wtcli.ps1') $sb
    Copy-Item (Join-Path $repo 'VERSION') $sb
    Write-FakeLib -Dir $sb -Ok $false
    Write-Marker -Path (Join-Path $sb 'privacy\privacy-tune.ps1')
    $res = Invoke-Ps @('-File', (Join-Path $sb 'wtcli.ps1'), 'net', 'apply', 'privacy')
    $j = $res.Text | ConvertFrom-Json
    Check -What 'wtcli apply: failed restore point exits 1' -Ok ($res.Code -eq 1)
    Check -What 'wtcli apply: ok is false' -Ok ($j.ok -eq $false)
    Check -What 'wtcli apply: reason names the restore point' -Ok ($j.reason -like 'restore point:*stand-in refused*')
    Check -What 'wtcli apply: the change script did NOT run' -Ok (-not (Test-Path (Join-Path $sb 'privacy\ran.marker')))
    Check -What 'wtcli apply: gate ran once' -Ok (Test-Path (Join-Path $sb 'scripts\gate.marker'))

    $sb = New-Sandbox
    $sandboxes += $sb
    Copy-Item (Join-Path $repo 'wtcli.ps1') $sb
    Copy-Item (Join-Path $repo 'VERSION') $sb
    Write-FakeLib -Dir $sb -Ok $true
    Write-Marker -Path (Join-Path $sb 'privacy\privacy-tune.ps1')
    $res = Invoke-Ps @('-File', (Join-Path $sb 'wtcli.ps1'), 'net', 'apply', 'privacy')
    $j = $res.Text | ConvertFrom-Json
    Check -What 'wtcli apply: good restore point lets the change run' -Ok (Test-Path (Join-Path $sb 'privacy\ran.marker'))
    Check -What 'wtcli apply: result carries the restore point line' -Ok ($j.restore_point.line -eq 'RP-LINE-STANDIN')

    $sb = New-Sandbox
    $sandboxes += $sb
    Copy-Item (Join-Path $repo 'wtcli.ps1') $sb
    Copy-Item (Join-Path $repo 'VERSION') $sb
    Write-FakeLib -Dir $sb -Ok $false
    $res = Invoke-Ps @('-File', (Join-Path $sb 'wtcli.ps1'), 'net', 'preview', 'privacy')
    Check -What 'wtcli preview: exits 0' -Ok ($res.Code -eq 0)
    Check -What 'wtcli preview: made no restore point (gate not called)' -Ok (-not (Test-Path (Join-Path $sb 'scripts\gate.marker')))
    Check -What 'wtcli preview: change script did not run' -Ok (-not (Test-Path (Join-Path $sb 'privacy\ran.marker')))

    $sb = New-Sandbox
    $sandboxes += $sb
    Copy-Item (Join-Path $repo 'windows-tune.ps1') $sb
    Copy-Item (Join-Path $repo 'NOTICE.md') $sb
    Write-FakeLib -Dir $sb -Ok $false
    Write-Marker -Path (Join-Path $sb 'scripts\02-power-tune.ps1')
    $res = Invoke-Ps @('-File', (Join-Path $sb 'windows-tune.ps1'), '-AcceptRisk', '-NoElevate', '-Yes', '-Choice', '4')
    Check -What 'menu: failed restore point exits 5' -Ok ($res.Code -eq 5)
    Check -What 'menu: says STOPPED' -Ok ($res.Text -like '*STOPPED*')
    Check -What 'menu: change script did NOT run' -Ok (-not (Test-Path (Join-Path $sb 'scripts\ran.marker')))

    $sb = New-Sandbox
    $sandboxes += $sb
    Copy-Item (Join-Path $repo 'windows-tune.ps1') $sb
    Copy-Item (Join-Path $repo 'NOTICE.md') $sb
    Write-FakeLib -Dir $sb -Ok $true
    Write-Marker -Path (Join-Path $sb 'scripts\02-power-tune.ps1')
    $res = Invoke-Ps @('-File', (Join-Path $sb 'windows-tune.ps1'), '-AcceptRisk', '-NoElevate', '-Yes', '-Choice', '4')
    Check -What 'menu: good restore point lets the change run' -Ok (($res.Code -eq 0) -and (Test-Path (Join-Path $sb 'scripts\ran.marker')))
    Check -What 'menu: prints the restore point line' -Ok ($res.Text -like '*RP-LINE-STANDIN*')

    $sb = New-Sandbox
    $sandboxes += $sb
    Copy-Item (Join-Path $repo 'windows-tune.ps1') $sb
    Copy-Item (Join-Path $repo 'NOTICE.md') $sb
    Write-FakeLib -Dir $sb -Ok $false
    Write-Marker -Path (Join-Path $sb 'scripts\03-storage-report.ps1')
    $res = Invoke-Ps @('-File', (Join-Path $sb 'windows-tune.ps1'), '-AcceptRisk', '-NoElevate', '-Choice', '1')
    Check -What 'menu read-only option: exits 0' -Ok ($res.Code -eq 0)
    Check -What 'menu read-only option: no restore point attempted' -Ok (-not (Test-Path (Join-Path $sb 'scripts\gate.marker')))
    Check -What 'menu read-only option: script ran' -Ok (Test-Path (Join-Path $sb 'scripts\ran.marker'))

    # S7 wtcli undo is not gated: rolling back must never need a restore point
    $sandbox = New-Sandbox; $sandboxes += $sandbox
    Copy-Item -Path (Join-Path $repo 'wtcli.ps1'), (Join-Path $repo 'VERSION') -Destination $sandbox
    Write-FakeLib -Dir $sandbox -Ok $false
    Write-Marker -Path (Join-Path $sandbox 'privacy\privacy-tune.ps1')
    Write-Marker -Path (Join-Path $sandbox 'privacy\privacy-tune-revert.ps1')
    $result = Invoke-Ps -PsArgs @('-File', (Join-Path $sandbox 'wtcli.ps1'), 'net', 'undo', 'privacy')
    Check -What 'wtcli undo: no restore point attempted' -Ok (-not (Test-Path (Join-Path $sandbox 'scripts\gate.marker')))
    Check -What 'wtcli undo: the revert script ran' -Ok (Test-Path (Join-Path $sandbox 'privacy\ran.marker'))
}
finally {
    foreach ($s in $sandboxes) {
        if (Test-Path $s) {
            Remove-Item -Recurse -Force -Path $s -ErrorAction SilentlyContinue
        }
    }
}

Reset-Counters
$r = New-TuneRestorePoint -Plan 'create' -Create { throw 'VSS service failed' } -List { return @(New-Point 9 23) } -Now $now
Check -What 'review1: create threw, a 23 h old point is NOT reused' -Ok ($r.ok -eq $false)
Check -What 'review1: the create error is kept in the reason' -Ok ($r.reason -like '*VSS service failed*')
Reset-Counters
$r = New-TuneRestorePoint -Plan 'create' -Create { } -List { return @(New-Point 9 23) } -Now $now
Check -What 'review1: no error and a 23 h old point is still reused (24 h limit)' -Ok (($r.ok -eq $true) -and ($r.created -eq $false))
Reset-Counters
$r = New-TuneRestorePoint -Plan 'create' -Create { } -List { return @(New-Point 9 -2) } -Now $now
Check -What 'review1: a future dated point is NOT reused (clock skew fails closed)' -Ok ($r.ok -eq $false)
$p = New-Point 9 -2
$n = Get-NewestPoint -Points $p -Now $now
Check -What 'review1: a future dated point has no age, not zero' -Ok ($null -eq $n.AgeHours)
Reset-Counters
$g = Invoke-RestoreGate -Preview $false -Read { throw 'cim failed' } -Create { } -List { return @() } -Now $now
Check -What 'review2: unreadable protection tells the user to run elevated' -Ok ($g.reason -like '*elevated (as administrator)*')
Check -What 'review2: the stop still says nothing was changed' -Ok ($g.reason -like '*Nothing was changed*')
$menu = Get-Content -LiteralPath (Join-Path $repo 'windows-tune.ps1') -Raw
$iCheck = $menu.IndexOf('Get-UnsafeRunReason (Join-Path $scriptsDir ''restore-point.ps1'')', [StringComparison]::Ordinal)
$iDot = $menu.IndexOf('. (Join-Path $scriptsDir ''restore-point.ps1'')', [StringComparison]::Ordinal)
Check -What 'review3: the menu checks the lib folder before dot-sourcing it' -Ok (($iCheck -ge 0) -and ($iDot -ge 0) -and ($iCheck -lt $iDot))
Check -What 'review3: an unsafe lib stops the menu with exit 4' -Ok (($iCheck -ge 0) -and ($iDot -ge 0) -and ($menu.Substring($iCheck, $iDot - $iCheck) -like '*exit 4*'))

$script:summaryMessage = ''
if ($script:checks -eq 0) {
    $script:summaryMessage = 'checked nothing'
    Write-Host $script:summaryMessage
    exit 2
}
$script:summaryMessage = ('checks: ' + $script:checks + ' failed: ' + $script:fails)
Write-Host $script:summaryMessage
if ($script:fails -gt 0) {
    exit 1
}
exit 0
