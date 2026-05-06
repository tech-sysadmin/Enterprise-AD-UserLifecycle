<#
.SYNOPSIS
Audits Active Directory accounts that have been inactive for a configurable number of days.
.DESCRIPTION
This script queries AD for user accounts with no logon activity older than the specified threshold,
writing a detailed report to the logs for review and remediation.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [int]$InactiveDays = 90
)

function Write-Log {
    param (
        [Parameter(Mandatory = $true)] [string]$Message,
        [ValidateSet('INFO','WARN','ERROR','DEBUG')] [string]$Level = 'INFO'
    )
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = "[$timestamp] [$Level] $Message"
    $logPath = Join-Path -Path (Split-Path -Parent $PSCommandPath) -ChildPath '..\logs\Audit-StaleAccounts.log'
    Add-Content -Path $logPath -Value $entry
    Write-Verbose $entry
}

function Ensure-ActiveDirectoryModule {
    try {
        if (-not (Get-Module -Name ActiveDirectory -ListAvailable)) {
            Write-Log -Message 'Active Directory PowerShell module is not installed or available.' -Level 'ERROR'
            throw 'ActiveDirectory module missing.'
        }

        Import-Module ActiveDirectory -ErrorAction Stop
        Write-Log -Message 'Imported Active Directory module successfully.'
    }
    catch {
        Write-Log -Message "Failed to import Active Directory module: $_" -Level 'ERROR'
        throw
    }
}

function Get-StaleAccounts {
    param (
        [Parameter(Mandatory = $true)] [int]$Days
    )

    $thresholdDate = (Get-Date).AddDays(-$Days)
    Write-Log -Message "Searching for accounts inactive since $thresholdDate." -Level 'INFO'

    try {
        $staleUsers = Get-ADUser -Filter {Enabled -eq $true} -Properties LastLogonDate, LastLogonTimestamp, whenCreated, DistinguishedName |
            Where-Object {
                $lastLogon = $_.LastLogonDate
                if (-not $lastLogon) {
                    return $true
                }
                return $lastLogon -lt $thresholdDate
            }

        return $staleUsers
    }
    catch {
        Write-Log -Message "Failed to query stale accounts: $_" -Level 'ERROR'
        throw
    }
}

function Write-StaleAccountsReport {
    param (
        [Parameter(Mandatory = $true)] [array]$Accounts,
        [Parameter(Mandatory = $true)] [int]$Days
    )

    if (-not $Accounts -or $Accounts.Count -eq 0) {
        Write-Log -Message "No stale accounts found for inactivity threshold of $Days days." -Level 'INFO'
        return
    }

    Write-Log -Message "Found $($Accounts.Count) stale account(s) inactive for $Days+ days:" -Level 'INFO'
    foreach ($account in $Accounts) {
        $lastLogon = if ($account.LastLogonDate) { $account.LastLogonDate } else { 'Never recorded' }
        Write-Log -Message "User: $($account.SamAccountName) | LastLogon: $lastLogon | DN: $($account.DistinguishedName)" -Level 'INFO'
    }
}

function Main {
    try {
        Ensure-ActiveDirectoryModule
        $staleAccounts = Get-StaleAccounts -Days $InactiveDays
        Write-StaleAccountsReport -Accounts $staleAccounts -Days $InactiveDays
        Write-Log -Message 'Stale account audit completed.' -Level 'INFO'
    }
    catch {
        Write-Log -Message "Unhandled exception in script: $_" -Level 'ERROR'
        throw
    }
}

Main
