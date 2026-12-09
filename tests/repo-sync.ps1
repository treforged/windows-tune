<#
.SYNOPSIS
    Is the repo the one current copy? Fails when an installed copy differs from repo HEAD.

.DESCRIPTION
    VERA-1907 part 1. Compares every file of repo HEAD (git archive, so only
    committed content) with each target folder: the installed copy
    (%ProgramFiles%\windows-tune) and the folder named by ESCANOR_WT_DIR (the
    engine Escanor resolves) when that variable is set. Also fails when
    `git status --porcelain` is not empty or origin/main...HEAD is not 0/0.
    Reads only. Writes nothing outside a temp folder it removes.

    Exit 0 same, 1 any difference (or dirty tree, or not 0/0), 2 the check
    could not run or examined 0 files (a missing target is a SKIP line, never
    a pass). The last output line names how many files were examined.
    -Exclude takes wildcards on relative paths (for runtime files an install
    creates). -SkipGit skips the git half. -SkipLive skips the notice below.

    WHAT THIS CAN SEE: file contents of the folders it is pointed at, against
    committed HEAD, and the repo's git state.
    WHAT THIS CANNOT SEE:
      - A registry value, service or task Tre changed by hand outside any
        script. No file holds it, so nothing here can compare it.
      - Values kept out of the public repo on purpose (machine-specific
        settings). They are absent from HEAD by design.
      - Anything in a folder it was not pointed at.
    LIVE STATE HALF: `wtcli.ps1 tune list` (current vs recommended) is run
    read-only and every row whose state is not `on` is printed as a NOTICE.
    A notice never changes the exit code: a setting that is off may be a
    choice. An unreadable list is also a NOTICE, not a pass of that half.
#>
param(
    [string]$Repo = (Split-Path -Parent $PSScriptRoot),
    [string[]]$Target,
    [string[]]$Exclude = @(),
    [switch]$SkipGit,
    [switch]$SkipLive
)

