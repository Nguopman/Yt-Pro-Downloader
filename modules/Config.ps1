<#
.SYNOPSIS
    Configuration management
#>

function Load-AppConfig {
    $defaultConfig = [ordered]@{
        ConcurrentDownloads = 10
        Retries = 10
        EmbedThumbnail = $true
        EmbedMetadata = $true
        EmbedChapters = $true
        SaveJSON = $true
        SaveSubtitles = $true
        CookieFile = ""  # Replaced CookieString with CookieFile path
        ThemeColorMain = "Cyan"
        ThemeColorAccent = "Yellow"
    }

    if (-not (Test-Path $global:ConfigPath)) {
        $defaultConfig | ConvertTo-Json | Set-Content -Path $global:ConfigPath -Force
        return (Get-Content $global:ConfigPath | ConvertFrom-Json)
    } else {
        $loadedConfig = Get-Content $global:ConfigPath | ConvertFrom-Json
        $configUpdated = $false
        
        foreach ($key in $defaultConfig.Keys) {
            if ($null -eq ($loadedConfig | Get-Member -Name $key -MemberType Properties -ErrorAction SilentlyContinue)) {
                $loadedConfig | Add-Member -MemberType NoteProperty -Name $key -Value $defaultConfig[$key]
                $configUpdated = $true
            }
        }
        
        if ($configUpdated) {
            $loadedConfig | ConvertTo-Json -Depth 10 | Set-Content -Path $global:ConfigPath -Force
        }
        return $loadedConfig
    }
}

function Save-AppConfig {
    $global:AppConfig | ConvertTo-Json -Depth 10 | Set-Content -Path $global:ConfigPath -Force
    Write-Log "Configuration saved successfully." "INFO"
}

function Show-SettingsMenu {
    $loop = $true
    while ($loop) {
        $Host.UI.RawUI.WindowTitle = "Yt pro downloader - Settings"
        Clear-Host
        Write-Host "==========================================" -ForegroundColor $global:AppConfig.ThemeColorMain
        Write-Host "       Yt pro downloader - SETTINGS       " -ForegroundColor $global:AppConfig.ThemeColorAccent
        Write-Host "==========================================" -ForegroundColor $global:AppConfig.ThemeColorMain
        Write-Host "1. Manage YouTube Cookies (Auth File)"
        Write-Host "2. Concurrent Fragments: $($global:AppConfig.ConcurrentDownloads)"
        Write-Host "3. Max Retries: $($global:AppConfig.Retries)"
        Write-Host "4. Toggle Embed Thumbnail: $($global:AppConfig.EmbedThumbnail)"
        Write-Host "5. Toggle Embed Metadata: $($global:AppConfig.EmbedMetadata)"
        Write-Host "6. Toggle Save Subtitles: $($global:AppConfig.SaveSubtitles)"
        Write-Host "7. Background Sync Settings"
        Write-Host "8. Back to Main Menu"
        Write-Host "==========================================" -ForegroundColor $global:AppConfig.ThemeColorMain
        
        $choice = Read-Host "Select an option"
        
        switch ($choice) {
            "1" { Manage-Cookies }
            "2" { $global:AppConfig.ConcurrentDownloads = [int](Read-Host "Enter concurrent downloads (1-20)") }
            "3" { $global:AppConfig.Retries = [int](Read-Host "Enter max retries") }
            "4" { $global:AppConfig.EmbedThumbnail = -not $global:AppConfig.EmbedThumbnail }
            "5" { $global:AppConfig.EmbedMetadata = -not $global:AppConfig.EmbedMetadata }
            "6" { $global:AppConfig.SaveSubtitles = -not $global:AppConfig.SaveSubtitles }
            "7" { Manage-BackgroundSync }
            "8" { Save-AppConfig; $loop = $false }
        }
    }
}

function Manage-Cookies {
    $cLoop = $true
    while ($cLoop) {
        Clear-Host
        Write-Host "==========================================" -ForegroundColor Cyan
        Write-Host "          COOKIE MANAGEMENT               " -ForegroundColor Yellow
        Write-Host "==========================================" -ForegroundColor Cyan
        
        if (-not [string]::IsNullOrWhiteSpace($global:AppConfig.CookieFile) -and (Test-Path $global:AppConfig.CookieFile)) {
            $status = "LINKED & ACTIVE"
            $statusColor = "Green"
        } else {
            $status = "NOT CONFIGURED / FILE MISSING"
            $statusColor = "Red"
        }
        
        Write-Host "Current Cookie File Status: $status" -ForegroundColor $statusColor
        Write-Host "------------------------------------------"
        Write-Host "1. Link new cookies.txt File"
        Write-Host "2. Unlink existing file"
        Write-Host "3. Back"
        Write-Host "==========================================" -ForegroundColor Cyan
        
        $choice = Read-Host "Select an option"
        switch ($choice) {
            "1" {
                Write-Host "`nSimply drag and drop your downloaded cookies.txt file into this window" -ForegroundColor Yellow
                $newPath = Read-Host "Or paste the full path manually"
                
                # Remove quotes if the user drag-and-dropped the file
                $cleanPath = $newPath -replace '"', '' 
                
                if (Test-Path $cleanPath) {
                    $global:AppConfig.CookieFile = $cleanPath
                    Write-Host "`nCookie File Linked successfully!" -ForegroundColor Green
                    Start-Sleep 2
                } else {
                    Write-Host "`nError: Cannot find file at that path." -ForegroundColor Red
                    Start-Sleep 2
                }
            }
            "2" {
                $global:AppConfig.CookieFile = ""
                Write-Host "`nCookie Unlinked!" -ForegroundColor Green
                Start-Sleep 1
            }
            "3" { $cLoop = $false }
        }
    }
}

function Manage-BackgroundSync {
    Clear-Host
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "        BACKGROUND SYNC SETTINGS          " -ForegroundColor Yellow
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "What is Background Sync?" -ForegroundColor Yellow
    Write-Host "This feature creates a silent Windows Scheduled Task that runs"
    Write-Host "every night at 2:00 AM. It reads the URLs placed inside your"
    Write-Host "'queue.txt' file and automatically downloads them into the"
    Write-Host "default Videos folder without opening the app."
    Write-Host "------------------------------------------"
    
    $taskName = "YtPro_NightlySync"
    $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($task) {
        Write-Host "Current Status: ENABLED" -ForegroundColor Green
    } else {
        Write-Host "Current Status: DISABLED" -ForegroundColor Red
    }
    Write-Host "------------------------------------------"
    Write-Host "1. Enable Background Sync"
    Write-Host "2. Disable Background Sync"
    Write-Host "3. Back"
    
    $ans = Read-Host "Select an option"
    if ($ans -eq "1") { Enable-BackgroundSync } 
    elseif ($ans -eq "2") { Disable-BackgroundSync }
}