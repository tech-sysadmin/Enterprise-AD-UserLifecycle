# Enterprise-AD-UserLifecycle

## Project Overview
Enterprise-AD-UserLifecycle is a production-style PowerShell automation toolkit for Active Directory user lifecycle management. It simulates a realistic enterprise workflow that includes onboarding from CSV, account disablement, and stale account auditing while maintaining clean logging and modular script design.

## Features
- Provision AD users from a structured CSV file
- Safely check for existing accounts before creation
- Disable user accounts with a timestamped description update
- Audit inactive accounts based on configurable inactivity age
- Write detailed logs for auditing and troubleshooting
- Designed for enterprise-level AD automation workloads

## Technologies Used
- PowerShell 5.1 / PowerShell 7+
- Active Directory PowerShell module
- CSV import and object-based automation
- File-based logging with timestamped entries

## Requirements
- Active Directory domain environment
- Windows PowerShell with the `ActiveDirectory` module installed
- Execution policy configured to allow script execution
- Administrative or delegated permissions to create/disable/query user accounts in AD

## Repository Structure
Enterprise-AD-UserLifecycle/
├── scripts/
│   ├── New-ADUserFromCSV.ps1
│   ├── Disable-ADUser.ps1
│   ├── Audit-StaleAccounts.ps1
├── config/
│   └── users.csv
├── logs/
│   └── sample-output.txt
├── docs/
│   └── architecture.md
├── .gitignore
└── README.md

## Usage Instructions

### 1. Provision new users from CSV
Prepare `config/users.csv` with the required fields:
- `FirstName`
- `LastName`
- `SamAccountName`
- `Password`

Example command:
```powershell
cd 'Enterprise-AD-UserLifecycle/scripts'
.\\New-ADUserFromCSV.ps1 -CsvPath '..\\config\\users.csv' -DefaultOU 'OU=Employees,DC=domain,DC=local'
```

### 2. Disable an existing AD user
Use the SamAccountName to disable an account and update its AD description:
```powershell
cd 'Enterprise-AD-UserLifecycle/scripts'
.\\Disable-ADUser.ps1 -SamAccountName ajohnson
```

### 3. Audit stale accounts
Run a stale account audit for accounts inactive for a configurable number of days:
```powershell
cd 'Enterprise-AD-UserLifecycle/scripts'
.\\Audit-StaleAccounts.ps1 -InactiveDays 90
```

## Example Output
Logs are generated in the `logs/` directory, with example entries such as:
- `Created new AD user: ajohnson (Alice Johnson)`
- `Disabled AD account: ajohnson; updated description.`
- `Found 3 stale account(s) inactive for 90+ days:`

Example `logs/sample-output.txt` demonstrates a typical run from provisioning to audit.

## Security Considerations
- No credentials are hardcoded in the repository.
- Logging is separated from source control via `.gitignore`.
- Scripts use `ConvertTo-SecureString` for password handling when provisioning accounts.
- Operators should run the scripts with privilege separation and approve access only for the necessary AD scopes.

## Future Improvements
- Add secure integration with a secrets vault for password and service credentials
- Extend the onboarding workflow to support bulk attribute mapping and group membership
- Introduce a review step with CSV validation and approval before provisioning
- Add scheduled execution for stale account audits and report delivery
- Implement role-based RBAC automation using service accounts and audit trails

## Why This Project Matters
This repository demonstrates practical sysadmin expertise in automation, identity lifecycle management, and enterprise-grade scripting. It is resume-quality because it reflects real-world AD operational workflows, secure handling of provisioning tasks, and maintainable PowerShell design.
