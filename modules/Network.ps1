<#
.SYNOPSIS
    Network Evasion and Proxy Rotation Module
#>

function Initialize-Proxies {
    $global:ProxyListPath = Join-Path $global:AppRoot "proxies.txt"
    if (-not (Test-Path $global:ProxyListPath)) {
        New-Item -ItemType File -Path $global:ProxyListPath -Force | Out-Null
        # Write a placeholder format
        Add-Content -Path $global:ProxyListPath -Value "# Add proxies here (one per line) Format: http://user:pass@ip:port or http://ip:port"
    }
}

function Get-RandomProxy {
    if (Test-Path $global:ProxyListPath) {
        # FIX: The @(...) wrapper ensures it is treated as an array, preventing the .Count strict mode error on empty lists
        $proxies = @(Get-Content $global:ProxyListPath | Where-Object { $_ -notmatch "^#" -and -not [string]::IsNullOrWhiteSpace($_) })
        if ($proxies.Count -gt 0) {
            $selected = $proxies | Get-Random
            Write-Log "Injecting proxy for network evasion: $selected" "INFO"
            return $selected
        }
    }
    return $null
}