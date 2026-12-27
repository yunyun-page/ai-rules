# Overwrites the local T3 Code global settings with the copies stored in this folder (plain file copy, no symbolic links).
# 이 저장소(t3-code\userdata)의 설정 사본을 현재 PC의 T3 Code userdata로 덮어씁니다. (심볼릭 링크 사용 안 함)
# Close T3 Code before running; otherwise the app may overwrite the settings again on exit.
# T3 Code를 종료한 뒤 실행하세요. 실행 중이면 앱이 종료 시점에 설정을 다시 덮어쓸 수 있습니다.

[CmdletBinding()]
param(
    [string]$Target = (Join-Path $env:USERPROFILE '.t3\userdata'),
    [switch]$Force,
    [switch]$NoBackup,
    [switch]$SkipPathFix
)

$ErrorActionPreference = 'Stop'

# Sync targets (mirrored into the T3 userdata folder)
$Files = @(
    'settings.json'
    'client-settings.json'
    'keybindings.json'
    'keybindings-migrations'
)
$Dirs = @(
    'themes'
)

function Test-T3CodeRunning {
    $procs = Get-Process -ErrorAction SilentlyContinue | Where-Object {
        $nameMatch = $_.ProcessName -match '(?i)^t3(\s*code|-code)'
        $pathMatch = $false
        if (-not $nameMatch) {
            try {
                if ($_.Path -and ($_.Path -match '(?i)[\\/]t3code[\\/]')) {
                    $pathMatch = $true
                }
            } catch {
                # Ignore access denied on system processes
            }
        }
        $nameMatch -or $pathMatch
    }
    return (@($procs).Count -gt 0)
}

function Resolve-LocalCopilotBinary {
    foreach ($cmdName in @('copilot.cmd', 'copilot.exe', 'copilot')) {
        $cmd = Get-Command $cmdName -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source -and (Test-Path -LiteralPath $cmd.Source -PathType Leaf)) {
            return $cmd.Source
        }
    }
    if ($env:APPDATA) {
        $npmCandidate = Join-Path $env:APPDATA 'npm\copilot.cmd'
        if (Test-Path -LiteralPath $npmCandidate -PathType Leaf) {
            return $npmCandidate
        }
    }
    return $null
}

function Repair-CopilotBinaryPath {
    param([Parameter(Mandatory = $true)][string]$SettingsPath)

    if (-not (Test-Path -LiteralPath $SettingsPath -PathType Leaf)) { return }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $raw = [System.IO.File]::ReadAllText($SettingsPath, $utf8NoBom)

    try {
        $parsed = $raw | ConvertFrom-Json
    } catch {
        Write-Host "[WARN] Could not parse $SettingsPath for binaryPath check: $($_.Exception.Message)"
        return
    }

    $ghCopilot = $parsed.providerInstances.githubCopilot
    if (-not $ghCopilot -or -not $ghCopilot.config) { return }

    $hasProp = $ghCopilot.config.PSObject.Properties.Name -contains 'binaryPath'
    if (-not $hasProp) { return }

    $oldPath = [string]$ghCopilot.config.binaryPath
    if ([string]::IsNullOrWhiteSpace($oldPath)) { return }
    if (Test-Path -LiteralPath $oldPath -PathType Leaf) {
        Write-Host "[OK] githubCopilot.config.binaryPath exists: $oldPath"
        return
    }

    $oldJsonLiteral = ($oldPath | ConvertTo-Json -Compress)
    $localBinary = Resolve-LocalCopilotBinary
    $patched = $null

    if ($localBinary) {
        $newJsonLiteral = ($localBinary | ConvertTo-Json -Compress)
        $pattern = '("binaryPath"\s*:\s*)' + [regex]::Escape($oldJsonLiteral)
        $patched = ([regex]$pattern).Replace($raw, ('$1' + $newJsonLiteral.Replace('$', '$$')), 1)
        $actionMsg = "Updated githubCopilot.config.binaryPath -> $localBinary"
    } else {
        # Remove the stale binaryPath property so T3 Code falls back to PATH / default resolution.
        $escapedOld = [regex]::Escape($oldJsonLiteral)
        $patternWithTrailing = '\r?\n?[ \t]*"binaryPath"\s*:\s*' + $escapedOld + '[ \t]*,'
        $patternWithLeading  = ',[ \t]*\r?\n?[ \t]*"binaryPath"\s*:\s*' + $escapedOld
        $patternSole         = '\r?\n?[ \t]*"binaryPath"\s*:\s*' + $escapedOld + '[ \t]*\r?\n?'

        if ($raw -match $patternWithTrailing) {
            $patched = ([regex]$patternWithTrailing).Replace($raw, '', 1)
        } elseif ($raw -match $patternWithLeading) {
            $patched = ([regex]$patternWithLeading).Replace($raw, '', 1)
        } elseif ($raw -match $patternSole) {
            $patched = ([regex]$patternSole).Replace($raw, '', 1)
        }
        $actionMsg = "Removed missing githubCopilot.config.binaryPath ($oldPath)"
    }

    if (-not $patched) {
        Write-Host "[WARN] Could not patch missing githubCopilot.config.binaryPath ($oldPath) in $SettingsPath"
        return
    }

    try {
        $null = $patched | ConvertFrom-Json
    } catch {
        Write-Host "[WARN] Patched settings.json failed JSON validation; keeping imported file as-is."
        return
    }

    [System.IO.File]::WriteAllText($SettingsPath, $patched, $utf8NoBom)
    Write-Host "[PATCH] $actionMsg"
}