function Get-FileHashMap {
    param(
        [string]$Dir,
        [string[]]$Exclude = @()
    )

    $map = New-Object System.Collections.Hashtable ([System.StringComparer]::OrdinalIgnoreCase)
    $root = (Resolve-Path -LiteralPath $Dir).Path.TrimEnd('\')

    foreach ($f in Get-ChildItem -LiteralPath $root -Recurse -File -Force) {
        $rel = $f.FullName.Substring($root.Length).TrimStart('\')
        if ($rel.StartsWith('.git\', [System.StringComparison]::OrdinalIgnoreCase)) {
            continue
        }
        $excludeMatch = $false
        foreach ($pattern in $Exclude) {
            if ($rel -like $pattern) {
                $excludeMatch = $true
                break
            }
        }
        if ($excludeMatch) {
            continue
        }
        $map[$rel] = (Get-FileHash -Algorithm SHA256 -LiteralPath $f.FullName).Hash.ToUpperInvariant()
    }

    return $map
}

function Compare-HashMaps {
    param(
        [hashtable]$Expected,
        [hashtable]$Actual
    )
    $missing = @($Expected.Keys | Where-Object { $_ -notin $Actual.Keys } | Sort-Object)
    $extra = @($Actual.Keys | Where-Object { $_ -notin $Expected.Keys } | Sort-Object)
    $commonKeys = $Expected.Keys | Where-Object { $Actual.Keys -contains $_ }
    $changed = @()
    foreach ($key in $commonKeys) {
        if ($Expected[$key] -cne $Actual[$key]) {
            $changed += $key
        }
    }
    $changed = @($changed | Sort-Object)
    return [pscustomobject]@{
        missing = $missing
        extra = $extra
        changed = $changed
    }
}

function Get-GitProblems {
    param(
        [string]$Repo
    )
    $ErrorActionPreference = 'Continue'
    $problems = @()
    $porcelain = & git -C $Repo status --porcelain 2>&1
    if ($LASTEXITCODE -ne 0) {
        $problems += 'git status unreadable'
    }
    else {
        $porcelainCount = @($porcelain).Count
        if ($porcelainCount -gt 0) {
            $problems += ('working tree not clean: ' + $porcelainCount + ' changed path(s)')
        }
    }
    $counts = & git -C $Repo rev-list --left-right --count 'origin/main...HEAD' 2>&1
    if ($LASTEXITCODE -ne 0) {
        $problems += 'origin/main...HEAD unreadable'
    }
    else {
        $parts = ($counts -join ' ').Trim() -split '\s+'
        if ($parts[0] -ne '0' -or $parts[1] -ne '0') {
            $problems += ('origin/main...HEAD is ' + $parts[0] + '/' + $parts[1] + ', not 0/0')
        }
    }
    return @($problems)
}

function Get-TuneNotices {
    param(
        [string]$Json
    )

    $notices = @()

    try {
        $obj = $Json | ConvertFrom-Json -ErrorAction Stop
    }
    catch {
        return @('NOTICE live state unreadable: tune list output is not JSON')
    }

    if ($null -eq $obj.tweaks) {
        return @('NOTICE live state unreadable: no tweaks in tune list output')
    }

    foreach ($t in $obj.tweaks) {
        if ($t.state -ne 'on') {
            $notice = 'NOTICE tune ' + $t.id + ': state ' + $t.state + ', current ' + $t.current + ', recommended ' + $t.recommended
            $notices += $notice
        }
    }

    return @($notices)
}

function Export-RepoHead {
    param(
        [string]$Repo,
        [string]$Dest
    )

    $zip = $Dest + '.zip'
    & git -C $Repo archive --format=zip -o $zip HEAD 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw ('git archive failed for ' + $Repo)
    }
    Expand-Archive -LiteralPath $zip -DestinationPath $Dest -Force
    Remove-Item -LiteralPath $zip -Force
    return $Dest
}

function Get-TargetReport {
    param (
        [hashtable]$Expected,
        [string]$Target,
        [string[]]$Exclude = @()
    )

    if (-not (Test-Path -LiteralPath $Target -PathType Container)) {
        return [pscustomobject]@{
            Lines = @('SKIP ' + $Target + ': folder not found')
            Diff = $false
            Count = 0
        }
    }

    $actual = Get-FileHashMap -Dir $Target -Exclude $Exclude
    $cmp = Compare-HashMaps -Expected $Expected -Actual $actual

    $diff = ($cmp.missing.Count + $cmp.extra.Count + $cmp.changed.Count) -gt 0

    if (-not $diff) {
        $lines = @('SAME ' + $Target)
    } else {
        $lines = @('DIFF ' + $Target + ': ' + $cmp.missing.Count + ' missing, ' + $cmp.extra.Count + ' extra, ' + $cmp.changed.Count + ' changed')
        foreach ($path in $cmp.missing) {
            $lines += '  missing ' + $path
        }
        foreach ($path in $cmp.extra) {
            $lines += '  extra ' + $path
        }
        foreach ($path in $cmp.changed) {
            $lines += '  changed ' + $path
        }
    }

    return [pscustomobject]@{
        Lines = $lines
        Diff = $diff
        Count = $actual.Count
    }
}

function Invoke-RepoSync {
    param (
        [string]$Repo,
        [string[]]$Targets,
        [string[]]$Exclude = @(),
        [switch]$SkipGit
    )

    $tmp = Join-Path $env:TEMP ('repo-sync-' + [guid]::NewGuid().ToString('N'))
    $lines = New-Object System.Collections.ArrayList
    $examined = 0
    $diff = $false

    try {
        Export-RepoHead -Repo $Repo -Dest $tmp | Out-Null
        $expected = Get-FileHashMap -Dir $tmp -Exclude $Exclude

        foreach ($t in $Targets) {
            $r = Get-TargetReport -Expected $expected -Target $t -Exclude $Exclude
            foreach ($line in $r.Lines) {
                [void]$lines.Add($line)
            }
            $examined += $r.Count
            if ($r.Diff) {
                $diff = $true
            }
        }
    }
    finally {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Recurse -Force
        }
    }

    if (-not $SkipGit) {
        foreach ($p in Get-GitProblems -Repo $Repo) {
            [void]$lines.Add('GIT ' + $p)
            $diff = $true
        }
    }

    [void]$lines.Add('examined ' + $examined + ' file(s) in ' + @($Targets).Count + ' target folder(s)')

    $code = 0
    if ($examined -eq 0) {
        $code = 2
    }
    elseif ($diff) {
        $code = 1
    }

    return [pscustomobject]@{
        Code = $code
        Lines = @($lines)
    }
}

function Get-DefaultTargets {
    $targets = @()
    $programFilesTarget = Join-Path $env:ProgramFiles 'windows-tune'
    $targets += $programFilesTarget
    if ($env:ESCANOR_WT_DIR) {
        $targets += $env:ESCANOR_WT_DIR
    }
    return @($targets)
}

if ($MyInvocation.InvocationName -ne '.') {
    try {
        if (-not $Target -or $Target.Count -eq 0) {
            $folders = Get-DefaultTargets
        } else {
            $folders = $Target
        }
        $result = Invoke-RepoSync -Repo $Repo -Targets $folders -Exclude $Exclude -SkipGit:$SkipGit
        foreach ($line in $result.Lines) {
            Write-Host $line
        }
        if (-not $SkipLive) {
            $cli = Join-Path $Repo 'wtcli.ps1'
            $json = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $cli tune list) -join [Environment]::NewLine
            $notices = Get-TuneNotices -Json $json
            foreach ($notice in $notices) {
                Write-Host $notice
            }
        }
        Write-Host ('repo-sync exit ' + $result.Code)
        exit $result.Code
    } catch {
        Write-Host ('repo-sync: ' + $_.Exception.Message)
        exit 2
    }
}
