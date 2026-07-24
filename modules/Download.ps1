<#
.SYNOPSIS
    Core download logic and argument builder for yt-dlp
#>

$global:CurrentMediaFolder = ""
$global:CurrentAssetsFolder = ""

function Build-BaseArgs {
    $argsArray = @(
        "--no-warnings",
        "--ignore-errors",
        "--quiet",            
        "--progress",         
        "--progress-template", "download:Downloading Media: [%(progress._percent_str)s] | %(progress._downloaded_bytes_str)s of %(progress._total_bytes_str)s | ETA: %(progress._eta_str)s | Speed: %(progress._speed_str)s",
        
        "--progress-template", "download-title:Yt pro downloader - [%(progress._percent_str)s] | ETA: %(progress._eta_str)s",
        "--progress-template", "postprocess-title:Yt pro downloader - Processing Media...",
        "--console-title", 
        
        "--concurrent-fragments", "$($global:AppConfig.ConcurrentDownloads)",
        "--retries", "$($global:AppConfig.Retries)",
        "--download-archive", $global:HistoryPath, 
        "--restrict-filenames",
        "--no-overwrites",
        "--paths", "home:$global:CurrentMediaFolder",
        "--paths", "thumbnail:$global:CurrentAssetsFolder",
        "--paths", "subtitle:$global:CurrentAssetsFolder",
        "--paths", "infojson:$global:CurrentAssetsFolder"
    )

    if (-not [string]::IsNullOrWhiteSpace($global:AppConfig.CookieFile) -and (Test-Path $global:AppConfig.CookieFile)) {
        $argsArray += "--cookies", "$($global:AppConfig.CookieFile)"
    }

    $proxy = Get-RandomProxy
    if ($proxy) { $argsArray += "--proxy", $proxy }
    return $argsArray
}

function Build-VideoArgs {
    $argsArray = @(
        "--format", "bestvideo+bestaudio/best",
        "--merge-output-format", "mp4",
        "--sponsorblock-remove", "all",
        "--audio-multistreams"
    )

    if ($global:AppConfig.EmbedThumbnail) { $argsArray += "--embed-thumbnail" }
    if ($global:AppConfig.EmbedMetadata)  { $argsArray += "--embed-metadata" }
    if ($global:AppConfig.EmbedChapters)  { $argsArray += "--embed-chapters" }
    if ($global:AppConfig.SaveJSON)       { $argsArray += "--write-info-json" }
    
    if ($global:AppConfig.SaveSubtitles)  { 
        $argsArray += "--write-subs"
        $argsArray += "--write-auto-subs"
        $argsArray += "--sub-langs", "en.*,ur.*,hi.*"
    }
    return $argsArray
}

function Build-AudioArgs {
    $argsArray = @(
        "--extract-audio",
        "--audio-format", "mp3",
        "--audio-quality", "0",
        "--audio-multistreams"
    )
    
    if ($global:AppConfig.EmbedThumbnail) { $argsArray += "--embed-thumbnail" }
    if ($global:AppConfig.EmbedMetadata)  { $argsArray += "--embed-metadata" }
    if ($global:AppConfig.SaveSubtitles)  { 
        $argsArray += "--write-subs"
        $argsArray += "--write-auto-subs"
        $argsArray += "--sub-langs", "en.*,ur.*,hi.*"
    }
    return $argsArray
}

function Request-URL([string]$Prompt="Paste Video/Playlist/Channel URL") {
    $clip = Get-ClipboardUrl
    if ($clip) {
        $ans = Read-Host "Found URL in clipboard: $clip `nPress [Enter] to use this, or paste a new URL"
        if ([string]::IsNullOrWhiteSpace($ans) -or $ans -match "^[yY]$") { return $clip } 
        elseif ($ans -match "^https?://") { return $ans }
    }
    return Read-Host $Prompt
}

function Get-SubfolderName([string]$Type) {
    $ans = Read-Host "Create a subfolder for this $($Type)? [Y/N] (Default: N)"
    if ($ans -match "^[yY]$") {
        $folderName = Read-Host "Enter Folder Name"
        return ($folderName -replace '[<>:"/\\|?*]', '')
    }
    return $null
}

function Set-DownloadPaths {
    param([string]$Type, [string]$Subfolder)
    
    $baseMedia = if ($Type -eq "Video") { $global:VideosFolder } else { $global:AudioFolder }
    $global:CurrentMediaFolder = $baseMedia
    $global:CurrentAssetsFolder = $global:AssetsFolder

    if ($Subfolder) {
        $global:CurrentMediaFolder = Join-Path $baseMedia $Subfolder
        $global:CurrentAssetsFolder = Join-Path $global:AssetsFolder $Subfolder
    }

    if (-not (Test-Path $global:CurrentMediaFolder)) { New-Item -ItemType Directory -Path $global:CurrentMediaFolder -Force | Out-Null }
    if (-not (Test-Path $global:CurrentAssetsFolder)) { New-Item -ItemType Directory -Path $global:CurrentAssetsFolder -Force | Out-Null }
}

