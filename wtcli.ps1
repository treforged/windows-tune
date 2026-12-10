<#
.SYNOPSIS
    JSON-only engine CLI for Escanor's System tab (GUS-88, DEC-739).

.DESCRIPTION
    wtcli.ps1 tune list   READ-ONLY. One JSON object on stdout: the speed and
                          gaming tweaks with current value, recommended value,
                          state (on|off|partial|unknown) and whether a revert
                          file exists. Needs no admin. Writes nothing.

    wtcli.ps1 advisor inventory   READ-ONLY. Top 60 processes by RAM (path,
                          company, handles), services with start type, Run
                          keys and Startup folders with their StartupApproved
                          state, and running drivers. Needs no admin.

    wtcli.ps1 tune apply|undo power-min|core-unpark|nic|game-mode
    wtcli.ps1 net  apply|undo profile|dns|privacy   [-Out <file>]
                          Runs the repo's own script (or its revert) in a
                          child process and returns {ok, changed, undo,
                          readback, before, reason}. An admin action run
                          unelevated changes NOTHING and returns reason
                          needs_admin with exit 3. Escanor re-runs it
                          elevated with -Out <file>, because stdout does not
                          survive UAC. No resident elevated helper.

    wtcli.ps1 tune|net preview <id>   READ-ONLY dry run. Returns {ok,
                          changed:false, would, undo_path, needs_admin,
                          reason}. Never needs admin, exit 0 (2 = unknown id).

    wtcli.ps1 contract -Json   READ-ONLY. {ok, engine, version, areas {tune: [ids], net: [ids]}, verbs}: every id apply|undo|preview accepts.
                          Escanor's ACTIONS list must equal it (VERA-1909). Exit 2 without -Json.

    wtcli.ps1 advisor disable-startup|enable-startup <entry name>
    wtcli.ps1 advisor service-manual|service-restore <service name>
    wtcli.ps1 advisor stop <pid>  |  advisor start <process name>
                          Acts ONLY on the one item named. Refuses anti-cheat,
                          security, system-critical, live desk and local
                          model names (exit 4), using 09's own deny list; if
                          that list cannot be loaded it refuses everything.
                          Writes %LOCALAPPDATA%\windows-tunedvisor-undo.json
                          BEFORE the change and reads it back. Service trim
                          stops it and sets Manual; it never disables.

    A value that cannot be read is "current": null and "state": "unknown",
    never 0. A failure is {"ok":false,"reason":...} with a non-zero exit:
    1 = a reader threw, 2 = unknown command.

    The network comparison is lifted from 01-network-tune.ps1 by AST, so the
    targets live in one place (the same way tests\preflight.ps1 stage 10 does).
#>
param([Parameter(Position=0)][string]$Area, [Parameter(Position=1)][string]$Action, [Parameter(Position=2)][string]$Target, [string]$Out, [switch]$Json)

function Get-PowerPlanGuid {
    $output = powercfg /getactivescheme
    if ($output -match '([a-f0-9]{8}-[a-f0-9\-]{27})') {
        return $matches[1]
    }
    return $null
}

function Get-PowerIndex {
    param (
        [string]$Plan,
        [string]$Sub,
        [string]$Setting,
        [string]$Side
    )
    $path = "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes\$Plan\$Sub\$Setting"
    $value = Get-ItemProperty -Path $path -Name "${Side}SettingIndex" -ErrorAction SilentlyContinue
    if ($value) {
        return [int]$value."${Side}SettingIndex"
    }
    return $null
}


function Get-SideState {
    param (
        [object]$Ac,
        [object]$Dc,
        [int]$Target
    )
    if ($Ac -eq $null -and $Dc -eq $null) {
        return 'unknown'
    }
    if ($Ac -eq $Target -and $Dc -eq $Target) {
        return 'on'
    }
    if ($Ac -ne $Target -and $Dc -ne $Target) {
        return 'off'
    }
    return 'partial'
}

function New-TweakRow {
    param([string]$Id, [string]$Group, [string]$Name, [object]$Current, [object]$Recommended, [string]$State, [bool]$UndoReady, [bool]$NeedsAdmin, [string]$Why, [string]$Area = 'tune')
    return [ordered]@{ id = $Id; group = $Group; area = $Area; name = $Name; current = $Current; recommended = $Recommended; state = $State; undo_ready = $UndoReady; needs_admin = $NeedsAdmin; why = $Why }
}

function Get-PowerTweakRow {
    param([string]$Id, [string]$Name, [string]$Setting, [int]$Target, [string]$RevertFile, [string]$Why)
    $sub = '54533251-82be-4824-96c1-47b60b740d00'
    $plan = Get-PowerPlanGuid
    $ac, $dc = $null, $null
    if ($plan) {
        $ac = Get-PowerIndex -Plan $plan -Sub $sub -Setting $Setting -Side 'AC'
        $dc = Get-PowerIndex -Plan $plan -Sub $sub -Setting $Setting -Side 'DC'
    }
    $acStr = if ($ac -eq $null) { 'not stored' } else { "$ac%" }
    $dcStr = if ($dc -eq $null) { 'not stored' } else { "$dc%" }
    $current = if ($ac -eq $null -and $dc -eq $null) { $null } else { "AC $acStr / DC $dcStr" }
    $state = Get-SideState -Ac $ac -Dc $dc -Target $Target
    return New-TweakRow -Id $Id -Group 'speed' -Name $Name -Current $current -Recommended "$Target%" -State $state -UndoReady (Test-Path -LiteralPath $RevertFile) -NeedsAdmin $true -Why $Why
}

