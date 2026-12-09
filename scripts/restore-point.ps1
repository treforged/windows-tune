# Restore point before any change (VERA-1908). Dot-sourced by wtcli.ps1 and windows-tune.ps1; defines functions only, runs nothing.
# Fails closed: if System Protection cannot be read, or the restore point cannot be made and read back, the caller stops and changes nothing.
# Drafted by local/cloud free LLMs (see commit body); reviewed and run by the builder.

function Get-ProtectionState {
    param($Reading)
    if ($Reading -eq $null) { return 'unknown' }
    if ($Reading.DisableSR -eq 1) { return 'off' }
    if ($Reading.ShadowMaxBytes -eq $null) { return 'unknown' }
    if ($Reading.ShadowMaxBytes -gt 0) { return 'on' }
    return 'off'
}

function Get-NewestPoint {
    param($Points, [datetime]$Now)
    if ($Points -eq $null -or $Points.Count -eq 0) { return $null }
    $highestPoint = $Points | Sort-Object { $_.SequenceNumber } -Descending | Select-Object -First 1
    try {
        $created = [System.Management.ManagementDateTimeConverter]::ToDateTime($highestPoint.CreationTime)
        $age = ($Now - $created).TotalHours
        if ($age -lt 0) { $age = $null }
        else { $age = [math]::Round($age, 1) }
        return [PSCustomObject]@{ Seq = $highestPoint.SequenceNumber; Name = $highestPoint.Description; AgeHours = $age }
    } catch {
        return [PSCustomObject]@{ Seq = $highestPoint.SequenceNumber; Name = $highestPoint.Description; AgeHours = $null }
    }
}

function Resolve-RestorePlan {
    param(
        [string]$Protection,
        [bool]$Preview
    )
    if ($Preview) { return 'skip-preview' }
    if ($Protection -eq 'on') { return 'create' }
    if ($Protection -eq 'off') { return 'enable-then-create' }
    return 'stop'
}

function New-TuneRestorePoint {
    param([scriptblock]$Enable, [scriptblock]$Create, [scriptblock]$List, [string]$Plan, [datetime]$Now)
    $result = [PSCustomObject]@{ ok = $false; seq = $null; name = $null; ageHours = $null; created = $false; enabledNow = $false; reason = '' }
    try { $before = Get-NewestPoint -Points (& $List) -Now $Now } catch { $result.reason = 'could not read restore points: ' + $_.Exception.Message; return $result }
    if ($Plan -eq 'enable-then-create') { try { & $Enable; $result.enabledNow = $true } catch { $result.reason = 'could not turn on System Protection: ' + $_.Exception.Message; return $result } }
    $createErr = ''
    try { & $Create } catch { $createErr = $_.Exception.Message }
    try { $after = Get-NewestPoint -Points (& $List) -Now $Now } catch { $result.reason = 'could not read the restore point back: ' + $_.Exception.Message; return $result }
    if ($after -and ($null -eq $before -or $after.Seq -gt $before.Seq)) { $result.ok = $true; $result.created = $true; $result.seq = $after.Seq; $result.name = $after.Name; $result.ageHours = $after.AgeHours; return $result }
    if ($after -and $after.AgeHours -ne $null -and $after.AgeHours -lt 24 -and -not $createErr) { $result.ok = $true; $result.created = $false; $result.seq = $after.Seq; $result.name = $after.Name; $result.ageHours = $after.AgeHours; return $result }
    $result.reason = 'no new restore point was created'
    if ($createErr) { $result.reason += ': ' + $createErr }
    if ($after) { $result.seq = $after.Seq; $result.name = $after.Name; $result.ageHours = $after.AgeHours }
    return $result
}

function Get-ProtectionReading {
    $disableSR = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' -Name DisableSR -ErrorAction SilentlyContinue).DisableSR
    $sysVolID = (Get-CimInstance -ClassName Win32_Volume -Filter ("DriveLetter='" + $env:SystemDrive + "'")).DeviceID
    if (-not $sysVolID) { throw 'system drive volume not found' }
    $shadowMax = $null
    try {
        $stores = Get-CimInstance -ClassName Win32_ShadowStorage -ErrorAction Stop
        $matches = $stores | Where-Object { $_.Volume.DeviceID -eq $sysVolID }
        if ($matches) {
            $shadowMax = [int64]($matches | Measure-Object -Property MaxSpace -Maximum).Maximum
        } else {
            $shadowMax = 0
        }
    } catch {
        $shadowMax = $null
    }
    return @{ DisableSR = if ($null -ne $disableSR) { [int]$disableSR } else { $null }; ShadowMaxBytes = $shadowMax }
}

function Invoke-RestoreGate {
    param(
        [bool]$Preview,
        [scriptblock]$Read,
        [scriptblock]$Enable,
        [scriptblock]$Create,
        [scriptblock]$List,
        [datetime]$Now
    )

    $reading = $null
    $readErr = ''
    try {
        $reading = & $Read
    }
    catch {
        $readErr = $_.Exception.Message
    }

    $state = Get-ProtectionState -Reading $reading
    $plan = Resolve-RestorePlan -Protection $state -Preview $Preview

    if ($plan -eq 'skip-preview') {
        return [PSCustomObject]@{
            ok = $true
            skipped = $true
            plan = $plan
            point = $null
            reason = ''
        }
    }

    if ($plan -eq 'stop') {
        $reason = 'System Protection could not be read, so no restore point was made. Nothing was changed. Run this elevated (as administrator).'
        if ($readErr) {
            $reason += ' (' + $readErr + ')'
        }
        return [PSCustomObject]@{
            ok = $false
            skipped = $false
            plan = $plan
            point = $null
            reason = $reason
        }
    }

    $point = New-TuneRestorePoint -Enable $Enable -Create $Create -List $List -Plan $plan -Now $Now
    return [PSCustomObject]@{
        ok = $point.ok
        skipped = $false
        plan = $plan
        point = $point
        reason = $point.reason
    }
}

function Format-RestoreLine {
    param($Gate)
    if ($Gate.skipped) { return 'Preview: no restore point made.' }
    if (-not $Gate.ok) { return 'STOPPED, nothing was changed. ' + $Gate.reason + ' To make one by hand, open System Protection (SystemPropertiesProtection) and press Create.' }
    $prefix = if ($Gate.point.enabledNow) { 'System Protection was off and has been turned on. ' } else { '' }
    if ($Gate.point.created) { return $prefix + 'Restore point ' + $Gate.point.seq + ': ' + $Gate.point.name + ' (just made). Roll back: run rstrui.exe' }
    return $prefix + 'Windows allows one restore point per 24 hours, so the newest one was kept: ' + $Gate.point.seq + ': ' + $Gate.point.name + ' (' + $Gate.point.ageHours + ' hours old). Roll back: run rstrui.exe'
}

function Invoke-RealRestoreGate {
    param([bool]$Preview)
    $args2 = @{
        Preview = $Preview
        Read = { Get-ProtectionReading }
        Enable = { Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction Stop }
        Create = { Checkpoint-Computer -Description ('windows-tune ' + (Get-Date -Format 'yyyy-MM-dd HH:mm')) -RestorePointType MODIFY_SETTINGS -ErrorAction Stop }
        List = { @(Get-ComputerRestorePoint -ErrorAction Stop) }
        Now = (Get-Date)
    }
    return Invoke-RestoreGate @args2
}
