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
        "--console-title", # This automatically updates the title bar with Sponsorblock & download progress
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

    if (-not [string]::IsNullOrWhiteSpace($global:AppConfig.CookieString)) {
        $argsArray += "--add-header"
        $argsArray += "Cookie: $($global:AppConfig.CookieString)"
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
    param([array]$ArgsList)
    
    Write-Host "`nReady to Execute." -ForegroundColor Cyan
    $bgChoice = Read-Host "Press [Enter] to download here, or type [B] to run in a Background Window"
    
    if ($bgChoice -match "^[bB]$") {
        Write-Host "Launching Detached Background Worker..." -ForegroundColor Yellow
        
        $argString = ""
        foreach ($arg in $ArgsList) {
            $escapedArg = $arg -replace "'", "''"
            $argString += "'$escapedArg', "
        }
        $argString = $argString.TrimEnd(", ")
        
        $script = @"
        `$Host.UI.RawUI.WindowTitle = 'Yt pro downloader - Background Worker'
        Clear-Host
        Write-Host '==========================================' -ForegroundColor Cyan
        Write-Host '   Yt pro downloader - BACKGROUND WORKER  ' -ForegroundColor Yellow
        Write-Host '==========================================' -ForegroundColor Cyan
        Write-Host 'Downloading in progress... You can safely close this window when done.' -ForegroundColor Gray
        Write-Host ''
        
        `$argsArray = @($argString)
        try {
            & yt-dlp @argsArray
            if (`$LASTEXITCODE -eq 0 -or `$LASTEXITCODE -eq 101) {
                Write-Host '`n[SUCCESS] Task Completed Successfully!' -ForegroundColor Green
            } else {
                Write-Host '`n[ERROR] Task Finished with Errors (Code: `$LASTEXITCODE).' -ForegroundColor Red
                Write-Host 'Check your network connection or cookie authentication.' -ForegroundColor Yellow
            }
        } catch {
            Write-Host '`nException during execution: `$_' -ForegroundColor Red
        }
        Write-Host '`nPress any key to close this window...'
        `$null = `$Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
"@
        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))
        Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Normal -EncodedCommand $encoded"
        
        Write-Host "Task handed off to Background Window! Returning to Menu..." -ForegroundColor Green
        Start-Sleep -Seconds 2
        return
    }
    
    Write-Host "`nStarting Download..." -ForegroundColor Yellow
    try {
        & yt-dlp @ArgsList
        
        if ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 101) {
            Write-Host "`nDownload Completed Successfully!" -ForegroundColor Green
            Show-ToastNotification -Title "Yt pro downloader" -Message "Download Completed Successfully!"
        } else {
            Write-Host "`n[ERROR] Download Finished with Errors (Code: $LASTEXITCODE)." -ForegroundColor Red
            Write-Host "`n========================================================" -ForegroundColor Cyan
            Write-Host "YouTube needs to confirm that you are not a robot." -ForegroundColor Yellow
            Write-Host "Please add your YouTube browser cookies in Settings." -ForegroundColor Yellow
            Write-Host "--------------------------------------------------------" -ForegroundColor Gray
            Write-Host "Note: Authenticated browser cookies may be required for some downloads." -ForegroundColor Gray
            Write-Host "To extract cookies, use the 'Cookies Extractor' extension from the Chrome Web Store:" -ForegroundColor Gray
            Write-Host "https://chromewebstore.google.com/detail/cookies-extractor/gdbmkehljhmfcjgbjcfaklnabeccddna" -ForegroundColor Blue
            Write-Host "Open YouTube, click the extension, copy as 'Header Cookie', and paste it in Settings." -ForegroundColor Gray
            Write-Host "========================================================`n" -ForegroundColor Cyan
        }
    } catch {
        Write-Host "`nException during execution: $_" -ForegroundColor Red
    } finally {
        # Reset the console title after yt-dlp finishes using it
        $Host.UI.RawUI.WindowTitle = "Yt pro downloader"
    }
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
                $argsList += $url
                Execute-YTDLP -ArgsList $argsList
                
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
                        foreach ($url in $urls) { $argsList += $url }
                        
                        Execute-YTDLP -ArgsList $argsList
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
                $argsList += $url
                Execute-YTDLP -ArgsList $argsList
                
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
                $argsList += $url
                Execute-YTDLP -ArgsList $argsList
                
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
                        foreach ($url in $urls) { $argsList += $url }
                        
                        Execute-YTDLP -ArgsList $argsList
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
                $argsList += $url
                Execute-YTDLP -ArgsList $argsList
                
                $nextTask = Read-Host "`nAny Next Task for Audio Playlist? [y/N]"
                if ($nextTask -notmatch "^[yY]$") { $loop = $false }
            }
            "4" { $loop = $false }
        }
    }
}