function Get-NicTweakRow {
    param([object]$Pending, [int]$Total, [bool]$UndoReady)
    if ($Pending -eq $null) {
        $current = $null
        $state = 'unknown'
    } else {
        $done = $Total - $Pending
        $current = "$done of $Total at target"
        $state = if ($Pending -eq 0) { 'on' } elseif ($Pending -eq $Total) { 'off' } else { 'partial' }
    }
    return New-TweakRow -Id 'nic' -Group 'speed' -Name 'Network adapter tuning' -Current $current -Recommended "$Total of $Total at target" -State $state -UndoReady $UndoReady -NeedsAdmin $true -Why 'TCP autotuning, RSS, RSC, throttling index and NIC power saving set for steady throughput.'
}

function Get-GameModeTweakRow {
    param([string]$TaskName, [bool]$UndoReady)
    $current, $state = $null, 'unknown'
    try {
        $t = Get-ScheduledTask -TaskName $TaskName -ErrorAction Stop
        $current = 'watcher installed'
        $state = 'on'
    } catch [Microsoft.PowerShell.Cmdletization.Cim.CimJobException] {
        $current = 'not installed'
        $state = 'off'
    } catch {
        $current = $null
        $state = 'unknown'
    }
    return New-TweakRow -Id 'game-mode' -Group 'gaming' -Name 'Game mode watcher' -Current $current -Recommended 'watcher installed' -State $state -UndoReady $UndoReady -NeedsAdmin $true -Why 'Pauses listed background apps and services while a game runs, then restores them.'
}

function Import-NetLogic {
    param([string]$ScriptPath)
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($ScriptPath, [ref]$null, [ref]$null)
    $fn = $ast.FindAll({$args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] -and ($args[0].Name -eq 'Get-PendingNetworkChanges')}, $true) | Select-Object -First 1
    if ($null -eq $fn) { throw 'network logic not found in 01-network-tune.ps1' }
    $assign = $ast.FindAll({$args[0] -is [System.Management.Automation.Language.AssignmentStatementAst] -and ($args[0].Left.Extent.Text -eq '$staged')}, $true) | Select-Object -First 1
    if ($null -eq $assign) { throw 'network logic not found in 01-network-tune.ps1' }
    return @{ FnText = $fn.Extent.Text; Staged = @(& ([scriptblock]::Create($assign.Right.Extent.Text))) }
}

function Get-TcpLabel {
    param([string[]]$Lines, [string]$Label)
    foreach ($line in $Lines) {
        if ($line.Contains($Label)) {
            return $line.Split(':')[1].Trim()
        }
    }
    return $null
}

function Get-NicSnapshot {
    param([object[]]$Staged)
    $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1
    if ($null -eq $route) { return $null }
    $name = (Get-NetAdapter -InterfaceIndex $route.ifIndex -ErrorAction SilentlyContinue).Name
    if ([string]::IsNullOrEmpty($name)) { return $null }
    $g = @(netsh int tcp show global)
    $pm = Get-NetAdapterPowerManagement -Name $name -ErrorAction SilentlyContinue
    $power = $null
    if ($pm) { $power = [string]$pm.AllowComputerToTurnOffDevice }
    $adv = @{}
    foreach ($s in $Staged) {
        $p = Get-NetAdapterAdvancedProperty -Name $name -DisplayName $s.Name -ErrorAction SilentlyContinue
        if ($p) { $adv[$s.Name] = $p.DisplayValue }
    }
    return @{ AutoTuning = Get-TcpLabel $g 'Receive Window Auto-Tuning Level'; Rss = Get-TcpLabel $g 'Receive-Side Scaling State'; Rsc = Get-TcpLabel $g 'Receive Segment Coalescing State'; ThrottlingIndex = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -ErrorAction SilentlyContinue).NetworkThrottlingIndex; NicPowerDown = $power; Advanced = $adv }
}

function Get-NicPendingCount {
    param([hashtable]$Snapshot,[object[]]$Staged)
    if ($null -eq $Snapshot) {
        return @{ Pending = $null; Total = 0 }
    }
    $p = @(Get-PendingNetworkChanges -Current $Snapshot -Staged $Staged)
    $total = 4 + $Snapshot.Advanced.Count
    if ($null -ne $Snapshot.NicPowerDown) {
        $total++
    }
    return @{ Pending = $p.Count; Total = $total }
}

function Get-DohState {
    param([object[]]$Flags)
    if ($null -eq $Flags -or @($Flags).Count -eq 0) { return 'unknown' }
    if (@($Flags | Where-Object { $null -eq $_ }).Count -gt 0) { return 'unknown' }
    $on = @($Flags | Where-Object { $_ -eq $true }).Count
    if ($on -eq @($Flags).Count) { return 'on' }
    if ($on -eq 0) { return 'off' }
    return 'partial'
}

function Get-DnsTweakRow {
    param([object[]]$Flags, [bool]$UndoReady)
    $state = Get-DohState -Flags $Flags
    if ($state -eq 'unknown') { $current = $null; $total = 2 } else { $total = @($Flags).Count; $on = @($Flags | Where-Object { $_ -eq $true }).Count; $current = "$on of $total resolvers upgrade to DoH" }
    New-TweakRow -Id 'dns' -Group 'network' -Area 'net' -Name 'Encrypted DNS (DoH)' -Current $current -Recommended "$total of $total resolvers upgrade to DoH" -State $state -UndoReady $UndoReady -NeedsAdmin $true -Why 'Sends DNS lookups to 1.1.1.1 and 1.0.0.1 over HTTPS, so your provider cannot read the names you look up.'
}

