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
        [string[]]$Exclude = @(),
        [switch]$SkipDotGit
    )

    $map = New-Object System.Collections.Hashtable ([System.StringComparer]::Ordinal)
    $root = (Resolve-Path -LiteralPath $Dir).Path.TrimEnd('\')
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($root)

    while ($stack.Count -gt 0) {
        $folder = $stack.Pop()
        $items = Get-ChildItem -LiteralPath $folder -Force

        foreach ($item in $items) {
            if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                continue
            }

            $rel = $item.FullName.Substring($root.Length).TrimStart('\')

            if ($SkipDotGit) {
                $isDotGit = $rel.Equals('.git', [System.StringComparison]::OrdinalIgnoreCase) -or $rel.StartsWith('.git\', [System.StringComparison]::OrdinalIgnoreCase)
                if ($isDotGit) {
                    continue
                }
            }

            $skip = $false
            foreach ($pattern in $Exclude) {
                if ($rel -like $pattern) {
                    $skip = $true
                    break
                }
            }
            if ($skip) {
                continue
            }

            if ($item.PSIsContainer) {
                $map[$rel + '\'] = 'DIR'
                $stack.Push($item.FullName)
            }
            else {
                $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $item.FullName).Hash.ToUpperInvariant()
                $map[$rel] = $hash
            }
        }
    }

    return $map
}

function Compare-HashMaps {
    param([hashtable]$Expected, [hashtable]$Actual)
    $expectedKeys = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($k in $Expected.Keys) { [void]$expectedKeys.Add([string]$k) }
    $actualKeys = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
    foreach ($k in $Actual.Keys) { [void]$actualKeys.Add([string]$k) }
    $missing = @()
    foreach ($k in $Expected.Keys) {
        if (-not $actualKeys.Contains($k)) { $missing += $k }
    }
    $extra = @()
    foreach ($k in $Actual.Keys) {
        if (-not $expectedKeys.Contains($k)) { $extra += $k }
    }
    $changed = @()
    foreach ($k in $Expected.Keys) {
        if ($actualKeys.Contains($k) -and $Expected[$k] -cne $Actual[$k]) { $changed += $k }
    }
    [System.Array]::Sort($missing, [System.StringComparer]::Ordinal)
    [System.Array]::Sort($extra, [System.StringComparer]::Ordinal)
    [System.Array]::Sort($changed, [System.StringComparer]::Ordinal)
    return [pscustomobject]@{ missing = $missing; extra = $extra; changed = $changed }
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

function Get-ReparsePoints {
    param(
        [string]$Dir
    )
    $stack = New-Object 'System.Collections.Generic.Stack[string]'
    $root = (Resolve-Path -LiteralPath $Dir).Path.TrimEnd('\')
    $stack.Push($root)
    $found = @()
    while ($stack.Count -gt 0) {
        $folder = $stack.Pop()
        $items = Get-ChildItem -LiteralPath $folder -Force
        foreach ($item in $items) {
            $full = $item.FullName
            $rel = $full.Substring($root.Length).TrimStart('\')
            $attrs = $item.Attributes
            if ($attrs -band [System.IO.FileAttributes]::ReparsePoint) {
                $found += $rel
            }
            elseif ($attrs -band [System.IO.FileAttributes]::Directory) {
                $stack.Push($full)
            }
        }
    }
    return @($found)
}

function Get-TargetReport {
    param (
        [hashtable]$Expected,
        [string]$Target,
        [string[]]$Exclude = @()
    )

    if (-not (Test-Path -LiteralPath $Target -PathType Container)) {
        $lines = @('SKIP ' + $Target + ': folder not found')
        return [pscustomobject]@{
            Lines  = $lines
            Diff   = $false
            Count  = 0
            Missing = $true
        }
    }

    $actual = Get-FileHashMap -Dir $Target -Exclude $Exclude
    $cmp = Compare-HashMaps -Expected $Expected -Actual $actual
    $links = @(Get-ReparsePoints -Dir $Target)

    $missingCount = $cmp.Missing.Count
    $extraCount = $cmp.Extra.Count
    $changedCount = $cmp.Changed.Count
    $reparseCount = $links.Count

    $diff = ($missingCount -gt 0) -or ($extraCount -gt 0) -or ($changedCount -gt 0) -or ($reparseCount -gt 0)

    $lines = @()
    if (-not $diff) {
        $lines += 'SAME ' + $Target
    }
    else {
        $summary = 'DIFF ' + $Target + ': ' +
            $missingCount + ' missing, ' +
            $extraCount + ' extra, ' +
            $changedCount + ' changed, ' +
            $reparseCount + ' reparse'
        $lines += $summary

        foreach ($p in $cmp.Missing) {
            $lines += '  missing ' + $p
        }
        foreach ($p in $cmp.Extra) {
            $lines += '  extra ' + $p
        }
        foreach ($p in $cmp.Changed) {
            $lines += '  changed ' + $p
        }
        foreach ($p in $links) {
            $lines += '  reparse ' + $p
        }
    }

    $fileCount = 0
    foreach ($val in $actual.Values) {
        if ($val -ne 'DIR') {
            $fileCount++
        }
    }

    return [pscustomobject]@{
        Lines  = $lines
        Diff   = $diff
        Count  = $fileCount
        Missing = $false
    }
}

function Invoke-RepoSync {
    param(
        [string]$Repo,
        [string[]]$Targets,
        [string[]]$Exclude = @(),
        [switch]$SkipGit,
        [string[]]$Optional = @()
    )

    $tmp = Join-Path $env:TEMP ('repo-sync-' + [guid]::NewGuid().ToString('N'))
    $lines = New-Object System.Collections.ArrayList
    $examined = 0
    $diff = $false
    $badTarget = $false

    try {
        Export-RepoHead -Repo $Repo -Dest $tmp | Out-Null
        $expected = Get-FileHashMap -Dir $tmp -Exclude $Exclude -SkipDotGit
        foreach ($t in $Targets) {
            $r = Get-TargetReport -Expected $expected -Target $t -Exclude $Exclude
            foreach ($line in $r.Lines) {
                [void]$lines.Add($line)
            }
            $examined += $r.Count
            if ($r.Diff) {
                $diff = $true
            }
            if ($r.Missing -and ($Optional -notcontains $t)) {
                $badTarget = $true
                $lines.Add('ERROR ' + $t + ' was named but does not exist') | Out-Null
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
            $lines.Add('GIT ' + $p) | Out-Null
            $diff = $true
        }
    }

    $lines.Add('examined ' + $examined + ' file(s) in ' + @($Targets).Count + ' target folder(s)') | Out-Null

    $code = 0
    if ($examined -eq 0 -or $badTarget) {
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
        $optional = @()
        if (-not $Target -or $Target.Count -eq 0) {
            $folders = @(Get-DefaultTargets)
            $optional = @($folders[0])
        } else {
            $folders = $Target
        }
        $result = Invoke-RepoSync -Repo $Repo -Targets $folders -Exclude $Exclude -SkipGit:$SkipGit -Optional $optional
        foreach ($line in $result.Lines) {
            Write-Host $line
        }
        if (-not $SkipLive) {
            $cli = Join-Path $Repo 'wtcli.ps1'
            $json = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $cli tune list) -join [Environment]::NewLine
            $notices = @(Get-TuneNotices -Json $json)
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
