<#
.SYNOPSIS
    Runbook 09 - Phishing email response.

.DESCRIPTION
    Find everyone who received a phishing email, block the sender for the whole
    organization, and check that your own domain is protected against spoofing.

    Dot-source this file, then call the functions:
        . .\09-PhishingResponse.ps1
        Connect-ExchangeOnline
        Find-PhishRecipients -Sender bad.actor@example.net
        Block-PhishSender -Entry example.net -Notes 'Invoice phish, ticket 1234'
        Get-DomainMailAuth -Domain contoso.com

.NOTES
    Requires the Exchange Online module:
        Install-Module ExchangeOnlineManagement -Scope CurrentUser

    Never click links or open attachments in the message you are investigating.
#>

function Find-PhishRecipients {
    <#
    .SYNOPSIS
        List who received mail from a sender, and whether it was delivered or stopped.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Sender,

        [ValidateRange(1, 10)]
        [int]$Days = 7
    )

    Get-MessageTraceV2 -SenderAddress $Sender -StartDate (Get-Date).AddDays(-$Days) -EndDate (Get-Date) |
        Sort-Object Received -Descending |
        Select-Object Received, RecipientAddress, Subject, Status
}

function Block-PhishSender {
    <#
    .SYNOPSIS
        Block a sender address or a whole domain for everyone in the organization.

    .PARAMETER Entry
        An email address (bad.actor@example.net) or a domain (example.net).
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)]
        [string]$Entry,

        [string]$Notes = 'Blocked after phishing report'
    )

    if ($PSCmdlet.ShouldProcess($Entry, 'Add to the tenant block list')) {
        New-TenantAllowBlockListItems -ListType Sender -Block -Entries $Entry -NoExpiration -Notes $Notes
    }
}

function Get-DomainMailAuth {
    <#
    .SYNOPSIS
        Show the SPF and DMARC records for a domain. These tell other mail systems
        how to treat messages that pretend to come from you.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Domain
    )

    $spf = Resolve-DnsName -Name $Domain -Type TXT -ErrorAction SilentlyContinue |
        Where-Object { $_.Strings -match '^v=spf1' } |
        ForEach-Object { $_.Strings -join '' }

    $dmarc = Resolve-DnsName -Name "_dmarc.$Domain" -Type TXT -ErrorAction SilentlyContinue |
        Where-Object { $_.Strings -match '^v=DMARC1' } |
        ForEach-Object { $_.Strings -join '' }

    [pscustomobject]@{
        Domain = $Domain
        SPF    = if ($spf)   { $spf }   else { 'None found' }
        DMARC  = if ($dmarc) { $dmarc } else { 'None found' }
    }

    if (-not $dmarc) {
        Write-Host 'No DMARC record. Other mail systems have no instruction to reject mail that fakes this domain.' -ForegroundColor Yellow
    }
    elseif ($dmarc -match 'p=none') {
        Write-Host 'DMARC is monitor-only (p=none). Plan the move to quarantine, then reject.' -ForegroundColor Yellow
    }
}
