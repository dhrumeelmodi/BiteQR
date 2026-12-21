# =============================================================================
# One-Command MySQL 8.0 Database Exporter (Laptop <-> Office Sync)
# Exports live FirstTestDB (schema + ALL stored procedures + current data)
# to database/00_latest_full_db.sql with DEFINER clauses stripped so it runs
# cleanly on any machine and MySQL user.
# =============================================================================
param(
    [string]$Server = "localhost",
    [int]$Port = 3306,
    [string]$User = "root",
    [string]$Database = "FirstTestDB",
    [string]$MySqlDumpExe = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqldump.exe"
)

if (-not (Test-Path $MySqlDumpExe)) {
    throw "mysqldump.exe not found at '$MySqlDumpExe'. Pass -MySqlDumpExe with the correct path."
}

$securePwd = Read-Host -Prompt "Enter MySQL password for '$User'@'$Server'" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePwd)
try {
    $plainPwd = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    $tmpCnf = [IO.Path]::GetTempFileName()
    Set-Content -Path $tmpCnf -Value "[client]`nuser=$User`npassword=`"$($plainPwd.Replace('"','\"'))`"`nhost=$Server`nport=$Port`nssl-mode=REQUIRED`ndefault-character-set=utf8mb4" -Encoding Ascii

    $dbDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    $outFile = Join-Path $dbDir "00_latest_full_db.sql"

    Write-Host "Exporting $Database -> 00_latest_full_db.sql ..." -ForegroundColor Cyan
    & $MySqlDumpExe "--defaults-extra-file=$tmpCnf" --routines --triggers --events --single-transaction --add-drop-database --databases $Database --set-gtid-purged=OFF "--result-file=$outFile"
    if ($LASTEXITCODE -ne 0) {
        throw "mysqldump failed (exit code $LASTEXITCODE)."
    }

    $sql = [System.IO.File]::ReadAllText($outFile)
    $sql = [regex]::Replace($sql, 'DEFINER=`[^`]+`@`[^`]+`\s*', '')
    $sql = [regex]::Replace($sql, '/\*!50013 DEFINER=[^*]+\*/\s*', '')
    [System.IO.File]::WriteAllText($outFile, $sql, [System.Text.UTF8Encoding]::new($false))

    $spCount = ([regex]::Matches($sql, 'CREATE PROCEDURE ')).Count
    $tblCount = ([regex]::Matches($sql, 'CREATE TABLE ')).Count
    Write-Host "SUCCESS: Exported $tblCount tables & $spCount stored procedures to $outFile" -ForegroundColor Green
    Write-Host "Next: git add database/00_latest_full_db.sql && git commit -m 'Update DB snapshot' && git push" -ForegroundColor Yellow
}
finally {
    if ($tmpCnf -and (Test-Path $tmpCnf)) { Remove-Item $tmpCnf -Force -ErrorAction SilentlyContinue }
    if ($bstr -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}
