# =============================================================================
# One-Click MySQL 8.0 Database Deployment / Sync Script (FirstTestDB)
# Default: executes database/00_latest_full_db.sql (exact latest schema,
#          ALL stored procedures, Bite branding, superadmin & sample data).
# Usage:
#   powershell -ExecutionPolicy Bypass -File "database\run_all_scripts.ps1"
# =============================================================================
param(
    [string]$Server = "localhost",
    [int]$Port = 3306,
    [string]$User = "root",
    [string]$MySqlExe = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe",
    [switch]$LegacyMigrations
)

if (-not (Test-Path $MySqlExe)) {
    throw "mysql.exe not found at '$MySqlExe'. Pass -MySqlExe with the correct path."
}

$securePwd = Read-Host -Prompt "Enter MySQL password for '$User'@'$Server'" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePwd)
try {
    $plainPwd = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    $tmpCnf = [IO.Path]::GetTempFileName()
    Set-Content -Path $tmpCnf -Value "[client]`nuser=$User`npassword=`"$($plainPwd.Replace('"','\"'))`"`nhost=$Server`nport=$Port`nssl-mode=REQUIRED`ndefault-character-set=utf8mb4" -Encoding Ascii

    $dbDir = Split-Path -Parent $MyInvocation.MyCommand.Path

    if ($LegacyMigrations) {
        $scripts = @(
            "01_create_database_and_tables.sql",
            "02_stored_procedures.sql",
            "03_seed_data.sql",
            "04_account_and_branding_migration.sql",
            "05_audit_logs_sp.sql",
            "06_enforce_soft_delete.sql",
            "07_dietary_mode_migration.sql",
            "08_direct_order_no_otp.sql",
            "09_show_prep_time_migration.sql",
            "10_fresh_start_bite.sql",
            "11_dummy_data_bite.sql"
        )
    }
    else {
        $scripts = @("00_latest_full_db.sql")
    }

    foreach ($script in $scripts) {
        $fullPath = Join-Path $dbDir $script
        Write-Host "Executing $script ..." -ForegroundColor Cyan
        $sqlPath = $fullPath.Replace('\', '/')
        & $MySqlExe "--defaults-extra-file=$tmpCnf" -e "SOURCE $sqlPath;"
        if ($LASTEXITCODE -ne 0) {
            throw "Failed executing $script (exit code $LASTEXITCODE)."
        }
    }

    Write-Host "SUCCESS: FirstTestDB is now 100% up to date!" -ForegroundColor Green
    Write-Host "Default login: superadmin / Admin@123" -ForegroundColor Yellow
}
finally {
    if ($tmpCnf -and (Test-Path $tmpCnf)) { Remove-Item $tmpCnf -Force -ErrorAction SilentlyContinue }
    if ($bstr -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}
