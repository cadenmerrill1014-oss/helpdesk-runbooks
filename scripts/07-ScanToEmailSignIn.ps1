<#
.SYNOPSIS
    Runbook 07 - Copier keeps asking to sign in again for scan-to-email.

.DESCRIPTION
    Check the Microsoft 365 account a copier uses for scan-to-email and stop
    its password from expiring, so a password change does not sign the copier
    out.

    Dot-source this file, then call the functions:
        . .\07-ScanToEmailSignIn.ps1
        Connect-ScanAdmin
        Get-ScanAccount -User scanner@contoso.com
        Set-ScanPasswordNeverExpires -User scanner@contoso.com

.NOTES
    Requires the Microsoft Graph PowerShell module:
        Install-Module Microsoft.Graph -Scope CurrentUser

    To see why the copier was signed out, read the sign-in logs in the Entra
    admin center: Users > (the scan account) > Sign-in logs. Check the
    "User sign-ins (non-interactive)" tab too, because that is where expired
    or revoked sessions show up. Common error codes:
      70043  - A sign-in frequency rule forced a new sign-in
      50173  - The session was revoked (password change, MFA reset, or
               "sign out of all sessions")
      53003  - A Conditional Access policy blocked the sign-in
      700082 - The session expired because the copier went too long
               without sending
#>

function Connect-ScanAdmin {
    Connect-MgGraph -Scopes 'User.ReadWrite.All'
}

function Get-ScanAccount {
    <#
    .SYNOPSIS
        Show the basics for the scan account: enabled, licensed, and password settings.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$User
    )

    Get-MgUser -UserId $User -Property DisplayName, UserPrincipalName, AccountEnabled, PasswordPolicies, LastPasswordChangeDateTime, AssignedLicenses |
        Select-Object DisplayName, UserPrincipalName, AccountEnabled, PasswordPolicies, LastPasswordChangeDateTime,
            @{ n = 'LicenseCount'; e = { @($_.AssignedLicenses).Count } }
}

function Set-ScanPasswordNeverExpires {
    <#
    .SYNOPSIS
        Stop the scan account's password from expiring. A password change signs the copier out.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string]$User
    )

    if ($PSCmdlet.ShouldProcess($User, 'Set password to never expire')) {
        Update-MgUser -UserId $User -PasswordPolicies 'DisablePasswordExpiration'
        Write-Host "$User password set to never expire. Use a long random password and store it in your password manager." -ForegroundColor Green
    }
}
