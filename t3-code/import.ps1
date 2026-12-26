# Overwrites the local T3 Code global settings with the copies stored in this folder (plain file copy, no symbolic links).
# 이 저장소(t3-code\userdata)의 설정 사본을 현재 PC의 T3 Code userdata로 덮어씁니다. (심볼릭 링크 사용 안 함)
# Close T3 Code before running; otherwise the app may overwrite the settings again on exit.
# T3 Code를 종료한 뒤 실행하세요. 실행 중이면 앱이 종료 시점에 설정을 다시 덮어쓸 수 있습니다.

[CmdletBinding()]
param(
    [string]$Target = (Join-Path $env:USERPROFILE '.t3\userdata')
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

$srcRoot = Join-Path $PSScriptRoot 'userdata'

if (-not (Test-Path -LiteralPath $srcRoot -PathType Container)) {
    Write-Host "[ERROR] Export folder not found: $srcRoot"
    exit 1
}
if (-not (Test-Path -LiteralPath $Target)) {
    New-Item -ItemType Directory -Path $Target -Force | Out-Null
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
            Copy-Item -LiteralPath $item.FullName -Destination $dst -Force
            Write-Host "[IMPORT] $dirName/$relative -> $dst"
        } catch {
            Write-Host "[ERROR] $dirName/$relative : $($_.Exception.Message)"
            $exitCode = 1
        }
    }
}

if ($exitCode -eq 0) {
    Write-Host "[DONE] Imported into $Target"
}
exit $exitCode
