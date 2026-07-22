<#
.SYNOPSIS
    Background Automation and Task Scheduling
#>

function Initialize-Queue {
    $global:QueuePath = Join-Path $global:AppRoot "queue.txt"
    if (-not (Test-Path $global:QueuePath)) {
        New-Item -ItemType File -Path $global:QueuePath -Force | Out-Null
        Add-Content -Path $global:QueuePath -Value "# Paste YouTube URLs here (one per line) for overnight syncing."
    }
}

function Enable-BackgroundSync {
    $taskName = "YtPro_NightlySync"
    if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
    }
    $trigger = New-ScheduledTaskTrigger -Daily -At 2:00AM
    $actionScript = "yt-dlp --batch-file `"$global:QueuePath`" --download-archive `"$global:HistoryPath`" --paths `"home:D:\YouTube Downloader\Videos`""
    
    if (-not [string]::IsNullOrWhiteSpace($global:AppConfig.CookieString)) {
        $actionScript += " --add-header `"Cookie: $($global:AppConfig.CookieString)`""
    }

    $action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-WindowStyle Hidden -Command `"$actionScript`""
    Register-ScheduledTask -TaskName $taskName -Trigger $trigger -Action $action -Description "Nightly auto-download for Yt pro downloader" -RunLevel Highest | Out-Null
    Write-Host "Background Sync ENABLED." -ForegroundColor Green
    Start-Sleep 2
}

function Disable-BackgroundSync {
    $taskName = "YtPro_NightlySync"
    if (Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
        Write-Host "Background Sync DISABLED." -ForegroundColor Yellow
    } else {
        Write-Host "Background Sync is already disabled." -ForegroundColor Gray
    }
    Start-Sleep 2
}