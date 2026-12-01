<#
.SYNOPSIS
    Runbook 04 - Printer missing or not printing.

.DESCRIPTION
    List installed printers, add or re-add a shared printer, and clear a stuck
    print queue.

    Dot-source this file, then call the functions:
        . .\04-PrinterFix.ps1
        Get-PrinterSummary
        Add-SharedPrinter -Path "\\PRINTSERVER\Front-Office"    # run as the user
        Clear-PrintQueue                                         # run elevated
        Reset-SharedPrinter -Path "\\PRINTSERVER\Front-Office"

.NOTES
    Check the printer itself (power, paper, error lights, network) and whether
    other users can print before changing anything on the PC.
#>

function Get-PrinterSummary {
    Get-Printer | Select-Object Name, PrinterStatus, PortName, DriverName
}

function Add-SharedPrinter {
    <#
    .SYNOPSIS
        Add a shared printer connection. Run as the user, not as an admin,
        because printer connections are per user.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    Add-Printer -ConnectionName $Path
    Write-Host "Added $Path. Print a test page to confirm." -ForegroundColor Green
}

function Clear-PrintQueue {
    <#
    .SYNOPSIS
        Stop the spooler, delete stuck jobs, and start it again. Requires admin.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param()

    if ($PSCmdlet.ShouldProcess($env:COMPUTERNAME, "Clear all print jobs and restart the spooler")) {
        Stop-Service Spooler -Force
        Remove-Item "$env:SystemRoot\System32\spool\PRINTERS\*" -Force -ErrorAction SilentlyContinue
        Start-Service Spooler
        Write-Host "Print queue cleared and spooler restarted." -ForegroundColor Green
    }
}

function Reset-SharedPrinter {
    <#
    .SYNOPSIS
        Remove and re-add a shared printer connection.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    Remove-Printer -Name $Path -ErrorAction SilentlyContinue
    Add-Printer -ConnectionName $Path
    Write-Host "Re-added $Path." -ForegroundColor Green
}

<#
If printers are deployed by Group Policy, run:  gpupdate /force
then have the user sign out and back in.
Escalate if several users are affected, the print server's spooler keeps
crashing, or the printer shows a hardware error.
#>
