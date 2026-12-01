<#
.SYNOPSIS
    Runbook 03 - MFA reset for a new or lost phone.

.DESCRIPTION
    List a user's registered authentication methods and sign them out of all
    sessions using Microsoft Graph PowerShell. Removing old methods,
    requiring re-registration, and issuing a Temporary Access Pass are done in
    the Microsoft Entra admin center (Users > user > Authentication methods).

    Dot-source this file, then call the functions:
        . .\03-MfaReset.ps1
        Connect-MfaAdmin
        Get-UserAuthMethods -UserId jsmith@contoso.com
        Revoke-UserSessions -UserId jsmith@contoso.com

.NOTES
    ALWAYS verify identity out-of-band first: call the user back at a number
    on file or confirm with their manager. Never reset MFA based only on an
    email or a call you didn't place.

    Requires the Microsoft.Graph module:
        Install-Module Microsoft.Graph -Scope CurrentUser
#>

function Connect-MfaAdmin {
    Connect-MgGraph -Scopes "User.ReadWrite.All", "UserAuthenticationMethod.ReadWrite.All"
}

function Get-UserAuthMethods {
    param(
        [Parameter(Mandatory)]
        [string]$UserId
    )

    Get-MgUserAuthenticationMethod -UserId $UserId |
        Select-Object Id, @{ n = 'Type'; e = { $_.AdditionalProperties['@odata.type'] -replace '#microsoft.graph.', '' } }
}

function Revoke-UserSessions {
    <#
    .SYNOPSIS
        Sign the user out everywhere. Use when a phone is lost or stolen.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)]
        [string]$UserId
    )

    if ($PSCmdlet.ShouldProcess($UserId, "Revoke all sign-in sessions")) {
        Revoke-MgUserSignInSession -UserId $UserId
        Write-Host "Sessions revoked for $UserId." -ForegroundColor Green
    }
}

<#
Next steps in the Entra admin center:
  1. Users > user > Authentication methods: delete the old phone/Authenticator entry.
  2. Choose "Require re-register multifactor authentication".
  3. If the user has no other way in, issue a Temporary Access Pass and give it
     to them over the phone.
  4. Have the user sign in and set up Authenticator on the new phone.
Escalate if you can't verify identity or sign-in logs show unfamiliar locations.
#>