function Get-PrivacyTweakRow {
    param([bool]$KeyReadable, [object]$Value, [bool]$UndoReady)

    if (-not $KeyReadable) {
        $current = $null
        $state = 'unknown'
    } elseif ($null -eq $Value) {
        $current = 'not set (websites can read the language list)'
        $state = 'off'
    } elseif ($KeyReadable -and $Value -ne $null) {
        $parsed = 0
        if ($Value -is [array] -or [int]::TryParse([string]$Value, [ref]$parsed) -eq $false) {
            $current = $null
            $state = 'unknown'
        } elseif ($parsed -eq 1) {
            $current = 'language list hidden from websites'
            $state = 'on'
        } else {
            $current = 'websites can read the language list'
            $state = 'off'
        }
    } else {
        $current = $null
        $state = 'unknown'
    }

    New-TweakRow -Id 'privacy' -Group 'network' -Area 'net' -Name 'Hide language list from websites' -Current $current -Recommended 'language list hidden from websites' -State $state -UndoReady $UndoReady -NeedsAdmin $false -Why 'Stops websites reading the full list of your display languages, which is used to tell visitors apart.'
}

function Get-DohFlags {
    # Test stub (VERA-1997): WTCLI_STUB_DIR points at a fixture dir; doh.txt present = both resolvers on. Real run never sets it.
    if ($env:WTCLI_STUB_DIR) {
        $on = Test-Path -LiteralPath (Join-Path $env:WTCLI_STUB_DIR 'doh.txt')
        return ,@($on, $on)
    }
    try {
        $flags = @();
        foreach ($s in '1.1.1.1','1.0.0.1') {
            $d = Get-DnsClientDohServerAddress -ServerAddress $s -ErrorAction Stop;
            if ($null -eq $d -or $null -eq $d.PSObject.Properties['AutoUpgrade'] -or $null -eq $d.AutoUpgrade) {
                return $null
            }
            $flags += [bool]$d.AutoUpgrade
        }
        return ,$flags
    }
    catch {
        return $null
    }
}

function Get-PrivacyReading {
    # Test stub (VERA-1997): applied.txt in the fixture dir = opt-out on (1), absent = 0.
    if ($env:WTCLI_STUB_DIR) {
        $v = 0
        if (Test-Path -LiteralPath (Join-Path $env:WTCLI_STUB_DIR 'applied.txt')) { $v = 1 }
        return @{ KeyReadable = $true; Value = $v }
    }
    try {
        $p = Get-ItemProperty -LiteralPath 'HKCU:\Control Panel\International\User Profile' -ErrorAction Stop;
        return @{ KeyReadable = $true; Value = $p.HttpAcceptLanguageOptOut }
    }
    catch {
        return @{ KeyReadable = $false; Value = $null }
    }
}

function Get-TuneList {
    param([string]$Root)
    $scripts = Join-Path $Root 'scripts'
    $rows = @()
    $rows += Get-PowerTweakRow -Id 'power-min' -Name 'Power minimum state' -Setting '893dee8e-2bef-41e0-89c6-b55d0929964c' -Target 0 -RevertFile (Join-Path $scripts '02-power-tune-revert.ps1') -Why 'Lets the CPU idle down fully; boost handles load.'
    $rows += Get-PowerTweakRow -Id 'core-unpark' -Name 'Keep all CPU cores unparked' -Setting '0cc5b647-c1df-4637-891a-dec35c318583' -Target 100 -RevertFile (Join-Path $scripts '08-core-unpark-revert.ps1') -Why 'Stops Windows parking cores, which cuts wake-up stutter in games.'
    $logic = Import-NetLogic -ScriptPath (Join-Path $scripts '01-network-tune.ps1')
    . ([scriptblock]::Create($logic.FnText))
    $c = Get-NicPendingCount -Snapshot (Get-NicSnapshot -Staged $logic.Staged) -Staged $logic.Staged
    $rows += Get-NicTweakRow -Pending $c.Pending -Total $c.Total -UndoReady (Test-Path -LiteralPath (Join-Path $scripts '01-network-tune-revert.ps1'))
    $rows += Get-GameModeTweakRow -TaskName 'windows-tune game mode' -UndoReady (Test-Path -LiteralPath (Join-Path $scripts '09-game-mode-watcher-revert.ps1'))
    $rows += Get-DnsTweakRow -Flags (Get-DohFlags) -UndoReady (Test-Path -LiteralPath (Join-Path $Root 'privacy\dns-encrypt-revert.ps1'))
    $privacyReading = Get-PrivacyReading
    $rows += Get-PrivacyTweakRow -KeyReadable $privacyReading.KeyReadable -Value $privacyReading.Value -UndoReady (Test-Path -LiteralPath (Join-Path $Root 'privacy\privacy-tune-revert.ps1'))
    return $rows
}

function Write-Result {
    param(
    [object]$Object,
    [int]$Code
    )
    $json = $Object | ConvertTo-Json -Depth 6 -Compress
    if ($Out) {
        Set-Content -LiteralPath $Out -Value $json -Encoding UTF8
    }
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    [Console]::Out.Write($json)
    exit $Code
}

function Get-AdvisorProcesses {
    param([int]$Top)
    $processes = Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First $Top
    $result = @()
    foreach ($p in $processes) {
        $path = try { $p.Path } catch { $null }
        $company = try { $p.Company } catch { $null }
        $result += [ordered]@{
            name = $p.ProcessName
            pid = $p.Id
            ram_mb = [math]::Round($p.WorkingSet64 / 1MB, 1)
            handles = $p.HandleCount
            path = $path
            company = $company
        }
    }
    return $result
}

function Get-AdvisorServices {
    $services = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue
    if (-not $services) {
        return @()
    }
    $result = @()
    foreach ($s in $services) {
        $result += [ordered]@{
            name = $s.Name
            display = $s.DisplayName
            state = $s.State
            start = $s.StartMode
            path = $s.PathName
        }
    }
    return $result
}

