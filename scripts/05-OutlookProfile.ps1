<#
.SYNOPSIS
    Runbook 05 - Outlook profile rebuild (classic Outlook).

.DESCRIPTION
    Start Outlook in safe mode, list existing mail profiles, and open the Mail
    control panel so you can create a new profile.

    Dot-source this file, then call the functions:
        . .\05-OutlookProfile.ps1
        Start-OutlookSafeMode
        Get-OutlookProfiles
        Open-MailProfiles

.NOTES
    Run as the user (profiles are per user). Confirm Outlook on the web works
    first; if it doesn't, it's an account or license problem, not a profile problem.
    Ask about PST files and shared mailboxes so you can add them back afterward.
#>

function Start-OutlookSafeMode {
    <#
    .SYNOPSIS
        Close Outlook and reopen it in safe mode to rule out a bad add-in.
    #>
    Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2
    Start-Process outlook.exe -ArgumentList '/safe'
}

function Get-OutlookProfiles {
    <#
    .SYNOPSIS
        List mail profiles for the current user (Office 2016 and later).
    #>
    $key = 'HKCU:\Software\Microsoft\Office\16.0\Outlook\Profiles'
    if (Test-Path $key) {
        Get-ChildItem $key | Select-Object @{ n = 'Profile'; e = { $_.PSChildName } }
    }
    else {
        Write-Warning "No Outlook profiles found under $key"
    }
}

function Open-MailProfiles {
    <#
    .SYNOPSIS
        Close Outlook and open the Mail control panel (Show Profiles).
        Add a new profile, choose "Always use this profile", and select it.
    #>
    Get-Process outlook -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Process control.exe -ArgumentList 'mlcfg32.cpl'
}

<#
After the new profile works:
  - Send a test email both ways and check the calendar.
  - Add back shared mailboxes and PST files; confirm the signature.
  - Keep the old profile for a day or two, then delete it from the Mail window.
Escalate if a new profile has the same problem or Outlook on the web also fails
(check licensing, mailbox health, and Microsoft 365 service health).
#>
