# Help Desk Runbooks

PowerShell helpers for ten help desk and admin fixes. Each script goes with a step-by-step runbook on my site: **[Help Desk Runbooks](https://www.perplexity.ai/computer/a/caden-merrill-portfolio-48eMIG8lTeWjfzQWzKO7tw)**.

| # | Runbook | Script | Runs on |
|---|---------|--------|---------|
| 01 | Domain trust relationship failed | [`01-DomainTrust.ps1`](scripts/01-DomainTrust.ps1) | Affected PC, elevated |
| 02 | Account keeps locking out | [`02-AccountLockout.ps1`](scripts/02-AccountLockout.ps1) | Admin PC with RSAT |
| 03 | MFA reset for a new or lost phone | [`03-MfaReset.ps1`](scripts/03-MfaReset.ps1) | Admin PC with Microsoft Graph |
| 04 | Printer missing or not printing | [`04-PrinterFix.ps1`](scripts/04-PrinterFix.ps1) | Affected PC |
| 05 | Outlook profile rebuild | [`05-OutlookProfile.ps1`](scripts/05-OutlookProfile.ps1) | Affected PC, as the user |
| 06 | Windows Update stuck on "Pending download" | [`06-WindowsUpdateReset.ps1`](scripts/06-WindowsUpdateReset.ps1) | Affected PC, elevated |
| 07 | Copier keeps asking to sign in for scan-to-email | [`07-ScanToEmailSignIn.ps1`](scripts/07-ScanToEmailSignIn.ps1) | Admin PC with Microsoft Graph |
| 08 | Email shows as sent but never arrives | [`08-SentNotReceived.ps1`](scripts/08-SentNotReceived.ps1) | Admin PC with Exchange Online |
| 09 | Phishing email response | [`09-PhishingResponse.ps1`](scripts/09-PhishingResponse.ps1) | Admin PC with Exchange Online |
| 10 | Accounting screen says an update program is running | [`10-AppLockReset.cl`](scripts/10-AppLockReset.cl) | IBM i command line |

## How to use

Each script is a set of functions. Dot-source it, then call the step you need:

```powershell
. .\scripts\01-DomainTrust.ps1
Test-DomainTrust -DomainName CONTOSO.LOCAL
```

Actions that change something (unjoin, unlock, revoke sessions, clear queues, reset the update cache, block a sender, remove a sending restriction) support `-WhatIf` and ask for confirmation.

If scripts are blocked, allow them for the current session only:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

## Functions

**01 - Domain trust:** `Test-DomainTrust`, `Repair-DomainTrust`, `Invoke-LocalDomainUnjoin`, `Join-DomainAgain`

**02 - Account lockout:** `Get-LockoutStatus`, `Unlock-User`, `Find-LockoutSource`

**03 - MFA reset:** `Connect-MfaAdmin`, `Get-UserAuthMethods`, `Revoke-UserSessions`

**04 - Printer:** `Get-PrinterSummary`, `Add-SharedPrinter`, `Clear-PrintQueue`, `Reset-SharedPrinter`

**05 - Outlook profile:** `Start-OutlookSafeMode`, `Get-OutlookProfiles`, `Open-MailProfiles`

**06 - Windows Update:** `Get-UpdateSource`, `Reset-UpdateCache`, `Start-UpdateScan`, `Install-PendingUpdates`, `Repair-WindowsFiles`

**07 - Scan-to-email sign-in:** `Connect-ScanAdmin`, `Get-ScanAccount`, `Set-ScanPasswordNeverExpires`

**08 - Sent mail not arriving:** `Get-SendTrace`, `Get-SendRestriction`, `Get-MailboxTamperCheck`, `Remove-SendRestriction`

**09 - Phishing response:** `Find-PhishRecipients`, `Block-PhishSender`, `Get-DomainMailAuth`

**10 - IBM i update lock:** a command reference, not a PowerShell script. Type the commands one at a time on an IBM i command line.

## Notes

- Names like `CONTOSO.LOCAL`, `\\PRINTSERVER\Front-Office`, `jsmith`, `scanner@contoso.com`, and `ACCTLIB/APLOCK` are examples. Swap in your own.
- Test first, then fix. Always verify a user's identity before unlocking accounts or resetting MFA.
- Scripts 07 to 09 need the Microsoft Graph or Exchange Online PowerShell modules and an admin sign-in.
- Provided as-is under the [MIT License](LICENSE). Test in your own environment before using it in production.

---

Caden Merrill · IT Director and Tier 1–3 support · Lakeland, Florida