function Get-AdvisorDrivers {
    $drivers = Get-CimInstance Win32_SystemDriver -ErrorAction SilentlyContinue
    if (-not $drivers) {
        return @()
    }
    $result = @()
    foreach ($d in $drivers | Where-Object { $_.State -eq 'Running' }) {
        $result += [ordered]@{
            name = $d.Name
            display = $d.DisplayName
            start = $d.StartMode
            path = $d.PathName
        }
    }
    return $result
}

function Get-ApprovedState {
    param([string]$ApprovedKey,[string]$Name)
    $v = (Get-ItemProperty -LiteralPath $ApprovedKey -Name $Name -ErrorAction SilentlyContinue).$Name
    if ($null -eq $v -or $v.Length -lt 1) { return 'enabled' }
    if ($v[0] % 2 -eq 1) { return 'disabled' } else { return 'enabled' }
}

function Get-RunKeyEntries {
    param([string]$Hive,[string]$RunKey,[string]$ApprovedKey,[string]$Scope)
    $path = "$Hive\$RunKey"
    $item = Get-Item -LiteralPath $path -ErrorAction SilentlyContinue
    if ($null -eq $item) { return @() }
    $result = @()
    foreach ($n in $item.GetValueNames()) {
        if ([string]::IsNullOrEmpty($n)) { continue }
        $cmd = [string]$item.GetValue($n)
        $state = Get-ApprovedState -ApprovedKey "$Hive\$ApprovedKey" -Name $n
        $result += [ordered]@{ kind = 'run'; scope = $Scope; name = $n; command = $cmd; location = $path; state = $state }
    }
    return $result
}

function Get-AdvisorStartup {
    $result = @()
    $approvedRun = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    $approvedRun32 = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'
    $result += Get-RunKeyEntries -Hive 'HKCU:' -RunKey 'Software\Microsoft\Windows\CurrentVersion\Run' -ApprovedKey $approvedRun -Scope 'user'
    $result += Get-RunKeyEntries -Hive 'HKLM:' -RunKey 'Software\Microsoft\Windows\CurrentVersion\Run' -ApprovedKey $approvedRun -Scope 'machine'
    $result += Get-RunKeyEntries -Hive 'HKLM:' -RunKey 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run' -ApprovedKey $approvedRun32 -Scope 'machine'
    $folders = @(@{ Dir = [Environment]::GetFolderPath('Startup'); Hive = 'HKCU:'; Scope = 'user' }, @{ Dir = [Environment]::GetFolderPath('CommonStartup'); Hive = 'HKLM:'; Scope = 'machine' })
    foreach ($f in $folders) {
        $files = Get-ChildItem -LiteralPath $f.Dir -File -ErrorAction SilentlyContinue
        foreach ($file in $files) {
            if ($file.Name -eq 'desktop.ini') { continue }
            $state = Get-ApprovedState -ApprovedKey "$($f.Hive)\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder" -Name $file.Name
            $result += [ordered]@{ kind = 'folder'; scope = $f.Scope; name = $file.Name; command = $file.FullName; location = $f.Dir; state = $state }
        }
    }
    return $result
}

function Get-AdvisorInventory {
    # GUS-90: every row carries denied (bool) and denied_reason (string or null) from the same Test-AdvisorDenied the trims use.
    # No 09 deny list means every row is denied, so Escanor shows no trim button (fails closed). Drivers have no trim action.
    param([bool]$DenyReady)
    $procs = @(Add-DenyFields -Rows @(Get-AdvisorProcesses -Top 60) -Kind 'Process' -DenyReady $DenyReady)
    $svcs = @(Add-DenyFields -Rows @(Get-AdvisorServices) -Kind 'Service' -DenyReady $DenyReady)
    $start = @(Add-DenyFields -Rows @(Get-AdvisorStartup) -Kind 'App' -DenyReady $DenyReady)
    $drv = @(Add-DenyFields -Rows @(Get-AdvisorDrivers) -Kind 'Process' -DenyReady $DenyReady -FixedReason 'drivers have no trim action')
    [ordered]@{ ok = $true; engine = 'windows-tune'; version = $script:Version; deny_list = $DenyReady; processes = $procs; services = $svcs; startup = $start; drivers = $drv }
}

