# Help Desk Runbooks

PowerShell helpers for the five help desk tickets I see most. Each script goes with a step-by-step runbook on my site: **[Help Desk Runbooks](https://www.perplexity.ai/computer/a/caden-merrill-portfolio-48eMIG8lTeWjfzQWzKO7tw)**.

| # | Runbook | Script | Runs on |
|---|---------|--------|---------|
| 01 | Domain trust relationship failed | [`01-DomainTrust.ps1`](scripts/01-DomainTrust.ps1) | Affected PC, elevated |
| 02 | Account keeps locking out | [`02-AccountLockout.ps1`](scripts/02-AccountLockout.ps1) | Admin PC with RSAT |
| 03 | MFA reset for a new or lost phone | [`03-MfaReset.ps1`](scripts/03-MfaReset.ps1) | Admin PC with Microsoft Graph |
| 04 | Printer missing or not printing | [`04-PrinterFix.ps1`](scripts/04-PrinterFix.ps1) | Affected PC |
| 05 | Outlook profile rebuild | [`05-OutlookProfile.ps1`](scripts/05-OutlookProfile.ps1) | Affected PC, as the user |

## How to use

Each script is a set of functions. Dot-source it, then call the step you need:

```powershell
. .\scripts\01-DomainTrust.ps1
Test-DomainTrust -DomainName CONTOSO.LOCAL
```

Actions that change something (unjoin, unlock, revoke sessions, clear queues) support `-WhatIf` and ask for confirmation.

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

## Notes

- Names like `CONTOSO.LOCAL`, `\\PRINTSERVER\Front-Office`, and `jsmith` are examples. Swap in your own.
- Test first, then fix. Always verify a user's identity before unlocking accounts or resetting MFA.
- Provided as-is under the [MIT License](LICENSE). Test in your own environment before using it in production.

---

Caden Merrill · IT Director and Tier 1–3 support · Lakeland, Florida
