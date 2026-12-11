# Verbindung zur Exchange Online PowerShell

![Version](https://img.shields.io/badge/Version-0.0.2-0078D4?labelColor=334155) ![PowerShell](https://img.shields.io/badge/Windows_PowerShell-5.1-0078D4?labelColor=334155) ![Autor](https://img.shields.io/badge/Autor-Daniel._H-0891B2?labelColor=334155) [![GitHub](https://img.shields.io/badge/GitHub-blkxenon-0891B2?logo=github&logoColor=white&labelColor=334155)](https://github.com/blkxenon)

## Inhaltsverzeichnis

* [Zweck](#zweck)
* [Voraussetzungen](#voraussetzungen)
* [Konfiguration](#konfiguration)
* [Ausführung](#ausführung)
  * [Start über die CMD-Datei](#start-über-die-cmd-datei)
  * [Manueller Start über PowerShell](#manueller-start-über-powershell)
* [Hinweise](#hinweise)
* [Haftungsausschluss](#haftungsausschluss)

<br>

## Zweck

Mit diesem PowerShell-Skript lässt sich eine Verbindung zur **Exchange Online PowerShell direkt vom eigenen Computer oder einem separaten Admin-Server** herstellen. Dadurch ist es nicht notwendig, sich zuerst auf der dafür vorgesehenen Azure-VM anzumelden.

Das Skript verwendet einen hinterlegten Benutzer für die Anmeldung bei Exchange Online. Nach erfolgreicher Anmeldung können die verfügbaren Exchange-Online-PowerShell-Befehle in der aktuellen Sitzung ausgeführt werden.

<br>

## Voraussetzungen

- PowerShell auf dem Computer oder Admin-Server, von dem die Verbindung hergestellt werden soll.
- Das installierte PowerShell-Modul **ExchangeOnlineManagement**.
- Ein Benutzerkonto in **Microsoft Entra ID (Azure AD)** mit den erforderlichen Berechtigungen für **Exchange Online und die Exchange Online PowerShell**.
- Die Anmeldung muss gemäß den geltenden Anmelde- und Sicherheitsrichtlinien möglich sein.
- Die separate Anleitung zur Installation des Moduls **ExchangeOnlineManagement** befindet sich im Repository **PowerShell-Scripts** unter **Exchange Online (EXO) → [01_Voraussetzungen](../01_Voraussetzungen/)**.

<br>

## Konfiguration

Vor dem ersten Start muss im Skript der Benutzername des berechtigten Kontos eingetragen werden:

```powershell
Benutzer für die Anmeldung an Exchange Online
$CAUser = "CA-UsernameXXXXXXX@domain.xx"
```

Den Platzhalter durch den tatsächlichen **User Principal Name (UPN)** des vorgesehenen Kontos ersetzen, beispielsweise `ca.benutzer@beispiel.at`.

Das Skript verwendet außerdem folgenden lokalen Arbeitsordner:

```powershell
Lokales Arbeitsverzeichnis
$OutputPath = "C:\Temp"
```

Der Ordner wird bei Bedarf erstellt. Anschließend wechselt das Skript in dieses Verzeichnis. Es werden dabei keine Berichte oder Exportdateien erzeugt.

<br>

## Ausführung

Für den Start stehen zwei Möglichkeiten zur Verfügung:

### Start über die CMD-Datei:

Die enthaltene **CMD-Datei** dient ausschließlich dazu, das PowerShell-Skript aufzurufen. So muss nicht bei jeder Verwendung zuerst manuell eine PowerShell-Konsole geöffnet und das Skript eingegeben werden.

1. Die CMD-Datei starten.
2. Den Anmeldevorgang mit dem hinterlegten Benutzer abschließen.
3. Nach erfolgreicher Verbindung die Exchange-Online-PowerShell-Befehle in der geöffneten Sitzung ausführen.

Die CMD-Datei übernimmt keine zusätzliche Exchange-Online-Konfiguration und ersetzt das PowerShell-Skript nicht.

**Optionales Icon:** Das enthaltene Icon ist optional & dient nur der optischen Gestaltung einer Verknüpfung zur CMD-Datei. Für die Ausführung ist es nicht erforderlich.

### Manueller Start über PowerShell:

Alternativ kann das PowerShell-Skript direkt gestartet werden:

1. Die `.ps1`-Datei lokal speichern.
2. PowerShell öffnen und in den Ordner mit der Skriptdatei wechseln.
3. Das Skript starten, beispielsweise bei einem Dateinamen `Connect-ExchangeOnline-CA.ps1`:

   ```powershell
   .\Connect-ExchangeOnline-CA.ps1
   ```
4. Den Anmeldevorgang abschließen und anschließend die Exchange-Online-Befehle in dieser PowerShell-Sitzung ausführen.

**Hinweis:** Der Dateiname im Beispiel muss gegebenenfalls an den tatsächlichen Namen der Skriptdatei angepasst werden.

<br>

## Hinweise

- Die Verbindung wird direkt vom Computer oder Admin-Server aufgebaut. Eine Anmeldung auf der Azure-VM ist dafür nicht erforderlich.
- Im Skript wird **kein Passwort** hinterlegt. Es gibt nur den konfigurierten Benutzernamen an `Connect-ExchangeOnline` weiter. Das Passwort wird anschließend interaktiv abgefragt.
- Welche Exchange-Online-Befehle ausgeführt werden dürfen, hängt von den Berechtigungen des verwendeten Kontos ab.
- Das Skript prüft nicht gesondert, ob die Verbindung erfolgreich aufgebaut wurde, bevor es das Arbeitsverzeichnis setzt.
- Die CMD-Datei ist eine Starthilfe & das Icon ist optional.

## Haftungsausschluss

Die Skripte werden ohne Gewährleistung bereitgestellt. Die Verwendung erfolgt auf eigene Verantwortung. Vor dem produktiven Einsatz wird eine Prüfung in einer geeigneten Testumgebung empfohlen.