function Execute-YTDLP {
    param(
        [array]$BaseArgs,
        [string]$Mode,
        [array]$Urls
    )
    
    Write-Host "`nReady to Execute." -ForegroundColor Cyan
    $bgChoice = Read-Host "Press [Enter] to download here, or type [B] to run in a Background Window"
    
    # 1. IMMEDIATELY CLEAR HOST ONCE CHOICE IS MADE
    Clear-Host

    if ($bgChoice -match "^[bB]$") {
        Write-Host "Task handed off to Background Window! Returning to Menu..." -ForegroundColor Green
        
        $argString = ""
        foreach ($arg in $BaseArgs) { $argString += "'$($arg -replace "'", "''")'," }
        $argString = $argString.TrimEnd(",")
        
        $urlString = ""
        foreach ($u in $Urls) { $urlString += "'$($u -replace "'", "''")'," }
        $urlString = $urlString.TrimEnd(",")
        
        $bgScript = @"
`$Host.UI.RawUI.WindowTitle = 'Yt pro downloader - Background Worker'
`$BaseArgs = @($argString)
`$Urls = @($urlString)
`$Mode = '$Mode'

if (`$Mode -eq 'Playlist') {
    `$url = `$Urls[0]
    Clear-Host
    Write-Host "Fetching playlist data... Please wait." -ForegroundColor Yellow
    `$cookieArgs = @()
    `$cookieIndex = `$BaseArgs.IndexOf('--cookies')
    if (`$cookieIndex -ge 0) { `$cookieArgs = @('--cookies', `$BaseArgs[`$cookieIndex+1]) }
    
    `$jsonRaw = (yt-dlp --flat-playlist --dump-json @cookieArgs `$url 2> `$null)
    if (`$jsonRaw) {
        `$json = `$jsonRaw | Where-Object { `$_ -match '^\s*{' } | ForEach-Object { `$_ | ConvertFrom-Json }
        `$total = @(`$json).Count
        
        for (`$i = 0; `$i -lt `$total; `$i++) {
            Clear-Host
            Write-Host "Task `$(`$i+1)/`$total" -ForegroundColor Cyan
            Write-Host "`$(`$i+1)) `$(`$json[`$i].title)" -ForegroundColor White
            Write-Host "`nStarting Download..." -ForegroundColor Yellow
            
            `$taskArgs = `$BaseArgs + "--playlist-items" + "`$(`$i+1)" + `$url
            & yt-dlp @taskArgs
            
            if (`$LASTEXITCODE -eq 0 -or `$LASTEXITCODE -eq 101) { Write-Host "`n✅ Download Completed" -ForegroundColor Green }
            Start-Sleep 1
        }
    } else {
        Write-Host "❌ Failed to fetch playlist data." -ForegroundColor Red
    }
} else {
    `$total = `$Urls.Count
    for (`$i = 0; `$i -lt `$total; `$i++) {
        Clear-Host
        Write-Host "Task `$(`$i+1)/`$total" -ForegroundColor Cyan
        Write-Host "Fetching media info..." -ForegroundColor Gray
        
        `$title = (yt-dlp --print title `$Urls[`$i] 2>`$null) | Select-Object -Last 1
        if (-not `$title) { `$title = "Unknown Title" }
        
        Clear-Host
        Write-Host "Task `$(`$i+1)/`$total" -ForegroundColor Cyan
        Write-Host "`$(`$i+1)) `$title" -ForegroundColor White
        Write-Host "`nStarting Download..." -ForegroundColor Yellow
        
        `$taskArgs = `$BaseArgs + `$Urls[`$i]
        & yt-dlp @taskArgs
        
        if (`$LASTEXITCODE -eq 0 -or `$LASTEXITCODE -eq 101) { Write-Host "`n✅ Download Completed" -ForegroundColor Green }
        Start-Sleep 1
    }
}
Write-Host "`nAll tasks finished. Press any key to close..."
`$null = `$Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
"@
        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($bgScript))
        Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Normal -EncodedCommand $encoded"
        Start-Sleep -Seconds 2
        return
    }
    
    # ==========================================
    # FOREGROUND EXECUTION UI
    # ==========================================
    if ($Mode -eq 'Playlist') {
        $url = $Urls[0]
        Write-Host "Fetching playlist data... Please wait." -ForegroundColor Yellow
        
        $cookieArgs = @()
        $cookieIndex = $BaseArgs.IndexOf('--cookies')
        if ($cookieIndex -ge 0) { $cookieArgs = @('--cookies', $BaseArgs[$cookieIndex+1]) }
        
        # Pre-fetch the playlist payload for precise task enumeration
        $jsonRaw = (yt-dlp --flat-playlist --dump-json @cookieArgs $url 2> $null)
        
        if ($jsonRaw) {
            # Safely parses NDJSON files specifically required by PowerShell 5.1
            $json = $jsonRaw | Where-Object { $_ -match '^\s*{' } | ForEach-Object { $_ | ConvertFrom-Json }
            $total = @($json).Count
            
            for ($i = 0; $i -lt $total; $i++) {
                Clear-Host
                Write-Host "Task $($i+1)/$total" -ForegroundColor Cyan
                Write-Host "$($i+1)) $($json[$i].title)" -ForegroundColor White
                Write-Host "`nStarting Download..." -ForegroundColor Yellow
                
                $taskArgs = $BaseArgs + "--playlist-items" + "$($i+1)" + $url
                & yt-dlp @taskArgs
                
                if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 101) { 
                    Write-Host "`n✅ Download Completed" -ForegroundColor Green 
                    Show-ToastNotification -Title "Yt pro downloader" -Message "Task $($i+1) Completed Successfully!"
                } else {
                    Write-Host "`n❌ Download Failed (Code: $LASTEXITCODE)." -ForegroundColor Red
                    Write-Host "Note: Ensure your cookies.txt file is linked in settings if video is restricted." -ForegroundColor Gray
                }
                Start-Sleep 1
            }
        } else {
            Write-Host "❌ Failed to fetch playlist data. Ensure your cookie file is linked if the playlist is restricted." -ForegroundColor Red
            Start-Sleep 3
        }
    } else {
        # Single & Batch UI Flow
        $total = $Urls.Count
        for ($i = 0; $i -lt $total; $i++) {
            Clear-Host
            Write-Host "Task $($i+1)/$total" -ForegroundColor Cyan
            Write-Host "Fetching media info..." -ForegroundColor Gray
            
            $title = (yt-dlp --print title $Urls[$i] 2>$null) | Select-Object -Last 1
            if (-not $title) { $title = "Unknown Title" }
            
            Clear-Host
            Write-Host "Task $($i+1)/$total" -ForegroundColor Cyan
            Write-Host "$($i+1)) $title" -ForegroundColor White
            Write-Host "`nStarting Download..." -ForegroundColor Yellow
            
            $taskArgs = $BaseArgs + $Urls[$i]
            & yt-dlp @taskArgs
            
            if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 101) { 
                Write-Host "`n✅ Download Completed" -ForegroundColor Green
                Show-ToastNotification -Title "Yt pro downloader" -Message "Task $($i+1) Completed Successfully!"
            } else {
                Write-Host "`n❌ Download Failed (Code: $LASTEXITCODE)." -ForegroundColor Red
                Write-Host "Note: Ensure your cookies.txt file is linked in settings if video is restricted." -ForegroundColor Gray
            }
            Start-Sleep 1
        }
    }
    $Host.UI.RawUI.WindowTitle = "Yt pro downloader"
}

