# VERA-1980: named release step. Check = fail when engine_pin.json is stale; Write = regenerate it (via openjarvis-personal scripts/pin_engine.py) and print the pin lines for the release commit body. Draft: local llm, reviewed by Vera.
param (
    [ValidateSet('Check','Write')]
    [string]$Mode = 'Check',
    [string]$OpenJarvis = (Join-Path (Split-Path $PSScriptRoot -Parent) '..\openjarvis-personal')
)

$repo = Split-Path $PSScriptRoot -Parent
$tmp = [System.IO.Path]::GetTempFileName()
$OpenJarvis = (Resolve-Path -LiteralPath $OpenJarvis -ErrorAction SilentlyContinue).Path
if (-not $OpenJarvis) { Write-Host 'release-pin: cannot find the openjarvis-personal folder'; Remove-Item $tmp; exit 2 }

$pinFile = Join-Path $OpenJarvis 'src\openjarvis\server\engine_pin.json'
$script = Join-Path $OpenJarvis 'scripts\pin_engine.py'
if (-not (Test-Path $pinFile) -or -not (Test-Path $script)) {
    Write-Host "release-pin: cannot find $pinFile or $script"
    Remove-Item $tmp -ErrorAction SilentlyContinue
    exit 2
}

try {
    $env:PYTHONPATH = Join-Path $OpenJarvis 'src'
    $pyOut = & python $script $repo $tmp 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host ($pyOut -join "`n")
        exit 2
    }

    $oldPin = Get-Content $pinFile | ConvertFrom-Json
    $newPin = Get-Content $tmp | ConvertFrom-Json

    Write-Host "pin before: $($oldPin.manifest_hash.Substring(0, 12)) ($(@($oldPin.files.PSObject.Properties).Count) files)"
    Write-Host "pin after: $($newPin.manifest_hash.Substring(0, 12)) ($(@($newPin.files.PSObject.Properties).Count) files)"

    $oldFiles = @($oldPin.files.PSObject.Properties.Name)
    $newFiles = @($newPin.files.PSObject.Properties.Name)

    foreach ($file in $oldFiles) {
        if ($newFiles -notcontains $file) {
            Write-Host "removed: $file"
        } elseif ($oldPin.files.$file -ne $newPin.files.$file) {
            Write-Host "changed: $file"
        }
    }

    foreach ($file in $newFiles) {
        if ($oldFiles -notcontains $file) {
            Write-Host "added: $file"
        }
    }

    if ($Mode -eq 'Check') {
        if ($oldPin.manifest_hash -ne $newPin.manifest_hash) {
            Write-Host "STALE PIN: run tools\release-pin.ps1 -Mode Write and put the pin lines in the release commit body"
            exit 1
        } else {
            Write-Host "pin fresh"
            exit 0
        }
    } elseif ($Mode -eq 'Write') {
        Copy-Item -Path $tmp -Destination $pinFile -Force
        Write-Host "pin written; commit it in openjarvis-personal and paste the pin lines in the release commit body"
        exit 0
    }
} finally {
    Remove-Item -Path $tmp -ErrorAction SilentlyContinue
}

