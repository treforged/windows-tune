param(
    [string]$Version,
    [string]$Zip,
    [string]$Repo = 'treforged/windows-tune',
    [switch]$ConfirmedByTre
)

function Invoke-Step {
    param(
        [string]$Exe,
        [string[]]$StepArgs
    )
    if (-not $ConfirmedByTre) {
        Write-Host "DRY RUN: $Exe $StepArgs"
    } else {
        & $Exe @StepArgs
        if ($LASTEXITCODE -ne 0) {
            exit 1
        }
    }
}

function Check-Zip-Exists {
    if (-not (Test-Path $Zip)) {
        Write-Host "Zip file not found: $Zip"
        exit 2
    }
    $script:local = (Get-FileHash $Zip -Algorithm SHA256).Hash.ToLower()
}

function Check-Git-Status {
    if ((git status --porcelain) -ne $null) {
        Write-Host "Git working directory is not clean"
        exit 2
    }
}

function Plan-Commands {
    $commands = @(
        @{Exe = 'git'; StepArgs = @('tag', '-a', $Version, '-m', "windows-tune $Version")},
        @{Exe = 'git'; StepArgs = @('push', 'origin', 'main')},
        @{Exe = 'git'; StepArgs = @('push', 'origin', $Version)},
        @{Exe = 'gh'; StepArgs = @('release', 'create', $Version, $Zip, "$Zip.sig", '--repo', $Repo, '--title', "windows-tune $Version")}
    )
    foreach ($cmd in $commands) {
        Invoke-Step @cmd
    }
}

function Verify-Digest {
    $remoteDigest = gh release view $Version --repo $Repo --json assets --jq '.assets[]|select(.name|endswith(".zip"))|.digest'
    if ($remoteDigest -eq $null -or $remoteDigest -eq '') {
        Write-Host "DIGEST MISMATCH"
        exit 1
    }
    $remoteDigest = $remoteDigest -replace '^sha256:',''
    if ($remoteDigest -ne $script:local) {
        Write-Host "DIGEST MISMATCH"
        exit 1
    }
    Write-Host "DIGEST OK"
}

if (-not ($Version -match '^v\d+\.\d+\.\d+$')) {
    Write-Host "Version must match ^v\d+\.\d+\.\d+$"
    exit 2
}

Check-Zip-Exists
Check-Git-Status
Plan-Commands

if (-not $ConfirmedByTre) {
    Write-Host "DRY RUN: no yes flag, nothing changed"
    exit 0
}

Verify-Digest
exit 0