function Get-ActionTable {
    $table = @{}
    $table['tune:power-min'] = @{
        Script = 'scripts\02-power-tune.ps1'
        ArgList = @()
        Undo = 'scripts\02-power-tune-revert.ps1'
        UndoArgs = @()
        UndoAlways = $false
        Admin = $true
        Tweak = 'power-min'
    }
    $table['tune:core-unpark'] = @{
        Script = 'scripts\08-core-unpark.ps1'
        ArgList = @()
        Undo = 'scripts\08-core-unpark-revert.ps1'
        UndoArgs = @()
        UndoAlways = $false
        Admin = $true
        Tweak = 'core-unpark'
    }
    $table['tune:nic'] = @{
        Script = 'scripts\01-network-tune.ps1'
        ArgList = @()
        Undo = 'scripts\01-network-tune-revert.ps1'
        UndoArgs = @()
        UndoAlways = $false
        Admin = $true
        Tweak = 'nic'
    }
    $table['net:profile'] = $table['tune:nic']
    $table['tune:game-mode'] = @{
        Script = 'scripts\09-game-mode.ps1'
        ArgList = @('-InstallWatcher')
        Undo = 'scripts\09-game-mode.ps1'
        UndoArgs = @('-RemoveWatcher')
        UndoAlways = $true
        Admin = $true
        Tweak = 'game-mode'
    }
    $table['net:dns'] = @{
        Script = 'privacy\dns-encrypt.ps1'
        ArgList = @()
        Undo = 'privacy\dns-encrypt-revert.ps1'
        UndoArgs = @()
        UndoAlways = $false
        Admin = $true
        Tweak = 'dns'
    }
    $table['net:privacy'] = @{
        Script = 'privacy\privacy-tune.ps1'
        ArgList = @()
        Undo = 'privacy\privacy-tune-revert.ps1'
        UndoArgs = @()
        UndoAlways = $false
        Admin = $false
        Tweak = 'privacy'
    }
    return $table
}
function Test-IsAdmin {
    return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
function Invoke-Child {
    param (
        [string]$Path,
        [string[]]$ArgList
    )
    $ErrorActionPreference = 'Continue'
    $log = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Path @ArgList 2>&1 | Out-String
    $code = $LASTEXITCODE
    $tail = $log.Trim()
    if ($tail.Length -gt 400) {
        $tail = $tail.Substring($tail.Length - 400)
    }
    return @{ Code = $code; Tail = $tail }
}
function Get-Readback {
    param (
        [string]$Root,
        [hashtable]$Row
    )
    if ($Row.Tweak -eq 'dns' -or $Row.Tweak -eq 'privacy') {
        # Real state only (VERA-1997); these two need no NIC logic, so a tree without 01-network-tune still reads back.
        if ($Row.Tweak -eq 'dns') {
            $t = Get-DnsTweakRow -Flags (Get-DohFlags) -UndoReady $false
        } else {
            $pr = Get-PrivacyReading
            $t = Get-PrivacyTweakRow -KeyReadable $pr.KeyReadable -Value $pr.Value -UndoReady $false
        }
        return [string]$t.current
    }
    if ($null -ne $Row.Tweak) {
        $t = @(Get-TuneList -Root $Root | Where-Object { $_.id -eq $Row.Tweak })
        if ($t.Count -gt 0) {
            return [string]$t[0].current
        }
        return $null
    } else {
        $undoPath = Join-Path $Root $Row.Undo
        if (Test-Path -LiteralPath $undoPath) {
            return 'undo file present'
        } else {
            return 'no undo file'
        }
    }
}
function Invoke-TuneAction {
    param (
        [string]$Root,
        [string]$Key,
        [string]$Verb
    )
    $row = (Get-ActionTable)[$Key]
    if ($null -eq $row) {
        $result = [ordered]@{
            ok = $false
            changed = $false
            undo = $null
            readback = $null
            reason = "unknown action: $Key"
        }
        return @{ Result = $result; Code = 2 }
    }
    $undoPath = Join-Path $Root $row.Undo
    $undoText = $undoPath
    if ($row.UndoAlways) {
        $undoText = $undoPath + ' ' + ($row.UndoArgs -join ' ')
    }
    $before = Get-Readback -Root $Root -Row $row
    if ($row.Admin -and -not (Test-IsAdmin)) {
        $result = [ordered]@{
            ok = $false
            changed = $false
            undo = $undoText
            readback = $before
            reason = 'needs_admin'
        }
        return @{ Result = $result; Code = 3 }
    }
    if ($Verb -eq 'undo' -and -not $row.UndoAlways -and -not (Test-Path -LiteralPath $undoPath)) {
        $result = [ordered]@{
            ok = $false
            changed = $false
            undo = $null
            readback = $before
            reason = 'no undo recorded'
        }
        return @{ Result = $result; Code = 1 }
    }
    $restore = $null
    if ($Verb -eq 'apply') {
        . (Join-Path $Root 'scripts\restore-point.ps1')
        $gate = Invoke-RealRestoreGate -Preview $false
        $restore = [ordered]@{ line = (Format-RestoreLine -Gate $gate); point = $gate.point }
        if (-not $gate.ok) {
            return @{ Result = [ordered]@{ ok = $false; changed = $false; undo = $null; readback = $before; reason = ('restore point: ' + $gate.reason); restore_point = $restore }; Code = 1 }
        }
    }
    if ($Verb -eq 'apply') {
        $run = Invoke-Child -Path (Join-Path $Root $row.Script) -ArgList $row.ArgList
    } else {
        $run = Invoke-Child -Path $undoPath -ArgList $row.UndoArgs
    }
    $after = Get-Readback -Root $Root -Row $row
    $ok = ($run.Code -eq 0)
    $reason = ''
    if (-not $ok) {
        $reason = "script exit $($run.Code): $($run.Tail)"
    }
    $undoOut = $null
    if ($row.UndoAlways -or (Test-Path -LiteralPath $undoPath)) {
        $undoOut = $undoText
    }
    $result = [ordered]@{
        ok = $ok
        changed = ($before -ne $after)
        undo = $undoOut
        readback = $after
        before = $before
        reason = $reason
        restore_point = $restore
    }
    $code = 0
    if (-not $ok) {
        $code = 1
    }
    return @{ Result = $result; Code = $code }
}

function Get-PreviewWould {
    param([string]$Root,[string]$Key,[hashtable]$Row)
    if ($null -ne $Row.Tweak) {
        $t = @(Get-TuneList -Root $Root | Where-Object { $_.id -eq $Row.Tweak })
        if ($t.Count -gt 0) {
            $cur = $t[0].current
            if ($null -eq $cur) { $cur = 'unknown' }
            return "$($t[0].name): $cur -> $($t[0].recommended)"
        }
    }
    if ($Key -eq 'net:dns') {
        return 'Turn on DNS over HTTPS for 1.1.1.1 and 1.0.0.1 (AutoUpgrade = True); the resolver is not changed; writes dns-encrypt-revert.ps1 first'
    }
    if ($Key -eq 'net:privacy') {
        return 'Hide the display-language list from websites (HKCU HttpAcceptLanguageOptOut = 1); writes privacy-tune-revert.ps1 first'
    }
    return 'run ' + $Row.Script
}

function Invoke-Preview {
    param([string]$Root,[string]$Key)
    $row = (Get-ActionTable)[$Key]
    if ($null -eq $row) {
        return @{ Result = [ordered]@{ ok = $false; changed = $false; would = $null; undo_path = $null; needs_admin = $false; reason = "unknown action: $Key" }; Code = 2 }
    }
    $undoPath = Join-Path $Root $row.Undo
    if ($row.UndoAlways) { $undoPath = $undoPath + ' ' + ($row.UndoArgs -join ' ') }
    $would = $null
    $reason = ''
    try { $would = Get-PreviewWould -Root $Root -Key $Key -Row $row } catch { $reason = $_.Exception.Message }
    return @{ Result = [ordered]@{ ok = ($reason -eq ''); changed = $false; would = $would; undo_path = $undoPath; needs_admin = [bool]$row.Admin; reason = $reason }; Code = 0 }
}

function Test-AdvisorDenied {
    param (
        [string]$Name,
        [string]$Kind
    )
    $r = Test-GameModeProtected -Name $Name -Kind $Kind
    if ($null -ne $r) {
        return $r
    }
    $n = ([string]$Name).Trim().ToLowerInvariant() -replace '\.exe$', ''
    $extra = @('*bitwarden*','claude','*ollama*','llama-server','windowsterminal','wt','openconsole','msmpeng','securityhealthsystray','vgc','vgk','*vanguard*')
    foreach ($p in $extra) {
        if ($n -like $p) {
            return "a live desk, local model or security app ($n)"
        }
    }
    return $null
}
function Get-CommandLeaf {
    param(
        [string]$Command
    )

    $c = ([string]$Command).Trim()
    if ($c -eq '') {
        return $null
    }

    if ($c -like '"*') {
        $end = $c.IndexOf([char]34, 1)
        if ($end -lt 1) {
            $exe = $c.Substring(1)
        }
        else {
            $exe = $c.Substring(1, $end - 1)
        }
    }
    else {
        $sp = $c.IndexOf(" ")
        if ($sp -lt 0) {
            $exe = $c
        }
        else {
            $exe = $c.Substring(0, $sp)
        }
    }

    try {
        $leaf = [System.IO.Path]::GetFileNameWithoutExtension($exe)
    }
    catch {
        return $null
    }

    if ($leaf -eq '') {
        return $null
    }
    else {
        return $leaf
    }
}

function Get-DenyReason {
    param([string]$Name, [string]$Kind, [string]$Command, [bool]$DenyReady)
    if (-not $DenyReady) {
        return 'deny list unavailable; every trim is refused'
    }
    $r = Test-AdvisorDenied -Name $Name -Kind $Kind
    if ($null -ne $r) {
        return [string]$r
    }
    if ($Command -ne "") {
        $leaf = Get-CommandLeaf -Command $Command
        if ($null -ne $leaf) {
            $r = Test-AdvisorDenied -Name $leaf -Kind $Kind
            if ($null -ne $r) {
                return [string]$r
            }
        }
    }
    return $null
}

function Add-DenyFields {
    param([object[]]$Rows, [string]$Kind, [bool]$DenyReady, [string]$FixedReason)
    $result = @()
    foreach ($row in $Rows) {
        $copy = [ordered]@{}
        foreach ($k in $row.Keys) {
            $copy[$k] = $row[$k]
        }
        if ($FixedReason -ne "") {
            $reason = $FixedReason
        }
        else {
            $reason = Get-DenyReason -Name ([string]$row['name']) -Kind $Kind -Command ([string]$row['command']) -DenyReady $DenyReady
        }
        $copy['denied'] = ($null -ne $reason)
        $copy['denied_reason'] = $reason
        $result += ,$copy
    }
    return $result
}

function Get-UndoPath {
    return Join-Path $env:LOCALAPPDATA 'windows-tune\advisor-undo.json'
}
function Read-UndoStore {
    $p = Get-UndoPath
    $store = @{}
    if (-not (Test-Path -LiteralPath $p)) {
        return $store
    }
    $obj = Get-Content -LiteralPath $p -Raw | ConvertFrom-Json
    foreach ($prop in $obj.PSObject.Properties) {
        $store[$prop.Name] = $prop.Value
    }
    return $store
}
function Save-UndoStore {
    param (
        [hashtable]$Store
    )
    $p = Get-UndoPath
    $dir = Split-Path -Parent $p
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    Set-Content -LiteralPath $p -Value ($Store | ConvertTo-Json -Depth 5) -Encoding UTF8
}
function Save-UndoRecord {
    param (
        [string]$Key,
        [hashtable]$Record
    )
    $s = Read-UndoStore
    $s[$Key] = $Record
    Save-UndoStore -Store $s
    $back = Read-UndoStore
    return ($back.ContainsKey($Key) -and ([string]$back[$Key].name -eq [string]$Record.name))
}
function Remove-UndoRecord {
    param (
        [string]$Key
    )
    $s = Read-UndoStore
    $s.Remove($Key) | Out-Null
    Save-UndoStore -Store $s
}
function Find-StartupEntry {
    param (
        [string]$Name
    )
    $pairs = @(
        @{
            Run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
            Approved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
            Admin = $false
        },
        @{
            Run = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'
            Approved = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
            Admin = $true
        }
    )
    foreach ($pair in $pairs) {
        $v = (Get-ItemProperty -LiteralPath $pair.Run -Name $Name -ErrorAction SilentlyContinue).$Name
        if ($null -ne $v) {
            return @{
                Run = $pair.Run
                Approved = $pair.Approved
                Admin = $pair.Admin
                Command = [string]$v
            }
        }
    }
    return $null
}
function New-AdvisorResult {
    param (
        [bool]$Ok,
        [bool]$Changed,
        $Undo,
        $Readback,
        [string]$Reason,
        [int]$Code
    )
    return @{
        Result = [ordered]@{
            ok = $Ok
            changed = $Changed
            undo = $Undo
            readback = $Readback
            reason = $Reason
        }
        Code = $Code
    }
}
function Invoke-StartupToggle {
    param (
        [string]$Name,
        [ValidateSet('disable-startup','enable-startup')][string]$Verb
    )
    $deny = Test-AdvisorDenied -Name $Name -Kind 'App'
    if ($null -ne $deny) {
        return New-AdvisorResult $false $false $null $null "refused: $deny" 4
    }
    $e = Find-StartupEntry -Name $Name
    if ($null -eq $e) {
        return New-AdvisorResult $false $false $null $null 'startup entry not found' 1
    }
    if ($e.Admin -and -not (Test-IsAdmin)) {
        $state = Get-ApprovedState -ApprovedKey $e.Approved -Name $Name
        return New-AdvisorResult $false $false $null $state 'needs_admin' 3
    }
    $key = 'startup:' + $Name
    $undoText = "wtcli.ps1 advisor enable-startup $Name"
    if ($Verb -eq 'disable-startup') {
        $old = (Get-ItemProperty -LiteralPath $e.Approved -Name $Name -ErrorAction SilentlyContinue).$Name
        $prior = $null
        if ($null -ne $old) {
            $prior = [Convert]::ToBase64String([byte[]]$old)
        }
        $record = @{
            kind = 'startup'
            name = $Name
            approved = $e.Approved
            prior = $prior
        }
        if (-not (Save-UndoRecord -Key $key -Record $record)) {
            return New-AdvisorResult $false $false $null $null 'undo record could not be written; nothing changed' 1
        }
        if (-not (Test-Path -LiteralPath $e.Approved)) {
            New-Item -Path $e.Approved -Force | Out-Null
        }
        New-ItemProperty -LiteralPath $e.Approved -Name $Name -Value ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) -PropertyType Binary -Force | Out-Null
        $rb = Get-ApprovedState -ApprovedKey $e.Approved -Name $Name
        return New-AdvisorResult ($rb -eq 'disabled') $true $undoText $rb '' 0
    } else {
        $s = Read-UndoStore
        if (-not $s.ContainsKey($key)) {
            $state = Get-ApprovedState -ApprovedKey $e.Approved -Name $Name
            return New-AdvisorResult $false $false $null $state 'no undo recorded' 1
        }
        $rec = $s[$key]
        if ($null -eq $rec.prior) {
            Remove-ItemProperty -LiteralPath $e.Approved -Name $Name -ErrorAction SilentlyContinue
        } else {
            $bytes = [Convert]::FromBase64String([string]$rec.prior)
            New-ItemProperty -LiteralPath $e.Approved -Name $Name -Value $bytes -PropertyType Binary -Force | Out-Null
        }
        Remove-UndoRecord -Key $key
        $rb = Get-ApprovedState -ApprovedKey $e.Approved -Name $Name
        return New-AdvisorResult $true $true $null $rb '' 0
    }
}

