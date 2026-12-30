<#
Copy-PartsFromOldVersion.ps1 - one-time copy for the switch from the old Battery Cable EOL (T01) to V2.0.

Copies into a CLEAN V2.0 database:
  1. PART_DETAILS             active parts only (label file left blank, to be selected in SETTINGS)
  2. DIGITAL_IO_LINE_DETAILS  the lines of those parts
  3. EMPLOYEE_INFO            all logins, except employee numbers V2.0 already has (iracrat)
Then makes NO_BARCODE_PRINT_FILE the first name in BarcodePrintFileNames.txt (the label file list in SETTINGS) and
keeps the names already in it.
Test data is not copied. The old database is never opened, only a temporary copy of it is read.

Close both applications first, then:
  Show what would be copied:  powershell -ExecutionPolicy Bypass -File Copy-PartsFromOldVersion.ps1 -OldDb "<old folder>\CLT.accdb"
  Copy:                       the same command with -Copy at the end
#>
param(
    [Parameter(Mandatory = $true)][string]$OldDb,
    [string]$NewDb = "${env:ProgramFiles(x86)}\Iracrat Technologies\Battery Cable EOL Tester V2.0\CLT.accdb",
    [switch]$Copy
)
$ErrorActionPreference = 'Stop'

function Stop-Script([string]$Message) { throw "STOPPED: $Message" }

# The connection string (with the database password) is in the exe.config next to each database
function Get-ConnectionString([string]$DbFile, [string]$DataSource) {
    foreach ($config in Get-ChildItem -LiteralPath (Split-Path $DbFile) -File | Where-Object { $_.Name -like '*.exe.config' -or $_.Name -eq 'App.config' }) {
        [xml]$xml = Get-Content -LiteralPath $config.FullName
        foreach ($entry in @($xml.configuration.connectionStrings.add)) {
            if ($entry.connectionString -like '*|DataDirectory|\CLT.accdb*') {
                # OLE DB Services=-4 switches off connection pooling, so the files are released when the connection closes
                return ($entry.connectionString.Replace('|DataDirectory|\CLT.accdb', $DataSource) -replace ';\s*OLE DB Services=[^;]*', '') + ';OLE DB Services=-4'
            }
        }
    }
    Stop-Script "No .exe.config with the database settings found next to $DbFile"
}

# The app splits this file at the commas and uses the names exactly as written, so there are no spaces around them
function Get-LabelFileList([string]$File) {
    $names = @()
    if (Test-Path -LiteralPath $File) { $names = @([IO.File]::ReadAllText($File).Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'NO_BARCODE_PRINT_FILE' }) }
    return (@('NO_BARCODE_PRINT_FILE') + $names) -join ','
}

function Assert-NotInUse([string]$File) {
    try { [IO.File]::Open($File, 'Open', 'Read', 'None').Close() }
    catch { Stop-Script "$File is in use. Close both applications (and Access) and try again." }
}

function Read-Table($Connection, [string]$Sql, $Transaction) {
    $command = $Connection.CreateCommand(); $command.CommandText = $Sql; $command.Transaction = $Transaction
    $table = New-Object System.Data.DataTable
    [void](New-Object System.Data.OleDb.OleDbDataAdapter $command).Fill($table)
    return , $table
}

function Get-TableNames($Connection) { @($Connection.GetSchema('Tables').Rows | Where-Object { $_.TABLE_TYPE -eq 'TABLE' } | ForEach-Object { $_.TABLE_NAME }) }

function Add-Rows($Connection, $Transaction, [string]$Table, [string[]]$Columns, $Rows) {
    foreach ($row in $Rows) {
        $command = $Connection.CreateCommand(); $command.Transaction = $Transaction
        $command.CommandText = "INSERT INTO [$Table] ([" + ($Columns -join '], [') + ']) VALUES (' + ((@('?') * $Columns.Count) -join ', ') + ')'
        foreach ($column in $Columns) {
            $parameter = $command.Parameters.AddWithValue($column, $row[$column])
            if ($row[$column] -is [datetime]) { $parameter.OleDbType = [System.Data.OleDb.OleDbType]::Date }
        }
        [void]$command.ExecuteNonQuery()
    }
}

# Every value of every row, in a fixed order, to compare what was written with what was read
function Get-Fingerprint($Rows, [string[]]$Columns) {
    @(foreach ($row in $Rows) { ($Columns | ForEach-Object { if ($row[$_] -is [datetime]) { $row[$_].ToString('s') } else { [string]$row[$_] } }) -join '|' }) | Sort-Object
}



