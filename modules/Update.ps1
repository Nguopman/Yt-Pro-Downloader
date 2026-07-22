<#
.SYNOPSIS
    Update module for yt-dlp
#>

function Update-YTDLP {
    param (
        [bool]$Silent = $false
    )
    if (-not $Silent) { Write-Host "Checking for yt-dlp updates..." -ForegroundColor Cyan }
    Write-Log "Triggered yt-dlp update check." "INFO"
    try {
        $updateOutput = yt-dlp -U 2>&1
        if ($updateOutput -match "yt-dlp is up to date" -or $updateOutput -match "latest version") {
            if (-not $Silent) { Write-Host "yt-dlp is already up to date." -ForegroundColor Green }
            Write-Log "yt-dlp is up to date." "INFO"
        } else {
            if (-not $Silent) { Write-Host "yt-dlp updated successfully." -ForegroundColor Green }
            Write-Log "yt-dlp updated." "SUCCESS"
        }
    } catch {
        if (-not $Silent) { Write-Host "Error updating yt-dlp. Run as admin?" -ForegroundColor Red }
        Write-Log "Failed to update yt-dlp: $_" "ERROR"
    }
    if (-not $Silent) {
        Write-Host "Press any key to continue..."
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    }
}