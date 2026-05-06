# Enterprise AD User Lifecycle Architecture

## System Overview
Enterprise-AD-UserLifecycle is a PowerShell automation framework designed to support Active Directory user lifecycle operations in a realistic enterprise environment. It covers user provisioning, account disablement, and stale account auditing while keeping operations modular and traceable through file-based logging.

## How the System Works
1. HR exports a user import spreadsheet to a CSV file.
2. The `New-ADUserFromCSV.ps1` script imports the CSV, validates required fields, and checks for existing AD users.
3. If the account does not already exist, the script creates a new user in the specified OU and writes results to a log.
4. The `Disable-ADUser.ps1` script disables a targeted account and updates the AD description with a disable timestamp.
5. The `Audit-StaleAccounts.ps1` script audits active accounts that have not logged on for a configurable number of days.

## Data Flow
- HR → CSV → script → Active Directory
- Master input is the CSV file located in `config/users.csv`.
- Each script writes operational output to a dedicated log file in `logs/`.
- The `scripts/` folder contains the PowerShell functions and orchestration logic.

## Security Considerations
- No credentials are stored in the repository.
- Scripts depend on delegated AD permissions and require the executing account to have appropriate rights.
- Passwords are handled only in-memory and converted to `SecureString` as part of the account creation process.
- Log files are excluded from source control to avoid sensitive data leakage.
- `ChangePasswordAtLogon` is enforced for new users to ensure password rotation.

## Assumptions
- The environment includes Active Directory and the `ActiveDirectory` PowerShell module.
- The operator runs the scripts from an account with sufficient permissions to create, disable, and query AD users.
- Input CSV data is sourced from an HR system or onboarding workflow.
- The domain is `domain.local` for example and can be updated in the scripts as needed.
- The target OU for provisioning is `OU=Employees,DC=domain,DC=local` unless overridden.

## Best Practices
- Validate input data before importing to prevent account duplication.
- Run auditing regularly and review stale account logs for cleanup opportunities.
- Maintain a separate secure vault for any credentials used outside these scripts.
- Use role-based access to minimize exposure for account provisioning and disablement operations.
