<#
.SYNOPSIS
    Folder and dependency management
#>

function Initialize-Folders {
    # REQUIREMENT 1 & 9: Default Download Structure
    $global:DownloaderRoot = "D:\YouTube Downloader"
    $global:VideosFolder = Join-Path $global:DownloaderRoot "Videos"
    $global:AudioFolder = Join-Path $global:DownloaderRoot "Audio"
    $global:AssetsFolder = Join-Path $global:DownloaderRoot "Assets"

    $folders = @($global:DownloaderRoot, $global:VideosFolder, $global:AudioFolder, $global:AssetsFolder)
    foreach ($folder in $folders) {
        if (-not (Test-Path $folder)) {
            New-Item -ItemType Directory -Path $folder -Force | Out-Null
        }
    }
    
    # REQUIREMENT 14: Keep Project Files Separate in AppRoot
    if (-not (Test-Path $global:HistoryPath)) {
        New-Item -ItemType File -Path $global:HistoryPath -Force | Out-Null
    }
}

function Invoke-WingetInstall {
    param ([string]$PackageId, [string]$PackageName)
    try {
        $process = Start-Process winget -ArgumentList "install --exact --id $PackageId --silent --accept-package-agreements --accept-source-agreements" -Wait -NoNewWindow -PassThru
        if ($process.ExitCode -eq 0) {
            Write-Host "[SUCCESS] $PackageName has been downloaded and installed!" -ForegroundColor Green
            Write-Log "$PackageName installed." "SUCCESS"
        } else {
            Write-Host "[ERROR] Failed to install $PackageName. Winget exit code: $($process.ExitCode)" -ForegroundColor Red
        }
    } catch {
        Write-Host "[ERROR] Winget execution failed for $PackageName. $_" -ForegroundColor Red
    }
}

function Invoke-PrerequisiteChecks {
    Write-Host "Verifying required software packages..." -ForegroundColor Cyan
    $missingPackages = $false
    
    if (-not (Get-Command "git" -ErrorAction SilentlyContinue)) {
        $missingPackages = $true
        Write-Host "`n[WARNING] Git is not installed. Downloading automatically..." -ForegroundColor Yellow
        Invoke-WingetInstall -PackageId "Git.Git" -PackageName "Git"
        $env:Path += ";C:\Program Files\Git\cmd"
    }

    if (-not (Get-Command "ffmpeg" -ErrorAction SilentlyContinue)) {
        $missingPackages = $true
        Write-Host "`n[WARNING] FFmpeg is not installed. Downloading automatically..." -ForegroundColor Yellow
        Invoke-WingetInstall -PackageId "Gyan.FFmpeg" -PackageName "FFmpeg"
        $ffmpegPath = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\Gyan.FFmpeg_*\ffmpeg*\bin"
        $resolved = Get-ChildItem -Path $ffmpegPath -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($resolved) { $env:Path += ";$($resolved.FullName)" }
    }

    if (-not (Get-Command "yt-dlp" -ErrorAction SilentlyContinue)) {
        $missingPackages = $true
        Write-Host "`n[WARNING] yt-dlp is not installed. Downloading automatically..." -ForegroundColor Yellow
        Invoke-WingetInstall -PackageId "yt-dlp.yt-dlp" -PackageName "yt-dlp"
    }

    if ($missingPackages) {
        Write-Host "`nAll missing packages have been processed." -ForegroundColor Green
        Start-Sleep -Seconds 2
    } else {
        Write-Host "All prerequisites are installed and ready." -ForegroundColor Green
    }
}