<#
.SYNOPSIS
    Yt pro downloader - Main Entry Point
#>

if ($PSVersionTable.PSVersion.Major -lt 5) {
    Write-Host "CRITICAL ERROR: Yt pro downloader requires PowerShell 5.1 or higher." -ForegroundColor Red
    Pause
    exit
}

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# Set the default Window Title
$Host.UI.RawUI.WindowTitle = "Yt pro downloader"

$processName = [System.Diagnostics.Process]::GetCurrentProcess().ProcessName
if ($processName -eq "powershell" -or $processName -eq "pwsh") {
    $global:AppRoot = $PSScriptRoot
} else {
    $global:AppRoot = Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
}

$global:ModulesPath = Join-Path $global:AppRoot "modules"
$global:ConfigPath = Join-Path $global:AppRoot "config.json"
$global:HistoryPath = Join-Path $global:AppRoot "download_history.txt"
$global:LogsDir = Join-Path $global:AppRoot "logs"

$requiredModules = @('Utility.ps1', 'Config.ps1', 'Folder.ps1', 'Update.ps1', 'Download.ps1', 'Menu.ps1', 'Network.ps1', 'Automation.ps1')
foreach ($module in $requiredModules) {
    $modulePath = Join-Path $global:ModulesPath $module
    if (Test-Path $modulePath) {
        . $modulePath
    } else {
        Write-Host "FATAL: Missing required module -> $module" -ForegroundColor Red
        Pause
        exit
    }
}

try {
    Clear-Host
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "           Yt pro downloader              " -ForegroundColor Yellow
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "Initializing system... Please wait.`n" -ForegroundColor Gray
    
    Initialize-Folders
    Initialize-Proxies
    Initialize-Queue
    
    $global:AppConfig = Load-AppConfig
    Initialize-Logger
    Write-Log "Yt pro downloader Session Started" "INFO"
    
    Check-InternetConnection
    Invoke-PrerequisiteChecks
    
    Update-YTDLP -Silent $true

    Show-MainMenu
}
catch {
    Write-Host "An unhandled exception occurred during startup: $_" -ForegroundColor Red
    if (Get-Command Write-Log -ErrorAction SilentlyContinue) { Write-Log "FATAL STARTUP ERROR: $_" "ERROR" }
    Pause
}