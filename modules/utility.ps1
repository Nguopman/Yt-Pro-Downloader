<#
.SYNOPSIS
    Utility functions for YTDLP PRO
#>

function Initialize-Logger {
    if (-not (Test-Path $global:LogsDir)) {
        New-Item -ItemType Directory -Path $global:LogsDir -Force | Out-Null
    }
    $dateStr = Get-Date -Format "yyyy-MM-dd"
    $global:CurrentLogFile = Join-Path $global:LogsDir "$dateStr.log"
    if (-not (Test-Path $global:CurrentLogFile)) {
        New-Item -ItemType File -Path $global:CurrentLogFile -Force | Out-Null
    }
}

function Write-Log {
    param (
        [Parameter(Mandatory=$true)]
        [string]$Message,
        
        [Parameter(Mandatory=$false)]
        [ValidateSet("INFO", "WARN", "ERROR", "SUCCESS")]
        [string]$Level = "INFO"
    )
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    Add-Content -Path $global:CurrentLogFile -Value $logEntry
}

function Check-InternetConnection {
    $retry = $true
    while ($retry) {
        Write-Host "Checking internet connection..." -ForegroundColor Cyan
        try {
            # Pure .NET HTTP Request - Compatible with PS 5.1 & PS 7+, bypasses ICMP ping blocks
            $request = [System.Net.WebRequest]::Create("https://www.google.com")
            $request.Timeout = 5000
            $response = $request.GetResponse()
            $response.Close()

            Write-Host "Internet Connected." -ForegroundColor Green
            $retry = $false
        } catch {
            Write-Host "[!] No Internet Connection Detected!" -ForegroundColor Red
            Write-Log "Internet check failed: $_" "ERROR"
            $ans = Read-Host "Press [R] to Retry or [E] to Exit"
            if ($ans.ToUpper() -eq 'E') {
                exit
            }
        }
    }
}

function Get-ClipboardUrl {
    try {
        $clip = Get-Clipboard -ErrorAction SilentlyContinue
        if ($clip -match "^https?://(www\.)?(youtube\.com|youtu\.be|twitch\.tv|vimeo\.com)/") {
            return $clip
        }
    } catch { }
    return $null
}

function Show-ToastNotification {
    param (
        [string]$Title,
        [string]$Message
    )
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $notifyIcon = New-Object System.Windows.Forms.NotifyIcon
        $notifyIcon.Icon = [System.Drawing.SystemIcons]::Information
        $notifyIcon.BalloonTipTitle = $Title
        $notifyIcon.BalloonTipText = $Message
        $notifyIcon.BalloonTipIcon = [System.Windows.Forms.ToolTipIcon]::Info
        $notifyIcon.Visible = $true
        $notifyIcon.ShowBalloonTip(3000)
        Start-Sleep -Seconds 3
        $notifyIcon.Dispose()
    } catch {
        Write-Log "Failed to show toast notification." "WARN"
        [System.Console]::Beep(800, 500)
    }
}

function Check-DiskSpace {
    param ([string]$Path)
    try {
        $drive = Split-Path $Path -Qualifier
        $volume = Get-Volume -DriveLetter $drive.Replace(":", "") -ErrorAction Stop
        $freeGB = [math]::Round($volume.SizeRemaining / 1GB, 2)
        if ($freeGB -lt 5) {
            Write-Host "WARNING: Only $freeGB GB remaining on drive $drive" -ForegroundColor Yellow
            Write-Log "Low disk space on $drive : $freeGB GB" "WARN"
        }
    } catch {
        Write-Log "Could not verify disk space for $Path" "WARN"
    }
}

function Out-ColorText {
    param (
        [string]$Text,
        [string]$ColorName
    )
    Write-Host $Text -ForegroundColor $ColorName -NoNewline
}