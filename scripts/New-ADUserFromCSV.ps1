<#
.SYNOPSIS
Imports users from a CSV file and creates Active Directory accounts if they do not already exist.
.DESCRIPTION
This script reads a structured CSV containing user details, validates input, checks for preexisting accounts,
and creates new AD users with secure handling and logging of each operation.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $true)]
    [string]$CsvPath,

    [Parameter(Mandatory = $false)]
    [string]$DefaultOU = 'OU=Employees,DC=domain,DC=local'
)

function Get-LogFilePath {
    $scriptDir = Split-Path -Parent $PSCommandPath
    return Join-Path -Path $scriptDir -ChildPath '..\logs\New-ADUserFromCSV.log' | Resolve-Path -ErrorAction SilentlyContinue
}

function Write-Log {
    param (
        [Parameter(Mandatory = $true)] [string]$Message,
        [ValidateSet('INFO','WARN','ERROR','DEBUG')] [string]$Level = 'INFO'
    )
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $entry = "[$timestamp] [$Level] $Message"
    $logPath = Join-Path -Path (Split-Path -Parent $PSCommandPath) -ChildPath '..\logs\New-ADUserFromCSV.log'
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

function Validate-CsvFile {
    param (
        [Parameter(Mandatory = $true)] [string]$Path
    )
    if (-not (Test-Path -Path $Path)) {
        Write-Log -Message "CSV file not found: $Path" -Level 'ERROR'
        throw "CSV file not found: $Path"
    }

    try {
        $csvData = Import-Csv -Path $Path -ErrorAction Stop
        if ($csvData.Count -eq 0) {
            Write-Log -Message 'CSV file contains no user records.' -Level 'ERROR'
            throw 'CSV file contains no user records.'
        }
        return $csvData
    }
    catch {
        Write-Log -Message "Error reading CSV file: $_" -Level 'ERROR'
        throw
    }
}

function New-EnterpriseADUser {
    param (
        [Parameter(Mandatory = $true)] [psobject]$User,
        [Parameter(Mandatory = $true)] [string]$OU
    )

    $sam = $User.SamAccountName.Trim()
    $firstName = $User.FirstName.Trim()
    $lastName = $User.LastName.Trim()
    $password = $User.Password

    try {
        $existing = Get-ADUser -Filter "SamAccountName -eq '$sam'" -ErrorAction Stop
        if ($existing) {
            Write-Log -Message "Skipping creation; user already exists: $sam" -Level 'WARN'
            return
        }
    }
    catch [Microsoft.ActiveDirectory.Management.ADIdentityNotFoundException] {
        # Expected when the user does not exist
        Write-Log -Message "No existing user found for $sam; proceeding with creation." -Level 'INFO'
    }
    catch {
        Write-Log -Message "Error checking existing AD user for $sam: $_" -Level 'ERROR'
        throw
    }

    try {
        $securePassword = ConvertTo-SecureString -String $password -AsPlainText -Force
        $displayName = "$firstName $lastName"
        $userPrincipalName = "$sam@domain.local"

        New-ADUser -Name $displayName `
                   -GivenName $firstName `
                   -Surname $lastName `
                   -SamAccountName $sam `
                   -UserPrincipalName $userPrincipalName `
                   -Path $OU `
                   -AccountPassword $securePassword `
                   -Enabled $true `
                   -ChangePasswordAtLogon $true `
                   -Description 'Provisioned by Enterprise-AD-UserLifecycle script' `
                   -ErrorAction Stop

        Write-Log -Message "Created new AD user: $sam ($displayName) in OU $OU" -Level 'INFO'
    }
    catch {
        Write-Log -Message "Failed to create AD user $sam: $_" -Level 'ERROR'
    }
}

function Main {
    try {
        Ensure-ActiveDirectoryModule
        $users = Validate-CsvFile -Path $CsvPath

        foreach ($user in $users) {
            if (-not $user.SamAccountName -or -not $user.FirstName -or -not $user.LastName -or -not $user.Password) {
                Write-Log -Message "User record missing required fields: $($user | ConvertTo-Json -Compress)" -Level 'ERROR'
                continue
            }

            New-EnterpriseADUser -User $user -OU $DefaultOU
        }

        Write-Log -Message 'Completed processing all CSV users.' -Level 'INFO'
    }
    catch {
        Write-Log -Message "Unhandled exception in script: $_" -Level 'ERROR'
        throw
    }
}

Main
