<#
.SYNOPSIS
    Runbook 08 - Email shows in Sent Items but never arrives.

.DESCRIPTION
    Trace what happened to a user's outgoing mail, check whether Microsoft 365
    has restricted the account from sending, look for signs the mailbox was
    tampered with, and clear the restriction once the account is secured.

    Dot-source this file, then call the functions:
        . .\08-SentNotReceived.ps1
        Connect-ExchangeOnline
        Get-SendTrace -Sender jsmith@contoso.com
        Get-SendRestriction -Sender jsmith@contoso.com
        Get-MailboxTamperCheck -Mailbox jsmith@contoso.com
        Remove-SendRestriction -Sender jsmith@contoso.com

.NOTES
    Requires the Exchange Online module:
        Install-Module ExchangeOnlineManagement -Scope CurrentUser

    A restricted account usually means the account was compromised. Secure it
    first (new password, sign out everywhere, MFA, remove bad rules), then
    remove the restriction.
#>

function Get-SendTrace {
    <#
    .SYNOPSIS
        Show what happened to messages this person sent in the last few days.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Sender,

        [ValidateRange(1, 10)]
        [int]$Days = 2
    )

    Get-MessageTraceV2 -SenderAddress $Sender -StartDate (Get-Date).AddDays(-$Days) -EndDate (Get-Date) |
        Sort-Object Received -Descending |
        Select-Object Received, RecipientAddress, Subject, Status
}

function Get-SendRestriction {
    <#
    .SYNOPSIS
        Check whether Microsoft 365 has blocked this account from sending.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Sender
    )

    $block = Get-BlockedSenderAddress -SenderAddress $Sender -ErrorAction SilentlyContinue
    if ($block) {
        $block | Format-List
        Write-Host "$Sender is restricted from sending. Secure the account before you remove the restriction." -ForegroundColor Yellow
    }
    else {
        Write-Host "$Sender is not on the restricted list." -ForegroundColor Green
    }
}

function Get-MailboxTamperCheck {
    <#
    .SYNOPSIS
        Look for forwarding and inbox rules an attacker may have added.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Mailbox
    )

    Write-Host 'Mailbox forwarding:' -ForegroundColor Cyan
    Get-Mailbox -Identity $Mailbox |
        Format-List DisplayName, ForwardingAddress, ForwardingSmtpAddress, DeliverToMailboxAndForward

    Write-Host 'Inbox rules:' -ForegroundColor Cyan
    Get-InboxRule -Mailbox $Mailbox |
        Select-Object Name, Enabled, ForwardTo, ForwardAsAttachmentTo, RedirectTo, DeleteMessage, MoveToFolder |
        Format-List
}

function Remove-SendRestriction {
    <#
    .SYNOPSIS
        Remove the sending restriction. Only do this after the account is secured.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$Sender
    )

    if ($PSCmdlet.ShouldProcess($Sender, 'Remove sending restriction')) {
        Remove-BlockedSenderAddress -SenderAddress $Sender
        Write-Host 'Restriction removed. It can take up to an hour to clear, so wait before you test again.' -ForegroundColor Green
    }
}
