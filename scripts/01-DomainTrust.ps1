<#
.SYNOPSIS
    Runbook 01 - Domain trust relationship failed.

.DESCRIPTION
    Helpers for the "trust relationship between this workstation and the
    primary domain failed" sign-in error. Always test first; only repair,
    unjoin, or rejoin when the test says the secure channel is broken.

    Dot-source this file, then call the functions:
        . .\01-DomainTrust.ps1
        Test-DomainTrust -DomainName CONTOSO.LOCAL

.NOTES
    Run in an elevated PowerShell on the affected PC.
    Make sure a local admin account can sign in before unjoining.
#>

function Test-DomainTrust {
    <#
    .SYNOPSIS
        Step 1: Test the secure channel and show the current logon sessions.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$DomainName
    )

    Write-Host "`n== Test-ComputerSecureChannel ==" -ForegroundColor Cyan
    $healthy = Test-ComputerSecureChannel -Verbose

    Write-Host "`n== nltest /sc_verify:$DomainName ==" -ForegroundColor Cyan
    nltest /sc_verify:$DomainName

    Write-Host "`n== Last boot time ==" -ForegroundColor Cyan
    (Get-CimInstance Win32_OperatingSystem).LastBootUpTime

    Write-Host "`n== Logged-on users (query user) ==" -ForegroundColor Cyan
    query user

    if ($healthy) {
        Write-Host "`nSecure channel is HEALTHY. Treat the error as stale: reboot," -ForegroundColor Green
        Write-Host "then confirm LOGON TIME in 'query user' is later than the reboot." -ForegroundColor Green
    }
    else {
        Write-Host "`nSecure channel is BROKEN. Next: Repair-DomainTrust." -ForegroundColor Yellow
    }

    return $healthy
}

function Repair-DomainTrust {
    <#
    .SYNOPSIS
        Step 3: Try the built-in secure channel repair once.
        If it returns "Access is denied", use Invoke-LocalDomainUnjoin instead.
    #>
    $cred = Get-Credential -Message "Domain account allowed to reset computer accounts"
    try {
        Test-ComputerSecureChannel -Repair -Credential $cred -ErrorAction Stop
    }
    catch {
        Write-Warning $_.Exception.Message
        if ($_.Exception.Message -match 'denied') {
            Write-Warning "Repair was denied. Skip Remove-Computer (it fails the same way) and use Invoke-LocalDomainUnjoin."
        }
    }
}

function Invoke-LocalDomainUnjoin {
    <#
    .SYNOPSIS
        Step 4: Unjoin the PC locally through WMI when the repair is denied.
        The 0 flag leaves the computer account in Active Directory untouched.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param()

    if (-not $PSCmdlet.ShouldProcess($env:COMPUTERNAME, "Unjoin from the domain (local admin required to sign in afterward)")) {
        return
    }

    $cs = Get-WmiObject Win32_ComputerSystem
    $result = $cs.UnjoinDomainOrWorkgroup($null, $null, 0)
    Write-Host "ReturnValue : $($result.ReturnValue)"

    if ($result.ReturnValue -eq 0) {
        Write-Host "Unjoin succeeded. Restart, sign in as local admin, then run Join-DomainAgain." -ForegroundColor Green
    }
    else {
        Write-Warning "Unjoin did not return 0. Do not restart; investigate before continuing."
    }
}

function Join-DomainAgain {
    <#
    .SYNOPSIS
        Step 5: Rejoin the domain. First, in AD Users and Computers,
        right-click the computer object and choose Reset Account.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$DomainName
    )

    Add-Computer -DomainName $DomainName -Credential (Get-Credential -Message "Domain join account") -Restart
}
