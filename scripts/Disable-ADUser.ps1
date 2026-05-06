<#
.SYNOPSIS
Disables an Active Directory user account and updates the account description with a disable timestamp.
.DESCRIPTION
This script finds the specified AD account, disables it, and appends audit metadata to the description field.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [string]$SamAccountName
)

function Write-Log {
    param (
        [Parameter(Mandatory = $true)] [string]$Message,
        [ValidateSet('INFO','WARN','ERROR','DEBUG')] [string]$Level = 'INFO'
    )
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = "[$timestamp] [$Level] $Message"
    $logPath = Join-Path -Path (Split-Path -Parent $PSCommandPath) -ChildPath '..\logs\Disable-ADUser.log'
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

function Disable-UserAccount {
    param (
        [Parameter(Mandatory = $true)] [string]$SamAccountName
    )

    try {
        $user = Get-ADUser -Identity $SamAccountName -Properties Description, Enabled -ErrorAction Stop
        if ($user.Enabled -eq $false) {
            Write-Log -Message "Account already disabled: $SamAccountName" -Level 'WARN'
            return
        }

        $disableTime = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
        $newDescription = if ($user.Description) {
            "$($user.Description.Trim()); Disabled on $disableTime by Enterprise-AD-UserLifecycle"
        } else {
            "Disabled on $disableTime by Enterprise-AD-UserLifecycle"
        }

        Disable-ADAccount -Identity $user -ErrorAction Stop
        Set-ADUser -Identity $user -Description $newDescription -ErrorAction Stop

        Write-Log -Message "Disabled AD account: $SamAccountName; updated description." -Level 'INFO'
    }
    catch {
        Write-Log -Message "Failed to disable AD user $SamAccountName: $_" -Level 'ERROR'
        throw
    }
}

function Main {
    try {
        Ensure-ActiveDirectoryModule
        Disable-UserAccount -SamAccountName $SamAccountName
        Write-Log -Message 'Disable user operation completed.' -Level 'INFO'
    }
    catch {
        Write-Log -Message "Unhandled exception in script: $_" -Level 'ERROR'
        throw
    }
}

Main
