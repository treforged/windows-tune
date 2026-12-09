$ErrorActionPreference = 'Stop'
$script:fails = 0
$script:checks = 0

function Check([string]$What,[bool]$Ok) {
    $script:checks++
    if ($Ok) {
        Write-Host "PASS $What"
    } else {
        Write-Host "FAIL $What" -ForegroundColor Red
        $script:fails++
    }
}

. (Join-Path $PSScriptRoot 'repo-sync.ps1')

$c1 = Compare-HashMaps -Expected @{'a'='1';'b'='2'} -Actual @{'a'='1';'b'='2'}
Check 'equal maps: missing.Count -eq 0' ($c1.missing.Count -eq 0)
Check 'equal maps: extra.Count -eq 0' ($c1.extra.Count -eq 0)
Check 'equal maps: changed.Count -eq 0' ($c1.changed.Count -eq 0)

$c2 = Compare-HashMaps -Expected @{'a'='1';'b'='2'} -Actual @{'a'='1'}
Check 'Expected has key a and b, Actual only a: missing.Count -eq 1' ($c2.missing.Count -eq 1)
Check 'Expected has key a and b, Actual only a: missing[0] -eq b' ($c2.missing[0] -eq 'b')

$c3 = Compare-HashMaps -Expected @{'a'='1'} -Actual @{'a'='1';'z'='3'}
Check 'Actual has an extra key z: extra.Count -eq 1' ($c3.extra.Count -eq 1)
Check 'Actual has an extra key z: extra[0] -eq z' ($c3.extra[0] -eq 'z')

$c4 = Compare-HashMaps -Expected @{'a'='1'} -Actual @{'a'='2'}
Check 'key a has value 1 in Expected and 2 in Actual: changed.Count -eq 1' ($c4.changed.Count -eq 1)
Check 'key a has value 1 in Expected and 2 in Actual: changed[0] -eq a' ($c4.changed[0] -eq 'a')

$c5 = Compare-HashMaps -Expected @{'k'='abc'} -Actual @{'k'='ABC'}
Check 'case-only change abc versus ABC: changed.Count -eq 1' ($c5.changed.Count -eq 1)
Check 'case-only change abc versus ABC: changed[0] -eq k' ($c5.changed[0] -eq 'k')

$n1 = @(Get-TuneNotices -Json '{"tweaks":[{"id":"nic","state":"on","current":"15","recommended":"15"}]}')
Check 'all rows state on gives Count 0' ($n1.Count -eq 0)

$n2 = @(Get-TuneNotices -Json '{"tweaks":[{"id":"nic","state":"partial","current":"12","recommended":"15"}]}')
Check 'one row {id:nic,state:partial,current:12,recommended:15} gives Count 1' ($n2.Count -eq 1)
Check 'one row {id:nic,state:partial,current:12,recommended:15} gives notice -like *tune nic*partial*' ($n2[0] -like '*tune nic*partial*')

$n3 = @(Get-TuneNotices -Json 'not json')
Check 'input not json gives Count 1' ($n3.Count -eq 1)
Check 'input not json gives notice -like *unreadable*' ($n3[0] -like '*unreadable*')
try {
    $root = Join-Path $env:TEMP ('repo-sync-test-' + [guid]::NewGuid().ToString('N'))

    # A
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'fx') | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'fx\sub') | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'fx\.git') | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $root 'fx\a.txt'), 'abc')
    [System.IO.File]::WriteAllText((Join-Path $root 'fx\sub\b.txt'), 'abc')
    [System.IO.File]::WriteAllText((Join-Path $root 'fx\skip.log'), 'x')
    [System.IO.File]::WriteAllText((Join-Path $root 'fx\.git\config'), 'x')
    $m = Get-FileHashMap -Dir (Join-Path $root 'fx') -Exclude @('*.log')
    Check 'A count is 2' ($m.Count -eq 2)
    Check 'A a.txt hash' ($m['a.txt'] -eq 'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD')
    Check 'A sub\b.txt exists' ($m.ContainsKey('sub\b.txt'))
    Check 'A skip.log missing' (-not $m.ContainsKey('skip.log'))
    Check 'A .git\config missing' (-not $m.ContainsKey('.git\config'))

    # B
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'repo') | Out-Null
    git -C (Join-Path $root 'repo') init -q
    git -C (Join-Path $root 'repo') config user.email t@example.com
    git -C (Join-Path $root 'repo') config user.name t
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'repo\sub') | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $root 'repo\tool.ps1'), 'one')
    [System.IO.File]::WriteAllText((Join-Path $root 'repo\sub\x.txt'), 'two')
    git -C (Join-Path $root 'repo') add -A
    git -C (Join-Path $root 'repo') commit -q -m init
    Copy-Item -Recurse -Path (Join-Path $root 'repo') -Destination (Join-Path $root 'same')
    Remove-Item -LiteralPath (Join-Path $root 'same\.git') -Recurse -Force
    $r = Invoke-RepoSync -Repo (Join-Path $root 'repo') -Targets @((Join-Path $root 'same')) -SkipGit
    Check 'B code is 0' ($r.Code -eq 0)
    Check 'B examined line' (($r.Lines -join "`n") -like '*examined 2 file(s) in 1 target folder(s)*')

    # C
    Copy-Item -Recurse -Path (Join-Path $root 'same') -Destination (Join-Path $root 'changed')
    [System.IO.File]::WriteAllText((Join-Path $root 'changed\tool.ps1'), 'onf')
    $r = Invoke-RepoSync -Repo (Join-Path $root 'repo') -Targets @((Join-Path $root 'changed')) -SkipGit
    Check 'C code is 1' ($r.Code -eq 1)
    Check 'C changed tool.ps1' (($r.Lines -join "`n") -like '*changed tool.ps1*')

    # D
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'empty') | Out-Null
    $r = Invoke-RepoSync -Repo (Join-Path $root 'repo') -Targets @((Join-Path $root 'empty')) -SkipGit
    Check 'D empty code is 2' ($r.Code -eq 2)
    Check 'D empty examined line' (($r.Lines -join "`n") -like '*examined 0 file(s) in 1 target folder(s)*')
    $r = Invoke-RepoSync -Repo (Join-Path $root 'repo') -Targets @((Join-Path $root 'nope')) -SkipGit
    Check 'D nope code is 2' ($r.Code -eq 2)
    Check 'D nope SKIP line' (($r.Lines -join "`n") -like '*SKIP*')

    # E
    $r = Invoke-RepoSync -Repo (Join-Path $root 'repo') -Targets @((Join-Path $root 'same'), (Join-Path $root 'changed')) -SkipGit
    Check 'E code is 1' ($r.Code -eq 1)
    Check 'E examined line' (($r.Lines -join "`n") -like '*examined 4 file(s) in 2 target folder(s)*')

    # F
    $r = Invoke-RepoSync -Repo (Join-Path $root 'repo') -Targets @((Join-Path $root 'same'))
    Check 'F code is 1' ($r.Code -eq 1)
    Check 'F GIT line' (($r.Lines -join "`n") -like '*GIT origin/main...HEAD unreadable*')
}
finally {
    if (Test-Path -LiteralPath $root) {
        Remove-Item -LiteralPath $root -Recurse -Force
    }
}
if ($script:checks -eq 0) {
    Write-Host 'repo-sync tests: checked nothing'
    exit 2
}
if ($script:fails -gt 0) {
    Write-Host ("repo-sync tests: " + $script:fails + " of " + $script:checks + " FAILED")
    exit 1
}
Write-Host ("repo-sync tests: " + $script:checks + " passed")
exit 0
