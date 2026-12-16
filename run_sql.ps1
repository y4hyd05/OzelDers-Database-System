<#
  run_sql.ps1 - SQL dosyalarini sirayla calistirir (SSMS'e gerek kalmadan).

  Kullanim:
    .\run_sql.ps1                      # sql klasorundeki 00-06 dosyalarinin hepsi (sifirdan kurulum)
    .\run_sql.ps1 sql\07_tests.sql     # tek bir dosya

  Sunucu varsayilan: localhost\SQLEXPRESS (Windows kimlik dogrulamasi).
  Degistirmek icin:  $env:OZELDERS_SERVER = "BASKA\SUNUCU"
#>
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Files)

$ErrorActionPreference = 'Stop'
$server = if ($env:OZELDERS_SERVER) { $env:OZELDERS_SERVER } else { 'localhost\SQLEXPRESS' }
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not $Files) {
    $Files = Get-ChildItem (Join-Path $root 'sql') -Filter '0*.sql' |
             Where-Object { $_.Name -match '^0[0-6]_' } |
             Sort-Object Name | ForEach-Object FullName
}

$conn = New-Object System.Data.SqlClient.SqlConnection "Server=$server;Database=master;Integrated Security=True;TrustServerCertificate=True"
$conn.FireInfoMessageEventOnUserErrors = $false
$conn.add_InfoMessage({ param($s, $e) foreach ($m in $e.Errors) { Write-Host "  $($m.Message)" -ForegroundColor DarkGray } })
$conn.Open()

try {
    foreach ($file in $Files) {
        $path = Resolve-Path $file
        Write-Host "==> $(Split-Path -Leaf $path)" -ForegroundColor Cyan
        $text = Get-Content $path -Raw -Encoding UTF8
        # Batch'leri tek basina satirdaki GO ile ayir
        $batches = [regex]::Split($text, '(?im)^\s*GO\s*;?\s*$')
        foreach ($batch in $batches) {
            if ($batch.Trim().Length -eq 0) { continue }
            $cmd = $conn.CreateCommand()
            $cmd.CommandText = $batch
            $cmd.CommandTimeout = 120
            $reader = $cmd.ExecuteReader()
            # DataTable.Load bir sonuc kumesini okuyup okuyucuyu bir sonrakine gecirir
            while (-not $reader.IsClosed) {
                if ($reader.FieldCount -gt 0) {
                    $table = New-Object System.Data.DataTable
                    $table.Load($reader)
                    if ($table.Rows.Count -gt 0) { $table | Format-Table -AutoSize | Out-String -Width 400 | Write-Host }
                }
                elseif (-not $reader.NextResult()) { break }
            }
            $reader.Close()
        }
    }
    Write-Host "Tamamlandi." -ForegroundColor Green
}
finally {
    $conn.Close()
}
