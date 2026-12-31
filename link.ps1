# Syncs global AI agent instruction paths to this repo's AGENTS.md and deploy-defaults.md.
# Defaults to -Mode Copy (plain regular files + Git hook auto-sync) so Windows CLIs that ignore
# or reject symlinks still load updated rules. Pass -Mode Symlink for legacy symlink behavior.
# Supports -Mode, -InstalledOnly, -SkipConfigPatch, -SkipHookInstall, -Quiet, -ExtraRuleTargets, and -ExtraDeployTargets.

[CmdletBinding()]
param(
    [ValidateSet('Copy', 'Symlink')]
    [string]$Mode = 'Copy',
    [switch]$InstalledOnly,
    [switch]$SkipConfigPatch,
    [switch]$SkipHookInstall,
    [switch]$Quiet,
    [string[]]$ExtraRuleTargets = @(),
    [string[]]$ExtraDeployTargets = @()
)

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
    @{ Path = "$env:USERPROFILE\.claude\CLAUDE.md";                  Root = "$env:USERPROFILE\.claude" }
    @{ Path = "$env:USERPROFILE\.codex\AGENTS.md";                   Root = "$env:USERPROFILE\.codex" }
    @{ Path = "$env:USERPROFILE\.config\opencode\AGENTS.md";         Root = "$env:USERPROFILE\.config\opencode" }
    @{ Path = "$env:USERPROFILE\.copilot\copilot-instructions.md";   Root = "$env:USERPROFILE\.copilot" }
    @{ Path = "$env:USERPROFILE\.gemini\GEMINI.md";                  Root = "$env:USERPROFILE\.gemini" }
    # Additional agent CLIs installed/used on this PC
    @{ Path = "$env:USERPROFILE\.codebuddy\CODEBUDDY.md";            Root = "$env:USERPROFILE\.codebuddy" }
    @{ Path = "$env:USERPROFILE\.pi\agent\AGENTS.md";                Root = "$env:USERPROFILE\.pi" }
    @{ Path = "$env:USERPROFILE\.qwen\QWEN.md";                      Root = "$env:USERPROFILE\.qwen" }
    @{ Path = "$env:USERPROFILE\.config\kilo\AGENTS.md";             Root = "$env:USERPROFILE\.config\kilo" }
    # T3-enabled CLIs: Cline (also reads Kimi/Antigravity), Kiro, Kimi Code, Qoder, Mistral Vibe, Devin
    @{ Path = "$env:USERPROFILE\.agents\AGENTS.md";                  Root = "$env:USERPROFILE\.agents" }
    @{ Path = "$env:USERPROFILE\.kiro\steering\AGENTS.md";           Root = "$env:USERPROFILE\.kiro" }
    @{ Path = "$env:USERPROFILE\.kimi-code\AGENTS.md";               Root = "$env:USERPROFILE\.kimi-code" }
    @{ Path = "$env:USERPROFILE\.qoder\AGENTS.md";                   Root = "$env:USERPROFILE\.qoder" }
    @{ Path = "$env:USERPROFILE\.vibe\AGENTS.md";                    Root = "$env:USERPROFILE\.vibe" }
    @{ Path = "$env:APPDATA\devin\AGENTS.md";                        Root = "$env:APPDATA\devin" }
    # Antigravity global rules directory
    @{ Path = "$env:USERPROFILE\.gemini\config\rules\AGENTS.md";     Root = "$env:USERPROFILE\.gemini" }
    # Cline global rules directory (Windows Documents\Cline\Rules)
    @{ Path = "$env:USERPROFILE\Documents\Cline\Rules\AGENTS.md";    Root = "$env:USERPROFILE\Documents\Cline" }
)