function Invoke-ServiceTrim {
    param([string]$Name, [string]$Verb)
        if ($Name -notmatch '^[A-Za-z0-9_.\-]{1,80}$') { return New-AdvisorResult $false $false $null $null 'invalid service name' 2 }
        $deny = Test-AdvisorDenied -Name $Name -Kind 'Service'
        if ($null -ne $deny) { return New-AdvisorResult $false $false $null $null "refused: $deny" 4 }
        $svc = Get-CimInstance Win32_Service -Filter "Name='$Name'" -ErrorAction SilentlyContinue
        if ($null -eq $svc) { return New-AdvisorResult $false $false $null $null 'service not found' 1 }
        $rb = "$($svc.StartMode), $($svc.State)"
        if (-not (Test-IsAdmin)) { return New-AdvisorResult $false $false $null $rb 'needs_admin' 3 }
        $key = 'service:' + $Name
        if ($Verb -eq 'service-manual') {
            if (-not (Save-UndoRecord -Key $key -Record @{ kind = 'service'; name = $Name; prior = [string]$svc.StartMode; was_running = ($svc.State -eq 'Running') })) { return New-AdvisorResult $false $false $null $rb 'undo record could not be written; nothing changed' 1 }
            Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue
            Set-Service -Name $Name -StartupType Manual
        } else {
            $s = Read-UndoStore
            if (-not $s.ContainsKey($key)) { return New-AdvisorResult $false $false $null $rb 'no undo recorded' 1 }
            $rec = $s[$key]
            $type = [string]$rec.prior
            if ($type -eq 'Auto') { $type = 'Automatic' }
            Set-Service -Name $Name -StartupType $type
            if ($rec.was_running) { Start-Service -Name $Name -ErrorAction SilentlyContinue }
            Remove-UndoRecord -Key $key
        }
        $after = Get-CimInstance Win32_Service -Filter "Name='$Name'"
        $undo = $null
        if ($Verb -eq 'service-manual') { $undo = "wtcli.ps1 advisor service-restore $Name" }
        return New-AdvisorResult $true $true $undo "$($after.StartMode), $($after.State)" '' 0
    }

