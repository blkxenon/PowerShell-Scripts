<#
.SYNOPSIS
    Exchange Move Request Check and Cleanup

.DESCRIPTION
    Stellt eine Remote-PowerShell-Verbindung zum Exchange Server her,
    prüft eine angegebene Mailbox auf vorhandene Move Requests und zeigt die
    wichtigsten Informationen übersichtlich an.

    Optional kann eine gefundene Move Request direkt entfernt werden.

.FUNCTIONS
    Connect-Exchange
        Stellt die Verbindung zum Exchange PowerShell Endpoint her.

    Get-MoveRequestInfo
        Prüft, ob für die angegebene Mailbox eine Move Request vorhanden ist.

    Remove-MoveRequestInfo
        Entfernt eine vorhandenen Move Request nach Benutzerbestätigung.

.NOTES
    Autor   : Daniel H.
    GitHub  : https://github.com/blkxenon
    Version : 0.0.1
#>

#region Variables

# FQDN des Exchange-On-Premises-Servers
$ExchangeServer = "exchange.example.local"

#endregion Variables

#region Functions

function Connect-Exchange
{
    try
    {
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host " Exchange Verbindung" -ForegroundColor Cyan
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host ""

        Write-Host "Verbinde mit $ExchangeServer ..." -ForegroundColor Yellow

        $Global:Session = New-PSSession `
            -ConfigurationName Microsoft.Exchange `
            -ConnectionUri "http://$ExchangeServer/PowerShell/" `
            -Authentication Kerberos `
            -ErrorAction Stop

        Import-PSSession $Global:Session `
            -DisableNameChecking `
            -AllowClobber | Out-Null

        Write-Host ""
        Write-Host "Verbindung erfolgreich hergestellt." -ForegroundColor Green
    }
    catch
    {
        Write-Host ""
        Write-Host "Fehler beim Aufbau der Exchange Verbindung." -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        exit 1
    }
}

function Get-MoveRequestInfo
{
    param
    (
        [string]$Mailbox
    )

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host " Move Request Analyse" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""

    Write-Host "Mailbox: $Mailbox" -ForegroundColor White

    try
    {
        $MoveRequest = Get-MoveRequest -Identity $Mailbox -ErrorAction Stop

        Write-Host ""
        Write-Host "Move Request gefunden." -ForegroundColor Green
        Write-Host ""

        $MoveRequest | Format-List `
            DisplayName, `
            Status, `
            Flags, `
            TargetDatabase, `
            BatchName

        return $MoveRequest
    }
    catch
    {
        Write-Host ""
        Write-Host "Keine Move Request gefunden." -ForegroundColor Green
        return $null
    }
}

function Remove-MoveRequestInfo
{
    param
    (
        [string]$Mailbox
    )

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host " Move Request entfernen" -ForegroundColor Yellow
    Write-Host "========================================" -ForegroundColor Yellow
    Write-Host ""

    $Answer = Read-Host "Move Request entfernen? (J/N)"

    if ($Answer -eq "J")
    {
        try
        {
            Remove-MoveRequest `
                -Identity $Mailbox `
                -Confirm:$false `
                -ErrorAction Stop

            Write-Host ""
            Write-Host "Move Request erfolgreich entfernt." -ForegroundColor Green
        }
        catch
        {
            Write-Host ""
            Write-Host "Fehler beim Entfernen der Move Request." -ForegroundColor Red
            Write-Host $_.Exception.Message -ForegroundColor Red
        }
    }
    else
    {
        Write-Host ""
        Write-Host "Vorgang durch Benutzer abgebrochen." -ForegroundColor Yellow
    }
}

#endregion Functions

#region Main

Clear-Host

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Exchange Move Request Utility" -ForegroundColor Cyan
Write-Host " Version 0.0.1" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$Mailbox = Read-Host "Bitte Mailadresse eingeben"

if ($Mailbox -eq "")
{
    Write-Host ""
    Write-Host "Keine Mailadresse angegeben." -ForegroundColor Red
    exit 1
}

Connect-Exchange

$MoveRequest = Get-MoveRequestInfo -Mailbox $Mailbox

if ($MoveRequest)
{
    Remove-MoveRequestInfo -Mailbox $Mailbox
}

if ($Global:Session)
{
    Remove-PSSession $Global:Session
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Vorgang abgeschlossen" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

#endregion Main