function Invoke-VideoDownload {
    $loop = $true
    while ($loop) {
        $Host.UI.RawUI.WindowTitle = "Yt pro downloader - Video Download"
        Clear-Host
        Write-Host "==========================================" -ForegroundColor Cyan
        Write-Host "          VIDEO DOWNLOAD MODES            " -ForegroundColor Yellow
        Write-Host "==========================================" -ForegroundColor Cyan
        Write-Host " 1. Single Video Download"
        Write-Host " 2. Batch Video Download"
        Write-Host " 3. Playlist Download"
        Write-Host " 4. Back to Main Menu"
        
        $mode = Read-Host "Select an option"
        
        switch ($mode) {
            "1" {
                $url = Request-URL
                if ([string]::IsNullOrWhiteSpace($url)) { continue }
                Set-DownloadPaths -Type "Video" -Subfolder $null
                
                $argsList = Build-BaseArgs
                $argsList += Build-VideoArgs
                $argsList += "--output", "%(title)s.%(ext)s"
                
                Execute-YTDLP -BaseArgs $argsList -Mode "Single" -Urls @($url)
                
                $nextTask = Read-Host "`nAny Next Task for Video? [y/N]"
                if ($nextTask -notmatch "^[yY]$") { $loop = $false }
            }
            "2" {
                $batchLoop = $true
                while ($batchLoop) {
                    $subfolder = Get-SubfolderName -Type "batch"
                    Set-DownloadPaths -Type "Video" -Subfolder $subfolder
                    
                    $urlsRaw = Read-Host "Enter up to 10 video URLs, separated by commas (,)"
                    $urls = $urlsRaw -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" } | Select-Object -First 10
                    
                    if ($urls.Count -gt 0) {
                        $argsList = Build-BaseArgs
                        $argsList += Build-VideoArgs
                        $argsList += "--output", "%(title)s.%(ext)s"
                        
                        Execute-YTDLP -BaseArgs $argsList -Mode "Batch" -Urls $urls
                    }
                    
                    $nextTask = Read-Host "`nWould you like to process another batch? [y/N] (Default: N)"
                    if ($nextTask -notmatch "^[yY]$") { $batchLoop = $false; $loop = $false }
                }
            }
            "3" {
                $url = Request-URL "Paste Playlist URL"
                if ([string]::IsNullOrWhiteSpace($url)) { continue }
                $subfolder = Get-SubfolderName -Type "playlist"
                Set-DownloadPaths -Type "Video" -Subfolder $subfolder
                
                $argsList = Build-BaseArgs
                $argsList += Build-VideoArgs
                $argsList += "--output", "%(playlist_index)s - %(title)s.%(ext)s"
                
                Execute-YTDLP -BaseArgs $argsList -Mode "Playlist" -Urls @($url)
                
                $nextTask = Read-Host "`nAny Next Task for Video Playlist? [y/N]"
                if ($nextTask -notmatch "^[yY]$") { $loop = $false }
            }
            "4" { $loop = $false }
        }
    }
}