function Invoke-ProcessStop {
    param([string]$Target)
    $procId = 0
    if (-not [int]::TryParse($Target, [ref]$procId)) { return New-AdvisorResult $false $false $null $null 'stop needs a process id' 2 }
    $p = Get-Process -Id $procId -ErrorAction SilentlyContinue
    if ($null -eq $p) { return New-AdvisorResult $false $false $null $null 'process not found' 1 }
    $deny = Test-AdvisorDenied -Name $p.ProcessName -Kind 'Process'
    if ($null -ne $deny) { return New-AdvisorResult $false $false $null 'running' "refused: $deny" 4 }
    $path = $null
    try { $path = $p.Path } catch { $path = $null }
    $key = 'process:' + $p.ProcessName
    if (-not (Save-UndoRecord -Key $key -Record @{ kind = 'process'; name = $p.ProcessName; path = $path })) { return New-AdvisorResult $false $false $null 'running' 'undo record could not be written; nothing changed' 1 }
    Stop-Process -Id $procId -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
    $still = $null -ne (Get-Process -Id $procId -ErrorAction SilentlyContinue)
    $rb = 'stopped'
    if ($still) { $rb = 'running' }
    return New-AdvisorResult (-not $still) (-not $still) "wtcli.ps1 advisor start $($p.ProcessName)" $rb '' 0
}

