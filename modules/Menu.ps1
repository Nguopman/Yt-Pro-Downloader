<#
.SYNOPSIS
    Main UI and Menu System
#>

function Show-Help {
    $Host.UI.RawUI.WindowTitle = "Yt pro downloader - Help"
    Clear-Host
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "                HELP PAGE                 " -ForegroundColor Yellow
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "1. Video Download:"
    Write-Host "   Downloads full channels, playlists, or single videos."
    Write-Host "2. Audio Download:"
    Write-Host "   Extracts MP3 at highest quality. Great for music playlists."
    Write-Host "3. Authentication:"
    Write-Host "   Use the Cookie menu in Settings to bypass Bot checks."
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "Press any key to return..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Show-About {
    $Host.UI.RawUI.WindowTitle = "Yt pro downloader - About"
    Clear-Host
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "                  ABOUT                   " -ForegroundColor Yellow
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "Project Name: Yt pro downloader"
    Write-Host "Author: Syed Mohsin Abbas"
    Write-Host "GitHub: https://github.com/nguopman"
    Write-Host "LinkedIn: http://linkedin.com/in/syedman1"
    Write-Host "Version: 2.0.0 Enterprise"
    Write-Host "PowerShell: $($PSVersionTable.PSVersion.ToString())"
    
    $ytVer = (yt-dlp --version) 2>$null
    $ffVer = (ffmpeg -version | Select-Object -First 1) 2>$null
    
    Write-Host "yt-dlp Package: $ytVer"
    Write-Host "FFmpeg Package: $ffVer"
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "Press any key to return..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Show-MainMenu {
    $mainLoop = $true
    while ($mainLoop) {
        # Reset Window Title to default when returning to menu
        $Host.UI.RawUI.WindowTitle = "Yt pro downloader"
        
        Clear-Host
        Write-Host "==========================================" -ForegroundColor $global:AppConfig.ThemeColorMain
        Write-Host "           Yt pro downloader              " -ForegroundColor $global:AppConfig.ThemeColorAccent
        Write-Host "==========================================" -ForegroundColor $global:AppConfig.ThemeColorMain
        Write-Host " 1. Highest Quality Video"
        Write-Host " 2. Highest Quality Audio MP3"
        Write-Host " 3. Open Downloads Folder"
        Write-Host " 4. Settings"
        Write-Host " 5. Help"
        Write-Host " 6. About"
        Write-Host " 7. Exit"
        Write-Host "==========================================" -ForegroundColor $global:AppConfig.ThemeColorMain
        
        $selection = Read-Host "Select an option"

        switch ($selection) {
            "1" { Invoke-VideoDownload }
            "2" { Invoke-AudioDownload }
            "3" { Invoke-Item $global:DownloaderRoot -ErrorAction SilentlyContinue }
            "4" { Show-SettingsMenu }
            "5" { Show-Help }
            "6" { Show-About }
            "7" { 
                Write-Host "`nExiting Yt pro downloader... Goodbye!" -ForegroundColor Green
                Write-Log "Session Ended normally." "INFO"
                $mainLoop = $false 
                Start-Sleep -Seconds 1
            }
            Default { 
                Write-Host "Invalid selection. Please choose an option from the menu." -ForegroundColor Red
                Start-Sleep -Seconds 1 
            }
        }
    }
}