$srcRoot = Join-Path $PSScriptRoot 'userdata'

if (-not (Test-Path -LiteralPath $srcRoot -PathType Container)) {
    Write-Host "[ERROR] Export folder not found: $srcRoot"
    exit 1
}

if (-not $Force -and (Test-T3CodeRunning)) {
    Write-Host "[ERROR] T3 Code is currently running. Close T3 Code completely before running import.ps1 (otherwise T3 Code may overwrite imported settings on exit). Pass -Force to override."
    exit 2
}

if (-not (Test-Path -LiteralPath $Target)) {
    New-Item -ItemType Directory -Path $Target -Force | Out-Null
}

$backupRoot = $null
if (-not $NoBackup) {
    $backupRoot = Join-Path $Target ("import-backup-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
}

function Backup-ExistingFile {
    param(
        [Parameter(Mandatory = $true)][string]$DestinationPath,
        [Parameter(Mandatory = $true)][string]$RelativeName
    )
    if ($NoBackup -or -not (Test-Path -LiteralPath $DestinationPath -PathType Leaf)) { return }
    $backupDst = Join-Path $backupRoot $RelativeName
    $backupParent = Split-Path -Path $backupDst -Parent
    if (-not (Test-Path -LiteralPath $backupParent)) {
        New-Item -ItemType Directory -Path $backupParent -Force | Out-Null
    }
    Copy-Item -LiteralPath $DestinationPath -Destination $backupDst -Force
    Write-Host "[BACKUP] $DestinationPath -> $backupDst"
}

$exitCode = 0

foreach ($name in $Files) {
    $src = Join-Path $srcRoot $name
    $dst = Join-Path $Target $name
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) {
        Write-Host "[SKIP] not in export: $name"
        continue
    }
    try {
        Backup-ExistingFile -DestinationPath $dst -RelativeName $name
        Copy-Item -LiteralPath $src -Destination $dst -Force
        Write-Host "[IMPORT] $name -> $dst"
    } catch {
        Write-Host "[ERROR] $name : $($_.Exception.Message)"
        $exitCode = 1
    }
}

foreach ($dirName in $Dirs) {
    $srcDir = Join-Path $srcRoot $dirName
    if (-not (Test-Path -LiteralPath $srcDir -PathType Container)) {
        continue
    }
    $items = @(Get-ChildItem -LiteralPath $srcDir -Recurse -File)
    if ($items.Count -eq 0) {
        continue
    }
    $dstDir = Join-Path $Target $dirName
    foreach ($item in $items) {
        $relative = $item.FullName.Substring($srcDir.Length).TrimStart([char[]]@('\', '/'))
        $dst = Join-Path $dstDir $relative
        $dstParent = Split-Path -Path $dst -Parent
        if (-not (Test-Path -LiteralPath $dstParent)) {
            New-Item -ItemType Directory -Path $dstParent -Force | Out-Null
        }
        try {
            Backup-ExistingFile -DestinationPath $dst -RelativeName (Join-Path $dirName $relative)
            Copy-Item -LiteralPath $item.FullName -Destination $dst -Force
            Write-Host "[IMPORT] $dirName/$relative -> $dst"
        } catch {
            Write-Host "[ERROR] $dirName/$relative : $($_.Exception.Message)"
            $exitCode = 1
        }
    }
}

if ($exitCode -eq 0 -and -not $SkipPathFix) {
    Repair-CopilotBinaryPath -SettingsPath (Join-Path $Target 'settings.json')
}

if ($exitCode -eq 0) {
    Write-Host "[DONE] Imported into $Target"
}
exit $exitCode
