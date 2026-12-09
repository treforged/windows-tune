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
$c6 = Compare-HashMaps -Expected @{'a.txt'='1'} -Actual @{'A.txt'='1'};
Check 'case-only rename: missing is a.txt' ($c6.missing.Count -eq 1 -and $c6.missing[0] -eq 'a.txt');
Check 'case-only rename: extra is A.txt' ($c6.extra.Count -eq 1 -and $c6.extra[0] -eq 'A.txt');
Check 'case-only rename: nothing changed' ($c6.changed.Count -eq 0);
try {
    $root = Join-Path $env:TEMP ('repo-sync-test-' + [guid]::NewGuid().ToString('N'))
    $fx = Join-Path $root 'fx'
    $repo = Join-Path $root 'repo'
    $same = Join-Path $root 'same'
    $changed = Join-Path $root 'changed'
    $empty = Join-Path $root 'empty'
    $nope = Join-Path $root 'nope'
    $renamed = Join-Path $root 'renamed'
    $linked = Join-Path $root 'linked'
    $emptydir = Join-Path $root 'emptydir'
    $withgit = Join-Path $root 'withgit'

    New-Item -ItemType Directory -Force -Path $fx | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $fx 'sub') | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $fx '.git') | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $fx 'a.txt'), 'abc')
    [System.IO.File]::WriteAllText((Join-Path $fx 'sub\b.txt'), 'abc')
    [System.IO.File]::WriteAllText((Join-Path $fx 'skip.log'), 'x')
    [System.IO.File]::WriteAllText((Join-Path $fx '.git\config'), 'x')

    $m = Get-FileHashMap -Dir $fx -Exclude @('*.log') -SkipDotGit
    Check 'count is 3' ($m.Count -eq 3)
    Check 'a.txt hash matches' ($m['a.txt'] -eq 'BA7816BF8F01CFEA414140DE5DAE2223B00361A396177A9CB410FF61F20015AD')
    Check 'sub\b.txt exists' ($m.ContainsKey('sub\b.txt'))
    Check 'sub\ is DIR' ($m['sub\'] -eq 'DIR')
    Check 'skip.log is excluded' (-not $m.ContainsKey('skip.log'))
    Check '.git\config is excluded' (-not $m.ContainsKey('.git\config'))

    $m2 = Get-FileHashMap -Dir $fx
    Check '.git\config exists' ($m2.ContainsKey('.git\config'))
    Check '.git\ exists' ($m2.ContainsKey('.git\'))

    New-Item -ItemType Directory -Force -Path $repo | Out-Null
    git -C $repo init -q
    git -C $repo config user.email 't@example.com'
    git -C $repo config user.name 't'
    [System.IO.File]::WriteAllText((Join-Path $repo 'tool.ps1'), 'one')
    New-Item -ItemType Directory -Force -Path (Join-Path $repo 'sub') | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $repo 'sub\x.txt'), 'two')
    git -C $repo add -A
    git -C $repo commit -q -m 'init'

    Copy-Item -Recurse -Path $repo -Destination $same | Out-Null
    Remove-Item -Recurse -Force (Join-Path $same '.git')

    $r = Invoke-RepoSync -Repo $repo -Targets @($same) -SkipGit
    Check 'exit is 0' ($r.Code -eq 0)
    Check 'output mentions 2 files in 1 target' (($r.Lines -join "`n") -like '*examined 2 file(s) in 1 target folder(s)*')

    Copy-Item -Recurse -Path $same -Destination $changed | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $changed 'tool.ps1'), 'onf')

    $r = Invoke-RepoSync -Repo $repo -Targets @($changed) -SkipGit
    Check 'exit is 1' ($r.Code -eq 1)
    Check 'output mentions changed tool.ps1' (($r.Lines -join "`n") -like '*changed tool.ps1*')

    New-Item -ItemType Directory -Force -Path $empty | Out-Null
    $r = Invoke-RepoSync -Repo $repo -Targets @($empty) -SkipGit
    Check 'exit is 2' ($r.Code -eq 2)
    Check 'output mentions 0 files' (($r.Lines -join "`n") -like '*examined 0 file(s)*')

    $r = Invoke-RepoSync -Repo $repo -Targets @($nope) -SkipGit
    Check 'exit is 2' ($r.Code -eq 2)

    $r = Invoke-RepoSync -Repo $repo -Targets @($same, $changed) -SkipGit
    Check 'exit is 1' ($r.Code -eq 1)
    Check 'output mentions 4 files in 2 targets' (($r.Lines -join "`n") -like '*examined 4 file(s) in 2 target folder(s)*')

    $r = Invoke-RepoSync -Repo $repo -Targets @($same)
    Check 'exit is 1' ($r.Code -eq 1)
    Check 'output mentions GIT origin/main...HEAD unreadable' (($r.Lines -join "`n") -like '*GIT origin/main...HEAD unreadable*')

    $r = Invoke-RepoSync -Repo $repo -Targets @($nope, $same) -SkipGit
    Check 'exit is 2' ($r.Code -eq 2)
    Check 'output mentions ERROR and does not exist' (($r.Lines -join "`n") -like '*ERROR*does not exist*')

    $r = Invoke-RepoSync -Repo $repo -Targets @($nope, $same) -Optional @($nope) -SkipGit
    Check 'exit is 0' ($r.Code -eq 0)
    Check 'output mentions SKIP' (($r.Lines -join "`n") -like '*SKIP*')

    $scriptPath = Join-Path $PSScriptRoot 'repo-sync.ps1'
    $cmd = "& '" + $scriptPath + "' -Repo '" + $repo + "' -Target '" + $nope + "','" + $same + "' -SkipGit -SkipLive; exit `$LASTEXITCODE"
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command $cmd
    Check 'script exit is 2 when a named target is missing' ($LASTEXITCODE -eq 2)
    Check 'script output names the ERROR' (($out -join "`n") -like '*ERROR*does not exist*')

    $cmd = "& '" + $scriptPath + "' -Repo '" + $repo + "' -Target '" + $same + "' -SkipGit -SkipLive; exit `$LASTEXITCODE"
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command $cmd
    Check 'script exit is 0 for a matching target' ($LASTEXITCODE -eq 0)

    Copy-Item -Recurse -Path $same -Destination $renamed | Out-Null
    Rename-Item (Join-Path $renamed 'tool.ps1') 'tmp.ps1'
    Rename-Item (Join-Path $renamed 'tmp.ps1') 'Tool.ps1'

    $r = Invoke-RepoSync -Repo $repo -Targets @($renamed) -SkipGit
    Check 'exit is 1' ($r.Code -eq 1)
    Check 'output mentions missing tool.ps1' (($r.Lines -join "`n") -like '*missing tool.ps1*')
    Check 'output mentions extra Tool.ps1' (($r.Lines -join "`n") -like '*extra Tool.ps1*')

    Copy-Item -Recurse -Path $same -Destination $linked | Out-Null
    New-Item -ItemType Junction -Path (Join-Path $root 'linked\lnk') -Target $same | Out-Null

    $r = Invoke-RepoSync -Repo $repo -Targets @($linked) -SkipGit
    Check 'exit is 1' ($r.Code -eq 1)
    Check 'output mentions reparse lnk' (($r.Lines -join "`n") -like '*reparse lnk*')

    [System.IO.Directory]::Delete((Join-Path $root 'linked\lnk'))

    Copy-Item -Recurse -Path $same -Destination $emptydir | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $emptydir 'ghost') | Out-Null

    $r = Invoke-RepoSync -Repo $repo -Targets @($emptydir) -SkipGit
    Check 'exit is 1' ($r.Code -eq 1)
    Check 'output mentions extra ghost\' (($r.Lines -join "`n") -like '*extra ghost\*')

    Copy-Item -Recurse -Path $same -Destination $withgit | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $withgit '.git') | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $withgit '.git\config'), 'x')

    $r = Invoke-RepoSync -Repo $repo -Targets @($withgit) -SkipGit
    Check 'exit is 1' ($r.Code -eq 1)
    Check 'output mentions extra .git\' (($r.Lines -join "`n") -like '*extra .git\*')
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
