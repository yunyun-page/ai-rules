# Exports the selected T3 Code global settings into this folder (plain file copy, no symbolic links).
# T3 Code 전역 설정 중 동기화 대상만 이 저장소(t3-code\userdata)로 단순 복사합니다. (심볼릭 링크 사용 안 함)

[CmdletBinding()]
param(
    [string]$Source = (Join-Path $env:USERPROFILE '.t3\userdata')
)

$ErrorActionPreference = 'Stop'

# Sync targets (mirrored from the T3 userdata folder)
$Files = @(
    'settings.json'
    'client-settings.json'
    'keybindings.json'
    'keybindings-migrations'
)
$Dirs = @(
    'themes'
)

$destRoot = Join-Path $PSScriptRoot 'userdata'

if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
    Write-Host "[ERROR] T3 Code userdata folder not found: $Source"
    exit 1
}
if (-not (Test-Path -LiteralPath $destRoot)) {
    New-Item -ItemType Directory -Path $destRoot -Force | Out-Null
}

$exitCode = 0

foreach ($name in $Files) {
    $src = Join-Path $Source $name
    $dst = Join-Path $destRoot $name
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) {
        Write-Host "[SKIP] not found: $src"
        continue
    }
    try {
        Copy-Item -LiteralPath $src -Destination $dst -Force
        Write-Host "[EXPORT] $name"
    } catch {
        Write-Host "[ERROR] $name : $($_.Exception.Message)"
        $exitCode = 1
    }
}

foreach ($dirName in $Dirs) {
    $srcDir = Join-Path $Source $dirName
    if (-not (Test-Path -LiteralPath $srcDir -PathType Container)) {
        Write-Host "[SKIP] not found: $srcDir"
        continue
    }
    $items = @(Get-ChildItem -LiteralPath $srcDir -Recurse -File)
    if ($items.Count -eq 0) {
        Write-Host "[SKIP] empty: $dirName"
        continue
    }
    $dstDir = Join-Path $destRoot $dirName
    foreach ($item in $items) {
        $relative = $item.FullName.Substring($srcDir.Length).TrimStart([char[]]@('\', '/'))
        $dst = Join-Path $dstDir $relative
        $dstParent = Split-Path -Path $dst -Parent
        if (-not (Test-Path -LiteralPath $dstParent)) {
            New-Item -ItemType Directory -Path $dstParent -Force | Out-Null
        }
        try {
            Copy-Item -LiteralPath $item.FullName -Destination $dst -Force
            Write-Host "[EXPORT] $dirName/$relative"
        } catch {
            Write-Host "[ERROR] $dirName/$relative : $($_.Exception.Message)"
            $exitCode = 1
        }
    }
}

if ($exitCode -eq 0) {
    Write-Host "[DONE] Exported to $destRoot"
}
exit $exitCode
