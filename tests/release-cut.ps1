# Gate for tools/release-cut.ps1 (Sam 12-10): dry run by default, typed-yes flag required, digest check cannot be skipped.
# Runs the tool in a temp git repo with fake git and gh shims on PATH, so nothing real is tagged, pushed or released.
# Exit 0 all pass, 1 a check failed.
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$tool = if ($env:RELEASE_CUT_TOOL) { $env:RELEASE_CUT_TOOL } else { Join-Path $repo 'tools\release-cut.ps1' }
$script:fails = 0; $script:checks = 0
function Check([string]$What,[bool]$Ok) { $script:checks++; if ($Ok) { Write-Host "PASS $What" } else { Write-Host "FAIL $What" -ForegroundColor Red; $script:fails++ } }
$realGit = (Get-Command git.exe).Source
$tmp = Join-Path $env:TEMP ('rc-' + [guid]::NewGuid().ToString('N'))
$shim = Join-Path $tmp 'shim'; $work = Join-Path $tmp 'work'
New-Item -ItemType Directory -Path $shim, $work | Out-Null
$log = Join-Path $tmp 'calls.log'
$gitShim = @('Add-Content -LiteralPath "LOGPATH" -Value ("git " + ($args -join " "))', 'if ($args[0] -eq "status") { & "REALGIT" @args }', 'exit 0') -join "`r`n"
$ghShim = @('Add-Content -LiteralPath "LOGPATH" -Value ("gh " + $args[0] + " " + $args[1])', 'if ($args[1] -eq "view") { Write-Output $env:FAKE_DIGEST }', 'exit 0') -join "`r`n"
Set-Content (Join-Path $shim 'git.ps1') -Encoding ascii -Value $gitShim.Replace('LOGPATH',$log).Replace('REALGIT',$realGit)
Set-Content (Join-Path $shim 'gh.ps1') -Encoding ascii -Value $ghShim.Replace('LOGPATH',$log)
function Run([string[]]$A,[string]$Digest) {
    $env:FAKE_DIGEST = $Digest
    $old = $env:PATH; $env:PATH = "$shim;$old"
    Push-Location $work
    try { $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tool @A 2>&1 | Out-String; return @{ Code = $LASTEXITCODE; Text = $out } }
    finally { Pop-Location; $env:PATH = $old }
}
try {
    Push-Location $work; & $realGit init -q; & $realGit config user.email t@t; & $realGit config user.name t; Set-Content x.txt 'x'; & $realGit add x.txt; & $realGit commit -q -m i; Pop-Location
    $zip = Join-Path $tmp 'r.zip'; Set-Content $zip 'zipdata' -Encoding ascii
    $sha = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
    $r = Run @('-Version','v1.4.0','-Zip',$zip) ''
    Check 'dry run exits 0 and says nothing changed' (($r.Code -eq 0) -and ($r.Text -match 'nothing changed'))
    Check 'dry run ran no git push, tag or gh create' (-not (Test-Path $log) -or -not ((Get-Content $log -Raw) -match 'push|tag|create'))
    $r = Run @('-Version','1.4','-Zip',$zip) ''
    Check 'bad version refused, exit 2' ($r.Code -eq 2)
    $r = Run @('-Version','v1.4.0','-Zip',(Join-Path $tmp 'none.zip')) ''
    Check 'missing zip refused, exit 2' ($r.Code -eq 2)
    Set-Content (Join-Path $work 'dirty.txt') 'd'
    $r = Run @('-Version','v1.4.0','-Zip',$zip) ''
    Check 'dirty tree refused, exit 2' ($r.Code -eq 2)
    Remove-Item (Join-Path $work 'dirty.txt')
    $r = Run @('-Version','v1.4.0','-Zip',$zip,'-ConfirmedByTre') ('sha256:' + $sha)
    Check 'confirmed with matching digest: DIGEST OK, exit 0' (($r.Code -eq 0) -and ($r.Text -match 'DIGEST OK'))
    Check 'confirmed run called tag, push and release create' ((Get-Content $log -Raw) -match 'tag -a v1.4.0' -and (Get-Content $log -Raw) -match 'push origin v1.4.0' -and (Get-Content $log -Raw) -match 'release create')
    $r = Run @('-Version','v1.4.0','-Zip',$zip,'-ConfirmedByTre') ('sha256:' + ('0' * 64))
    Check 'confirmed with a different digest: DIGEST MISMATCH, exit 1' (($r.Code -eq 1) -and ($r.Text -match 'DIGEST MISMATCH'))
    $r = Run @('-Version','v1.4.0','-Zip',$zip,'-ConfirmedByTre') ''
    Check 'confirmed with an empty digest: exit 1' ($r.Code -eq 1)
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host "$script:checks checks, $script:fails failed"
if ($script:checks -eq 0) { exit 2 }
if ($script:fails -gt 0) { exit 1 }
exit 0
