<#
.SYNOPSIS
    Runbook 06 - Windows Update stuck on "Pending download".

.DESCRIPTION
    Check where the PC gets its updates, reset the update services and cache,
    start a new scan, and install pending updates with the built-in update
    engine (no extra module needed).

    Dot-source this file, then call the functions:
        . .\06-WindowsUpdateReset.ps1
        Get-UpdateSource
        Reset-UpdateCache
        Start-UpdateScan
        Install-PendingUpdates
        Repair-WindowsFiles

.NOTES
    Run in an elevated PowerShell on the affected PC.
    Check Get-UpdateSource first. If the PC is pointed at an update server
    (WSUS or a management tool), the fix is usually on that server, and
    resetting the PC will not help.
#>

function Get-UpdateSource {
    <#
    .SYNOPSIS
        Show whether a policy sends this PC to an internal update server.
    #>
    $wu = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -ErrorAction SilentlyContinue
    $au = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -ErrorAction SilentlyContinue

    $result = [pscustomobject]@{
        WUServer                   = $wu.WUServer
        WUStatusServer             = $wu.WUStatusServer
        UseWUServer                = $au.UseWUServer
        NoAutoUpdate               = $au.NoAutoUpdate
        DisableWindowsUpdateAccess = $wu.DisableWindowsUpdateAccess
    }
    $result

    if ($wu.WUServer -and $au.UseWUServer -eq 1) {
        Write-Host "This PC gets updates from $($wu.WUServer). Check that server before resetting anything here." -ForegroundColor Yellow
    }
    else {
        Write-Host "No update server policy found. This PC talks to Microsoft Update directly." -ForegroundColor Green
    }
}

function Reset-UpdateCache {
    <#
    .SYNOPSIS
        Stop the update services, set the cache folders aside, and start the services again.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param()

    $services = 'wuauserv', 'bits', 'cryptsvc', 'msiserver'
    $stamp    = Get-Date -Format 'yyyyMMdd-HHmmss'
    $folders  = "$env:windir\SoftwareDistribution", "$env:windir\System32\catroot2"

    if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, 'Reset Windows Update services and cache')) { return }

    Stop-Service -Name $services -Force -ErrorAction SilentlyContinue

    foreach ($folder in $folders) {
        if (-not (Test-Path $folder)) { continue }
        try {
            Rename-Item -Path $folder -NewName ("{0}.{1}.old" -f (Split-Path $folder -Leaf), $stamp) -ErrorAction Stop
            Write-Host "Set aside $folder" -ForegroundColor Green
        }
        catch {
            # A service often restarts by itself. Stop it again and retry once.
            Stop-Service -Name $services -Force -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 3
            try {
                Rename-Item -Path $folder -NewName ("{0}.{1}.old" -f (Split-Path $folder -Leaf), $stamp) -ErrorAction Stop
                Write-Host "Set aside $folder (second try)" -ForegroundColor Green
            }
            catch {
                Write-Warning "Could not rename $folder. $($_.Exception.Message)"
            }
        }
    }

    Start-Service -Name $services -ErrorAction SilentlyContinue
    Get-Service -Name $services | Select-Object Name, Status
}

function Start-UpdateScan {
    <#
    .SYNOPSIS
        Ask Windows to check for updates now.
    #>
    Start-Process -FilePath "$env:windir\System32\UsoClient.exe" -ArgumentList 'StartScan' -Wait
    Write-Host 'Scan requested. Open Settings > Windows Update. "Last checked" should show today.' -ForegroundColor Cyan
}

function Install-PendingUpdates {
    <#
    .SYNOPSIS
        Search, download, and install pending updates with the built-in update engine.
        Prints the result codes so you have a real error to look up if it fails.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param()

    $session  = New-Object -ComObject Microsoft.Update.Session
    $searcher = $session.CreateUpdateSearcher()

    Write-Host 'Searching...' -ForegroundColor Cyan
    $found = $searcher.Search('IsInstalled=0 and IsHidden=0')
    $found.Updates | ForEach-Object { Write-Host " - $($_.Title)" }

    if ($found.Updates.Count -eq 0) {
        Write-Host 'Nothing pending.' -ForegroundColor Green
        return
    }

    if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, "Download and install $($found.Updates.Count) update(s)")) { return }

    Write-Host 'Downloading...' -ForegroundColor Cyan
    $downloader = $session.CreateUpdateDownloader()
    $downloader.Updates = $found.Updates
    $dl = $downloader.Download()
    Write-Host ("Download result: {0}  HResult: {1:X}" -f $dl.ResultCode, $dl.HResult)

    Write-Host 'Installing...' -ForegroundColor Cyan
    $installer = $session.CreateUpdateInstaller()
    $installer.Updates = $found.Updates
    $in = $installer.Install()
    Write-Host ("Install result: {0}  HResult: {1:X}  Reboot needed: {2}" -f $in.ResultCode, $in.HResult, $in.RebootRequired)

    Write-Host 'Result codes: 2 = succeeded, 3 = succeeded with errors, 4 = failed.'
}

function Repair-WindowsFiles {
    <#
    .SYNOPSIS
        Repair the Windows component store and system files. Restart afterward.
    #>
    DISM /Online /Cleanup-Image /RestoreHealth
    sfc /scannow
    Write-Host 'Restart the PC, then run Start-UpdateScan again.' -ForegroundColor Cyan
}
