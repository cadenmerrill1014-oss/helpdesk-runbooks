<#
.SYNOPSIS
    Runbook 02 - Account keeps locking out.

.DESCRIPTION
    Check a user's lockout status, unlock the account, and find the computer
    the bad password attempts are coming from (event ID 4740 on the PDC emulator).

    Dot-source this file, then call the functions:
        . .\02-AccountLockout.ps1
        Get-LockoutStatus -User jsmith
        Unlock-User -User jsmith
        Find-LockoutSource -User jsmith

.NOTES
    Requires the ActiveDirectory module (RSAT) and rights to read the
    Security log on the PDC emulator. Verify the user's identity first.
#>

Import-Module ActiveDirectory -ErrorAction Stop

function Get-LockoutStatus {
    param(
        [Parameter(Mandatory)]
        [string]$User
    )

    Get-ADUser $User -Properties LockedOut, BadLogonCount, LastBadPasswordAttempt, PasswordLastSet, lockoutTime |
        Select-Object Name, SamAccountName, LockedOut, BadLogonCount, LastBadPasswordAttempt, PasswordLastSet,
            @{ n = 'LockoutTime'; e = { if ($_.lockoutTime) { [DateTime]::FromFileTime($_.lockoutTime) } } }
}

function Unlock-User {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string]$User
    )

    if ($PSCmdlet.ShouldProcess($User, "Unlock AD account")) {
        Unlock-ADAccount -Identity $User
        Write-Host "$User unlocked. Watch for repeat lockouts over the next 15-30 minutes." -ForegroundColor Green
    }
}

function Find-LockoutSource {
    <#
    .SYNOPSIS
        Show recent lockout events for a user and the computer each came from.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$User,

        [int]$MaxEvents = 200
    )

    $pdc = (Get-ADDomain).PDCEmulator
    Write-Host "Searching Security log on $pdc for event 4740..." -ForegroundColor Cyan

    Get-WinEvent -ComputerName $pdc -FilterHashtable @{ LogName = 'Security'; Id = 4740 } -MaxEvents $MaxEvents -ErrorAction SilentlyContinue |
        Where-Object { $_.Properties[0].Value -eq $User } |
        Select-Object TimeCreated,
            @{ n = 'User';   e = { $_.Properties[0].Value } },
            @{ n = 'Source'; e = { $_.Properties[1].Value } }
}

<#
Common sources of repeat lockouts once you know the computer:
  - Phone or tablet with company email still using the old password
  - Saved passwords in Windows Credential Manager (control keymgr.dll)
  - Mapped drives or a disconnected remote session on another PC
  - A scheduled task or service running as the user
If many accounts lock out at once, or the source is unknown, treat it as a
possible password-spraying attack and escalate as a security incident.
#>