function Invoke-ProcessStart {
    param([string]$Name)
    $key = 'process:' + $Name
    $s = Read-UndoStore
    if (-not $s.ContainsKey($key)) { return New-AdvisorResult $false $false $null $null 'no undo recorded' 1 }
    $path = [string]$s[$key].path
    if ([string]::IsNullOrEmpty($path) -or -not (Test-Path -LiteralPath $path)) { return New-AdvisorResult $false $false $null $null 'recorded path is missing' 1 }
    Start-Process -FilePath $path
    Remove-UndoRecord -Key $key
    return New-AdvisorResult $true $true $null 'started' '' 0
}

function Invoke-AdvisorAction {
    param([string]$Verb, [string]$Target)
    if ([string]::IsNullOrEmpty($Target)) {
        return New-AdvisorResult $false $false $null $null 'pick exactly one item: a target is required' 2
    }
    switch ($Verb) {
        'disable-startup' { return Invoke-StartupToggle -Name $Target -Verb $Verb }
        'enable-startup' { return Invoke-StartupToggle -Name $Target -Verb $Verb }
        'service-manual' { return Invoke-ServiceTrim -Name $Target -Verb $Verb }
        'service-restore' { return Invoke-ServiceTrim -Name $Target -Verb $Verb }
        'stop' { return Invoke-ProcessStop -Target $Target }
        'start' { return Invoke-ProcessStart -Name $Target }
        default { return New-AdvisorResult $false $false $null $null "unknown advisor action: $Verb" 2 }
    }
}

function Get-FunctionText {
    param (
        [string]$Path,
        [string]$Name
    )
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$null, [ref]$null)
    $fn = $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $Name }, $true) | Select-Object -First 1
    if ($null -eq $fn) {
        throw "function $Name not found in $Path; refusing to act without the deny list"
    }
    return $fn.Extent.Text
}

function Get-ContractAreas {
    param([string[]]$Keys)
    $result = [ordered]@{
        tune = @()
        net = @()
    }
    foreach ($key in $Keys) {
        if ($key -match '^(tune|net):(.+)$') {
            $area = $matches[1]
            $id = $matches[2]
            $result[$area] += $id
        }
    }
    $result.tune = @($result.tune | Sort-Object)
    $result.net = @($result.net | Sort-Object)
    return $result
}

function Get-ContractResult {
    param([string]$Version, [string[]]$Keys)
    return [ordered]@{
        ok = $true
        engine = 'windows-tune'
        version = $Version
        areas = (Get-ContractAreas -Keys $Keys)
        verbs = @('preview','apply','undo')
    }
}

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$version = (Get-Content -LiteralPath (Join-Path $root 'VERSION') -TotalCount 1).Trim()
# The contract lists lowercase ids only, so a case variant (NIC, Tune, APPLY) is refused, never quietly accepted (VERA-1909 review)
$cased = "$Area $Action $Target"
if (($Area -eq 'tune' -or $Area -eq 'net') -and
    ($cased -cne $cased.ToLowerInvariant())) {
    Write-Result ([ordered]@{ ok = $false; reason = 'unknown command: names are lowercase' }) 2
}
try {
    if ($Area -eq 'tune' -and $Action -eq 'list') {
        $rows = @(Get-TuneList -Root $root)
        Write-Result ([ordered]@{ ok = $true; engine = 'windows-tune'; version = $version; tweaks = $rows }) 0
    } elseif ($Area -eq 'advisor' -and $Action -eq 'inventory') { $denyReady = $true; try { . ([scriptblock]::Create((Get-FunctionText -Path (Join-Path $root 'scripts\09-game-mode.ps1') -Name 'Test-GameModeProtected'))) } catch { $denyReady = $false }; Write-Result (Get-AdvisorInventory -DenyReady $denyReady) 0 } elseif (($Area -eq 'tune' -or $Area -eq 'net') -and ($Action -eq 'apply' -or $Action -eq 'undo')) { $r = Invoke-TuneAction -Root $root -Key ($Area + ':' + $Target) -Verb $Action; Write-Result $r.Result $r.Code } elseif (($Area -eq 'tune' -or $Area -eq 'net') -and $Action -eq 'preview') { $r = Invoke-Preview -Root $root -Key ($Area + ':' + $Target); Write-Result $r.Result $r.Code } elseif ($Area -eq 'advisor' -and $Action -ne 'inventory') { . ([scriptblock]::Create((Get-FunctionText -Path (Join-Path $root 'scripts\09-game-mode.ps1') -Name 'Test-GameModeProtected'))); $r = Invoke-AdvisorAction -Verb $Action -Target $Target; Write-Result $r.Result $r.Code } elseif ($Area -eq 'contract') { if ($Json) { Write-Result (Get-ContractResult -Version $version -Keys @((Get-ActionTable).Keys)) 0 } else { Write-Result ([ordered]@{ ok = $false; reason = 'contract needs -Json' }) 2 } } else {
        Write-Result ([ordered]@{ ok = $false; reason = "unknown command: $Area $Action" }) 2
    }
} catch {
    Write-Result ([ordered]@{ ok = $false; reason = $_.Exception.Message }) 1
}
