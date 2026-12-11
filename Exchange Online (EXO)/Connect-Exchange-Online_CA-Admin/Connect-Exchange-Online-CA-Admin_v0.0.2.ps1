<#
.SYNOPSIS
Stellt eine Verbindung zu Exchange Online mit einem vordefinierten CA-Benutzer her.

.DESCRIPTION
Verbindet die aktuelle PowerShell-Sitzung mit Exchange Online und startet den Anmeldevorgang für den hinterlegten CA-Benutzer.

.NOTES
Autor   : Daniel H.
GitHub  : https://github.com/blkxenon
Version : 0.0.2
#>

# ==========================================
# Exchange Online Verbindung herstellen
# ==========================================

# CA-User für die Anmeldung an Exchange Online
$CAUser = "CA-UsernameXXXXXXX@domain.xx"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Verbindung zu Exchange Online wird hergestellt..." -ForegroundColor Yellow
Write-Host " Benutzer: $CAUser" -ForegroundColor Gray
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Verbindung zu Exchange Online herstellen
Connect-ExchangeOnline -UserPrincipalName $CAUser

# Zielpfad
$OutputPath = "C:\Temp"

# Ordner anlegen, falls nicht vorhanden
if (-not (Test-Path -Path $OutputPath)) {
    New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
}

# In den Ordner wechseln
Set-Location -Path $OutputPath

Write-Host ""
Write-Host "Aktuelles Verzeichnis: $(Get-Location)" -ForegroundColor Green