function Invoke-AudioDownload {
    $loop = $true
    while ($loop) {
        $Host.UI.RawUI.WindowTitle = "Yt pro downloader - Audio Download"
        Clear-Host
        Write-Host "==========================================" -ForegroundColor Cyan
        Write-Host "          AUDIO DOWNLOAD MODES            " -ForegroundColor Yellow
        Write-Host "==========================================" -ForegroundColor Cyan
        Write-Host " 1. Single Audio Download"
        Write-Host " 2. Batch Audio Download"
        Write-Host " 3. Playlist Download"
        Write-Host " 4. Back to Main Menu"
        
        $mode = Read-Host "Select an option"
        
        switch ($mode) {
            "1" {
                $url = Request-URL
                if ([string]::IsNullOrWhiteSpace($url)) { continue }
                Set-DownloadPaths -Type "Audio" -Subfolder $null
                
                $argsList = Build-BaseArgs
                $argsList += Build-AudioArgs
                $argsList += "--output", "%(title)s.%(ext)s"
                
                Execute-YTDLP -BaseArgs $argsList -Mode "Single" -Urls @($url)
                
                $nextTask = Read-Host "`nAny Next Task for Audio? [y/N]"
                if ($nextTask -notmatch "^[yY]$") { $loop = $false }
            }
            "2" {
                $batchLoop = $true
                while ($batchLoop) {
                    $subfolder = Get-SubfolderName -Type "batch"
                    Set-DownloadPaths -Type "Audio" -Subfolder $subfolder
                    
                    $urlsRaw = Read-Host "Enter up to 10 audio URLs, separated by commas (,)"
                    $urls = $urlsRaw -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" } | Select-Object -First 10
                    
                    if ($urls.Count -gt 0) {
                        $argsList = Build-BaseArgs
                        $argsList += Build-AudioArgs
                        $argsList += "--output", "%(title)s.%(ext)s"
                        
                        Execute-YTDLP -BaseArgs $argsList -Mode "Batch" -Urls $urls
                    }
                    
                    $nextTask = Read-Host "`nWould you like to process another batch? [y/N] (Default: N)"
                    if ($nextTask -notmatch "^[yY]$") { $batchLoop = $false; $loop = $false }
                }
            }
            "3" {
                $url = Request-URL "Paste Playlist URL"
                if ([string]::IsNullOrWhiteSpace($url)) { continue }
                $subfolder = Get-SubfolderName -Type "playlist"
                Set-DownloadPaths -Type "Audio" -Subfolder $subfolder
                
                $argsList = Build-BaseArgs
                $argsList += Build-AudioArgs
                $argsList += "--output", "%(playlist_index)s - %(title)s.%(ext)s"
                
                Execute-YTDLP -BaseArgs $argsList -Mode "Playlist" -Urls @($url)
                
                $nextTask = Read-Host "`nAny Next Task for Audio Playlist? [y/N]"
                if ($nextTask -notmatch "^[yY]$") { $loop = $false }
            }
            "4" { $loop = $false }
        }
    }
}