# Secondary instruction file targets (deploy-defaults.md) for CLIs that load multiple global files
$deployTargets = @(
    @{ Path = "$env:USERPROFILE\.config\opencode\deploy-defaults.md";     Root = "$env:USERPROFILE\.config\opencode" } # referenced by opencode.json instructions
    @{ Path = "$env:USERPROFILE\.config\kilo\deploy-defaults.md";         Root = "$env:USERPROFILE\.config\kilo" }     # referenced by kilo.jsonc instructions
    @{ Path = "$env:USERPROFILE\.codebuddy\rules\deploy-defaults.md";     Root = "$env:USERPROFILE\.codebuddy" }       # CodeBuddy user rules dir
    @{ Path = "$env:USERPROFILE\.kiro\steering\deploy-defaults.md";       Root = "$env:USERPROFILE\.kiro" }            # Kiro steering dir
    @{ Path = "$env:USERPROFILE\.gemini\config\rules\deploy-defaults.md"; Root = "$env:USERPROFILE\.gemini" }          # Antigravity global rules dir
    @{ Path = "$env:USERPROFILE\Documents\Cline\Rules\deploy-defaults.md"; Root = "$env:USERPROFILE\Documents\Cline" } # Cline global rules dir
)

# CLI config files that must reference deploy-defaults.md in their "instructions" array
$instructionConfigPatches = @(
    @{
        ConfigPath = "$env:USERPROFILE\.config\opencode\opencode.json"
        Entry      = "~/.config/opencode/deploy-defaults.md"
        DeployLink = "$env:USERPROFILE\.config\opencode\deploy-defaults.md"
    }
    @{
        ConfigPath = "$env:USERPROFILE\.config\kilo\kilo.jsonc"
        Entry      = "~/.config/kilo/deploy-defaults.md"
        DeployLink = "$env:USERPROFILE\.config\kilo\deploy-defaults.md"
    }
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

function Test-JsoncValid {
    param([Parameter(Mandatory = $true)][string]$Text)
    try {
        # Strip // and /* */ comments only outside quoted string literals
        $stripped = [regex]::Replace(
            $Text,
            '("(?:\\.|[^"\\])*")|//[^\r\n]*|/\*[\s\S]*?\*/',
            { param($m) if ($m.Groups[1].Success) { $m.Groups[1].Value } else { '' } }
        )
        # Strip trailing commas before } or ] for JSONC compatibility
        $stripped = [regex]::Replace($stripped, ',(\s*[\}\]])', '$1')
        $null = $stripped | ConvertFrom-Json
        return $true
    } catch {
        return $false
    }
}

function Ensure-JsonInstructionEntry {
    param(
        [Parameter(Mandatory = $true)][string]$ConfigPath,
        [Parameter(Mandatory = $true)][string]$Entry
    )

    if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
        if (-not $Quiet) {
            Write-Host "[SKIP] Config not found (skipping instructions patch): $ConfigPath"
        }
        return
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $raw = [System.IO.File]::ReadAllText($ConfigPath, $utf8NoBom)

    if ($raw -match ('"' + [regex]::Escape($Entry) + '"')) {
        if (-not $Quiet) {
            Write-Host "[OK] instructions already configured: $ConfigPath"
        }
        return
    }

    $newline = if ($raw -match "`r`n") { "`r`n" } else { "`n" }
    $patched = $null

    if ($raw -match '"instructions"\s*:\s*\[\s*\]') {
        $patched = ([regex]'("instructions"\s*:\s*)\[\s*\]').Replace(
            $raw,
            ('${1}[' + $newline + '    "' + $Entry + '"' + $newline + '  ]'),
            1
        )
    } elseif ($raw -match '"instructions"\s*:\s*\[') {
        $patched = ([regex]'("instructions"\s*:\s*\[)').Replace(
            $raw,
            ('${1}' + $newline + '    "' + $Entry + '",'),
            1
        )
    } elseif ($raw -match '^\s*\{\s*\}\s*$') {
        $patched = '{' + $newline + '  "instructions": [' + $newline + '    "' + $Entry + '"' + $newline + '  ]' + $newline + '}'
    } elseif ($raw -match '\{') {
        $patched = ([regex]'\{').Replace(
            $raw,
            ('{' + $newline + '  "instructions": [' + $newline + '    "' + $Entry + '"' + $newline + '  ],'),
            1
        )
    }

    if (-not $patched -or -not (Test-JsoncValid -Text $patched)) {
        Write-Host "[WARN] Could not safely patch instructions in $ConfigPath. Add `"$Entry`" to its `"instructions`" array manually."
        return
    }

    $backup = "$ConfigPath.bak"
    [System.IO.File]::Copy($ConfigPath, $backup, $true)
    if (-not $Quiet) {
        Write-Host "[BACKUP] $ConfigPath -> $backup"
    }
    [System.IO.File]::WriteAllText($ConfigPath, $patched, $utf8NoBom)
    if (-not $Quiet) {
        Write-Host "[PATCH] Added '$Entry' to $ConfigPath"
    }
}

function Ensure-GitHooksPath {
    $gitDir = Join-Path $PSScriptRoot '.git'
    $hooksDir = Join-Path $PSScriptRoot '.githooks'
    if (-not (Test-Path -LiteralPath $gitDir) -or -not (Test-Path -LiteralPath $hooksDir -PathType Container)) {
        if (-not $Quiet) {
            Write-Host "[SKIP] Git repo or .githooks directory not found; skipping core.hooksPath setup."
        }
        return
    }

    $git = Get-Command 'git' -ErrorAction SilentlyContinue
    if (-not $git) {
        Write-Host "[WARN] git not found; skipping core.hooksPath setup."
        return
    }

    $current = (& $git.Source -C $PSScriptRoot config --local --get core.hooksPath 2>$null)
    $currentTrimmed = if ($current) { ($current -join "`n").Trim() } else { '' }
    if ($currentTrimmed -eq '.githooks') {
        if (-not $Quiet) {
            Write-Host "[OK] git core.hooksPath already configured: .githooks"
        }
        return
    }

    & $git.Source -C $PSScriptRoot config --local core.hooksPath .githooks
    if ($LASTEXITCODE -eq 0) {
        if (-not $Quiet) {
            Write-Host "[HOOKS] Configured git core.hooksPath = .githooks"
        }
    } else {
        Write-Host "[ERROR] Failed to configure git core.hooksPath = .githooks"
        $script:ErrorCount++
    }
}

$script:UpdatedCount = 0
$script:UnchangedCount = 0
$script:SkippedCount = 0
$script:ErrorCount = 0
$script:SyncedPaths = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

function Resolve-UserPath {
    param([Parameter(Mandatory = $true)][string]$PathText)
    $expanded = [System.Environment]::ExpandEnvironmentVariables($PathText.Trim())
    if ($expanded -eq '~') {
        $expanded = $env:USERPROFILE
    } elseif ($expanded -match '^~[\\/]') {
        $expanded = Join-Path $env:USERPROFILE $expanded.Substring(2)
    }
    return [System.IO.Path]::GetFullPath($expanded)
}

function Sync-FileSet {
    param(
        [Parameter(Mandatory = $true)][string]$SourcePath,
        [Parameter(Mandatory = $true)][hashtable[]]$Targets
    )

    $sourceHash = (Get-FileHash -LiteralPath $SourcePath -Algorithm SHA256).Hash

    foreach ($entry in $Targets) {
        $target = Resolve-UserPath -PathText $entry.Path
        $root = if ($entry.Root) { Resolve-UserPath -PathText $entry.Root } else { $null }
        $alwaysLink = [bool]$entry.AlwaysLink

        if ($InstalledOnly -and -not $alwaysLink -and $root -and -not (Test-Path -LiteralPath $root)) {
            if (-not $Quiet) {
                Write-Host "[SKIP] Not installed (missing $root): $target"
            }
            $script:SkippedCount++
            continue
        }

        if ($script:SyncedPaths.Contains($target)) {
            continue
        }

        try {
            $parent = Split-Path -Path $target -Parent
            if (-not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
            }

            $existing = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
            if ($Mode -eq 'Copy') {
                if ($existing) {
                    if ($existing.PSIsContainer -and -not $existing.LinkType) {
                        throw "Target is a directory; refusing to replace: $target"
                    }
                    if ($existing.LinkType) {
                        # Must delete symlink before copying so File::Copy never follows it onto $SourcePath.
                        Remove-LinkItem -Path $target
                    } else {
                        $existingHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
                        if ($existingHash -eq $sourceHash) {
                            if (-not $Quiet) {
                                Write-Host "[OK] Up to date: $target"
                            }
                            $script:UnchangedCount++
                            $null = $script:SyncedPaths.Add($target)
                            continue
                        }
                    }
                }

                [System.IO.File]::Copy($SourcePath, $target, $true)

                $copied = Get-Item -LiteralPath $target -Force
                if ($copied.LinkType) {
                    throw "Verification failed: unexpected LinkType '$($copied.LinkType)'"
                }
                $copiedHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
                if ($copiedHash -ne $sourceHash) {
                    throw "Verification failed: SHA256 mismatch after copy"
                }
                if (-not $Quiet) {
                    Write-Host "[COPIED] $target <- $SourcePath"
                }
                $script:UpdatedCount++
                $null = $script:SyncedPaths.Add($target)
            } else {
                if ($existing) {
                    if ($existing.LinkType) {
                        Remove-LinkItem -Path $target
                    } elseif ($existing.PSIsContainer) {
                        throw "Target is a directory; refusing to replace: $target"
                    } else {
                        # Replace the existing regular file with a symbolic link to the central rule file.
                        [System.IO.File]::Delete($target)
                    }
                }

                New-NativeSymlink -LinkPath $target -TargetPath $SourcePath

                $linked = Get-Item -LiteralPath $target -Force
                if ($linked.LinkType -ne 'SymbolicLink') {
                    throw "Verification failed: LinkType is '$($linked.LinkType)'"
                }
                if (-not $Quiet) {
                    Write-Host "[LINKED] $target -> $SourcePath"
                }
                $script:UpdatedCount++
                $null = $script:SyncedPaths.Add($target)
            }
        } catch {
            Write-Host "[ERROR] $target : $($_.Exception.Message)"
            $script:ErrorCount++
        }
    }
}

function Expand-TargetList {
    param([string[]]$Items)
    $result = @()
    foreach ($item in $Items) {
        if ([string]::IsNullOrWhiteSpace($item)) { continue }
        foreach ($part in ($item -split ',')) {
            $trimmed = $part.Trim()
            if (-not [string]::IsNullOrWhiteSpace($trimmed)) {
                $result += $trimmed
            }
        }
    }
    return $result
}

$allRuleTargets = @($ruleTargets)
foreach ($extra in (Expand-TargetList -Items $ExtraRuleTargets)) {
    $allRuleTargets += @{ Path = $extra; Root = $null; AlwaysLink = $true }
}

$allDeployTargets = @($deployTargets)
foreach ($extra in (Expand-TargetList -Items $ExtraDeployTargets)) {
    $allDeployTargets += @{ Path = $extra; Root = $null; AlwaysLink = $true }
}

Sync-FileSet -SourcePath $SourceAgents -Targets $allRuleTargets
Sync-FileSet -SourcePath $SourceDeploy -Targets $allDeployTargets

if (-not $SkipConfigPatch) {
    foreach ($patch in $instructionConfigPatches) {
        if ($script:SyncedPaths.Contains($patch.DeployLink)) {
            Ensure-JsonInstructionEntry -ConfigPath $patch.ConfigPath -Entry $patch.Entry
        }
    }
}

if (-not $SkipHookInstall) {
    Ensure-GitHooksPath
}

if ($Quiet) {
    if ($script:UpdatedCount -gt 0 -or $script:ErrorCount -gt 0) {
        Write-Host "[ai-rules] Synced ($Mode): Updated=$($script:UpdatedCount) Unchanged=$($script:UnchangedCount) Skipped=$($script:SkippedCount) Errors=$($script:ErrorCount)"
    }
} else {
    Write-Host "[SUMMARY] Mode=$Mode Updated=$($script:UpdatedCount) Unchanged=$($script:UnchangedCount) Skipped=$($script:SkippedCount) Errors=$($script:ErrorCount)"
}
if ($script:ErrorCount -gt 0) { exit 1 }
exit 0
