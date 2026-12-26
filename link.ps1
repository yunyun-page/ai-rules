# Links global AI agent instruction paths to this repo's AGENTS.md and deploy-defaults.md.

$ErrorActionPreference = 'Stop'

$SourceAgents = Join-Path $PSScriptRoot 'AGENTS.md'
$SourceDeploy = Join-Path $PSScriptRoot 'deploy-defaults.md'
foreach ($src in @($SourceAgents, $SourceDeploy)) {
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) {
        Write-Host "[ERROR] Source file not found: $src"
        exit 1
    }
}

# Primary global instruction file targets (AGENTS.md)
$ruleTargets = @(
    "$env:USERPROFILE\.claude\CLAUDE.md"
    "$env:USERPROFILE\.codex\AGENTS.md"
    "$env:USERPROFILE\.config\opencode\AGENTS.md"
    "$env:USERPROFILE\.copilot\copilot-instructions.md"
    "$env:USERPROFILE\.gemini\GEMINI.md"
    # Additional agent CLIs installed/used on this PC
    "$env:USERPROFILE\.codebuddy\CODEBUDDY.md"
    "$env:USERPROFILE\.pi\agent\AGENTS.md"
    "$env:USERPROFILE\.qwen\QWEN.md"
    "$env:USERPROFILE\.config\kilo\AGENTS.md"
    # T3-enabled CLIs: Cline (also reads Kimi/Antigravity), Kiro, Kimi Code, Qoder, Mistral Vibe, Devin
    "$env:USERPROFILE\.agents\AGENTS.md"
    "$env:USERPROFILE\.kiro\steering\AGENTS.md"
    "$env:USERPROFILE\.kimi-code\AGENTS.md"
    "$env:USERPROFILE\.qoder\AGENTS.md"
    "$env:USERPROFILE\.vibe\AGENTS.md"
    "$env:APPDATA\devin\AGENTS.md"
    # Antigravity global rules directory
    "$env:USERPROFILE\.gemini\config\rules\AGENTS.md"
)

# Secondary instruction file targets (deploy-defaults.md) for CLIs that load multiple global files
$deployTargets = @(
    "$env:USERPROFILE\.config\opencode\deploy-defaults.md"      # referenced by opencode.json instructions
    "$env:USERPROFILE\.config\kilo\deploy-defaults.md"          # referenced by kilo.jsonc instructions
    "$env:USERPROFILE\.codebuddy\rules\deploy-defaults.md"      # CodeBuddy user rules dir
    "$env:USERPROFILE\.kiro\steering\deploy-defaults.md"        # Kiro steering dir
    "$env:USERPROFILE\.gemini\config\rules\deploy-defaults.md"  # Antigravity global rules dir
)

function Resolve-LnExe {
    $cmd = Get-Command 'ln.exe' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $git = Get-Command 'git.exe' -ErrorAction SilentlyContinue
    if (-not $git) { $git = Get-Command 'git' -ErrorAction SilentlyContinue }
    if ($git -and $git.Source) {
        $gitRoot = Split-Path (Split-Path $git.Source -Parent) -Parent
        $candidate = Join-Path $gitRoot 'usr\bin\ln.exe'
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }

    $candidates = @(
        (Join-Path $env:ProgramFiles 'Git\usr\bin\ln.exe')
    )
    if (${env:ProgramFiles(x86)}) {
        $candidates += (Join-Path ${env:ProgramFiles(x86)} 'Git\usr\bin\ln.exe')
    }
    if ($env:LOCALAPPDATA) {
        $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\Git\usr\bin\ln.exe')
    }
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return $c }
    }
    return $null
}

function New-NativeSymlink {
    param(
        [Parameter(Mandatory = $true)][string]$LinkPath,
        [Parameter(Mandatory = $true)][string]$TargetPath
    )

    $firstError = $null
    try {
        New-Item -ItemType SymbolicLink -Path $LinkPath -Target $TargetPath -ErrorAction Stop | Out-Null
        return
    } catch {
        $firstError = $_.Exception.Message
    }

    # Fallback: Git for Windows ln.exe can create native NTFS symlinks without elevation.
    $lnExe = Resolve-LnExe
    if (-not $lnExe) {
        throw "Symbolic link creation failed: $firstError (Git ln.exe fallback not found)"
    }

    $oldMsys = $env:MSYS
    try {
        $env:MSYS = 'winsymlinks:nativestrict'
        $targetArg = $TargetPath -replace '\\', '/'
        $linkArg = $LinkPath -replace '\\', '/'
        $out = & $lnExe -s $targetArg $linkArg 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "ln.exe failed with exit code ${LASTEXITCODE}: $($out -join ' ')"
        }
    } finally {
        if ($null -eq $oldMsys) {
            Remove-Item Env:MSYS -ErrorAction SilentlyContinue
        } else {
            $env:MSYS = $oldMsys
        }
    }

    $check = Get-Item -LiteralPath $LinkPath -Force -ErrorAction SilentlyContinue
    if (-not $check -or $check.LinkType -ne 'SymbolicLink') {
        throw "Symbolic link verification failed after ln.exe fallback: $firstError"
    }
}

function Remove-LinkItem {
    param([Parameter(Mandatory = $true)][string]$Path)
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.PSIsContainer) {
        [System.IO.Directory]::Delete($Path, $false)
    } else {
        [System.IO.File]::Delete($Path)
    }
}

$script:LinkFailed = $false

function Link-FileSet {
    param(
        [Parameter(Mandatory = $true)][string]$SourcePath,
        [Parameter(Mandatory = $true)][string[]]$Targets
    )

    foreach ($target in $Targets) {
        try {
            $parent = Split-Path -Path $target -Parent
            if (-not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
            }

            $existing = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
            if ($existing) {
                if ($existing.LinkType) {
                    Remove-LinkItem -Path $target
                } elseif ($existing.PSIsContainer) {
                    throw "Target is a directory; refusing to replace: $target"
                } else {
                    $backup = "$target.bak"
                    [System.IO.File]::Copy($target, $backup, $true)
                    [System.IO.File]::Delete($target)
                    Write-Host "[BACKUP] $target -> $backup"
                }
            }

            New-NativeSymlink -LinkPath $target -TargetPath $SourcePath

            $linked = Get-Item -LiteralPath $target -Force
            if ($linked.LinkType -ne 'SymbolicLink') {
                throw "Verification failed: LinkType is '$($linked.LinkType)'"
            }
            Write-Host "[LINKED] $target -> $SourcePath"
        } catch {
            Write-Host "[ERROR] $target : $($_.Exception.Message)"
            $script:LinkFailed = $true
        }
    }
}

Link-FileSet -SourcePath $SourceAgents -Targets $ruleTargets
Link-FileSet -SourcePath $SourceDeploy -Targets $deployTargets

if ($script:LinkFailed) { exit 1 }
exit 0