$workDir = Join-Path $env:TEMP ('parts-copy-' + [guid]::NewGuid().ToString('N'))
$old = $null; $new = $null; $transaction = $null
try {
    $OldDb = (Resolve-Path -LiteralPath $OldDb).ProviderPath
    $NewDb = (Resolve-Path -LiteralPath $NewDb).ProviderPath
    if ($OldDb -eq $NewDb) { Stop-Script 'The old and the V2.0 database are the same file.' }
    Assert-NotInUse $OldDb
    Assert-NotInUse $NewDb
    New-Item -ItemType Directory $workDir | Out-Null
    $oldCopy = Join-Path $workDir 'old.accdb'
    Copy-Item -LiteralPath $OldDb $oldCopy
    $old = New-Object System.Data.OleDb.OleDbConnection (Get-ConnectionString $OldDb $oldCopy)
    try { $old.Open() }
    catch [InvalidOperationException] {
        # The client PC has only the 32-bit Access driver (the app is 32-bit), so start again in 32-bit PowerShell
        $ps32 = "$env:windir\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
        if (-not [Environment]::Is64BitProcess -or -not (Test-Path $ps32)) { throw }
        $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath, '-OldDb', $OldDb, '-NewDb', $NewDb)
        if ($Copy) { $arguments += '-Copy' }
        & $ps32 @arguments
        exit $LASTEXITCODE
    }
    $new = New-Object System.Data.OleDb.OleDbConnection (Get-ConnectionString $NewDb $NewDb)
    $new.Open()

    # Right files, right way round, and V2.0 still clean
    if ((Get-TableNames $old) -contains 'PART_RUNNING_SERIAL') { Stop-Script "$OldDb is a V2.0 database, not the old version." }
    if ((Get-TableNames $new) -notcontains 'PART_RUNNING_SERIAL') { Stop-Script "$NewDb is not a V2.0 database." }
    foreach ($table in 'PART_DETAILS', 'DIGITAL_IO_LINE_DETAILS', 'TESTING_DATA', 'PART_RUNNING_SERIAL') {
        $count = (Read-Table $new "SELECT * FROM [$table]").Rows.Count
        if ($count -gt 0) { Stop-Script "The V2.0 database is not clean: $table has $count rows. Nothing was changed." }
    }

    $oldParts = Read-Table $old 'SELECT * FROM PART_DETAILS'
    $oldLines = Read-Table $old 'SELECT * FROM DIGITAL_IO_LINE_DETAILS'
    $oldLogins = Read-Table $old 'SELECT * FROM EMPLOYEE_INFO'
    $columns = @{}
    foreach ($item in @(@('PART_DETAILS', $oldParts), @('DIGITAL_IO_LINE_DETAILS', $oldLines), @('EMPLOYEE_INFO', $oldLogins))) {
        $newColumns = @((Read-Table $new "SELECT * FROM [$($item[0])]").Columns | ForEach-Object { $_.ColumnName } | Where-Object { $_ -notin 'ID', 'BARCODE_PRN_FILE_NAME' })
        $missing = @($newColumns | Where-Object { -not $item[1].Columns.Contains($_) })
        if ($missing) { Stop-Script "$($item[0]) in the old database has no column $($missing -join ', '). Nothing was changed." }
        $columns[$item[0]] = $newColumns
    }

    $parts = @($oldParts.Rows | Where-Object { $_.IS_ACTIVE })
    $partNumbers = @($parts | ForEach-Object { $_.PART_NUMBER })
    $lines = @($oldLines.Rows | Where-Object { $partNumbers -contains $_.DILD_PART_NUMBER })
    $existingLogins = @((Read-Table $new 'SELECT EMPLOYEE_NUMBER FROM EMPLOYEE_INFO').Rows | ForEach-Object { $_.EMPLOYEE_NUMBER })
    $logins = @($oldLogins.Rows | Where-Object { $existingLogins -notcontains $_.EMPLOYEE_NUMBER })

    Write-Output "Old database : $OldDb"
    Write-Output "V2.0 database: $NewDb"
    Write-Output ''
    Write-Output "Active parts to copy : $($parts.Count)   (deleted parts left out: $($oldParts.Rows.Count - $parts.Count))"
    Write-Output "Lines to copy        : $($lines.Count)"
    Write-Output "Logins to copy       : $($logins.Count)   (already in V2.0: $($oldLogins.Rows.Count - $logins.Count))"
    Write-Output ''
    foreach ($part in $parts) {
        $lineCount = @($lines | Where-Object { $_.DILD_PART_NUMBER -eq $part.PART_NUMBER }).Count
        $notes = @()
        if ($lineCount -ne 24) { $notes += "WARNING: has $lineCount lines, expected 24" }
        if (@($parts | Where-Object { $_.ALC -eq $part.ALC }).Count -gt 1) { $notes += 'WARNING: another active part has the same ALC code' }
        if ([string]$part.IMAGE_PATH -and -not (Test-Path -LiteralPath $part.IMAGE_PATH)) { $notes += "WARNING: image not found: $($part.IMAGE_PATH)" }
        Write-Output ("  {0}  ALC {1}  {2}  {3}" -f $part.PART_NUMBER, $part.ALC, $part.PART_NAME, ($notes -join '; '))
    }
    Write-Output ''
    $labelListFile = Join-Path (Split-Path $NewDb) 'BarcodePrintFileNames.txt'
    $labelList = Get-LabelFileList $labelListFile
    Write-Output "Label file list      : $labelList"
    Write-Output ''
    if ($parts.Count -eq 0) { Stop-Script 'The old database has no active parts.' }
    if (-not $Copy) { Write-Output 'Nothing was copied. Run the same command with -Copy at the end to copy.'; return }

    $backup = "$NewDb.before-parts-copy.$(Get-Date -Format yyyyMMddHHmmss)"
    Copy-Item -LiteralPath $NewDb $backup
    $transaction = $new.BeginTransaction()
    # Parts first: the database refuses lines of a part it does not have
    Add-Rows $new $transaction 'PART_DETAILS' $columns['PART_DETAILS'] $parts
    Add-Rows $new $transaction 'DIGITAL_IO_LINE_DETAILS' $columns['DIGITAL_IO_LINE_DETAILS'] $lines
    Add-Rows $new $transaction 'EMPLOYEE_INFO' $columns['EMPLOYEE_INFO'] $logins

    foreach ($item in @(@('PART_DETAILS', $parts), @('DIGITAL_IO_LINE_DETAILS', $lines), @('EMPLOYEE_INFO', $logins))) {
        $written = @((Read-Table $new "SELECT * FROM [$($item[0])]" $transaction).Rows)
        if ($item[0] -eq 'EMPLOYEE_INFO') { $written = @($written | Where-Object { $existingLogins -notcontains $_.EMPLOYEE_NUMBER }) }
        $expected = (Get-Fingerprint $item[1] $columns[$item[0]]) -join "`n"
        if ($expected -cne ((Get-Fingerprint $written $columns[$item[0]]) -join "`n")) { Stop-Script "$($item[0]) does not match the old database after copying." }
    }
    $transaction.Commit(); $transaction = $null
    Write-Output "DONE. Copied and checked: $($parts.Count) parts, $($lines.Count) lines, $($logins.Count) logins."
    Write-Output "Backup of the clean database: $backup"
    try {
        if (Test-Path -LiteralPath $labelListFile) { Copy-Item -LiteralPath $labelListFile "$labelListFile.before-parts-copy.$(Get-Date -Format yyyyMMddHHmmss)" }
        [IO.File]::WriteAllText($labelListFile, $labelList)
        Write-Output "Label file list updated: $labelListFile"
    }
    catch { Write-Output "WARNING: the parts were copied, but $labelListFile could not be updated. Add NO_BARCODE_PRINT_FILE to it by hand. $($_.Exception.Message)" }
    Write-Output 'Next: set the Machine ID on the Admin page, then select the label file of every part in SETTINGS.'
}
catch {
    if ($transaction) { $transaction.Rollback(); Write-Output 'The copy was undone, the V2.0 database is unchanged.' }
    Write-Output $_.Exception.Message
    exit 1
}
finally {
    foreach ($connection in $old, $new) { if ($connection) { $connection.Close() } }
    # The Access driver can hold the file for a moment after closing
    for ($try = 1; $try -le 20 -and (Test-Path -LiteralPath $workDir); $try++) {
        [GC]::Collect(); [GC]::WaitForPendingFinalizers()
        try { Remove-Item -LiteralPath $workDir -Recurse -Force -Confirm:$false -ErrorAction Stop } catch { Start-Sleep -Milliseconds 500 }
    }
    if (Test-Path -LiteralPath $workDir) { Write-Output "Please delete this temporary folder by hand: $workDir" }
}