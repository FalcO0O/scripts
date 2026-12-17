& {
    # 1. Locate AGENTS.md (locally if cloned, or fetch from GitHub if pasted into terminal)
    $localSource = $null
    if ($PSScriptRoot -and (Test-Path (Join-Path $PSScriptRoot "AGENTS.md"))) {
        $localSource = Join-Path $PSScriptRoot "AGENTS.md"
    } elseif (Test-Path ".\ai-setup\AGENTS.md") {
        $localSource = (Resolve-Path ".\ai-setup\AGENTS.md").Path
    } elseif (Test-Path ".\AGENTS.md") {
        $localSource = (Resolve-Path ".\AGENTS.md").Path
    }

    Write-Host "`n=== AI Rules Setup ===" -ForegroundColor Cyan
    Write-Host "1) Global (Antigravity, Claude Code, Codex, OpenCode)"
    Write-Host "2) Local project directory"
    $choice = Read-Host "Select [1/2, default: 1]"
    if (-not $choice) { $choice = "1" }

    if ($choice -eq "2") {
        $targetDir = Read-Host "Target directory [default: .]"
        if (-not $targetDir) { $targetDir = (Get-Location).Path }
        $resolvedDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($targetDir)
        if (-not (Test-Path $resolvedDir)) {
            Write-Host "`n[!] Directory does not exist: $resolvedDir" -ForegroundColor Red
            exit 1
        }
        $targets = @((Join-Path $resolvedDir "AGENTS.md"))
    } else {
        $targets = @(
            (Join-Path $env:USERPROFILE ".gemini\AGENTS.md"),
            (Join-Path $env:USERPROFILE ".claude\CLAUDE.md"),
            (Join-Path $env:USERPROFILE ".codex\AGENTS.md"),
            (Join-Path $env:USERPROFILE ".config\opencode\AGENTS.md")
        )
    }

    $tempFile = $null
    $sourceFile = $localSource
    try {
        if (-not $sourceFile) {
            $url = "https://raw.githubusercontent.com/FalcO0O/scripts/master/ai-setup/AGENTS.md"
            $tempFile = [System.IO.Path]::GetTempFileName()
            Write-Host "Downloading AGENTS.md from GitHub..."
            Invoke-WebRequest -Uri $url -OutFile $tempFile -ErrorAction Stop
            $sourceFile = $tempFile
        }

        $installed = @()
        foreach ($destFile in $targets) {
            $destDir = Split-Path -Path $destFile -Parent
            if (-not (Test-Path $destDir)) {
                try {
                    New-Item -ItemType Directory -Path $destDir -Force -ErrorAction Stop | Out-Null
                    Write-Host "[+] Created directory: $destDir" -ForegroundColor Green
                } catch {
                    Write-Host "`n[!] Failed to create directory ${destDir}: $_" -ForegroundColor Red
                    exit 1
                }
            }

            if (Test-Path $destFile) {
                Write-Host "`n[!] File already exists: $destFile" -ForegroundColor Yellow
                $overwrite = Read-Host "Overwrite? [y/N]"
                if ($overwrite -notmatch '^[yY]') {
                    Write-Host "[i] Skipped: $destFile" -ForegroundColor Yellow
                    continue
                }
                Copy-Item -Path $destFile -Destination "$destFile.bak" -Force -ErrorAction Stop
                Write-Host "[i] Backup created at: $destFile.bak" -ForegroundColor Yellow
            }

            Copy-Item -Path $sourceFile -Destination $destFile -Force -ErrorAction Stop
            $installed += $destFile
        }
    } catch {
        Write-Host "`n[!] Installation failed: $_" -ForegroundColor Red
        exit 1
    } finally {
        if ($tempFile -and (Test-Path $tempFile)) {
            Remove-Item -Path $tempFile -Force -ErrorAction SilentlyContinue
        }
    }

    if ($installed.Count -eq 0) {
        Write-Host "`n[i] Cancelled - no files modified." -ForegroundColor Yellow
        exit 0
    }

    Write-Host "`n[+] Done! Installed rules to:" -ForegroundColor Green
    foreach ($path in $installed) {
        Write-Host "    $path" -ForegroundColor Gray
    }

    if ($choice -ne "2") {
        $legacyGemini = Join-Path $env:USERPROFILE ".gemini\GEMINI.md"
        if (Test-Path $legacyGemini) {
            Write-Host "`n[!] Legacy file detected: $legacyGemini (remove it to avoid duplicate/conflicting rules)." -ForegroundColor Yellow
        }
    }
    exit 0
}
