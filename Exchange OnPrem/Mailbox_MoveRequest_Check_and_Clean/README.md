# Exchange OnPrem: Move Request Check and Cleanup

![Version](https://img.shields.io/badge/Version-0.0.1-0078D4?labelColor=334155) ![PowerShell](https://img.shields.io/badge/Windows_PowerShell-5.1-0078D4?labelColor=334155) ![Autor](https://img.shields.io/badge/Autor-Daniel._H-0891B2?labelColor=334155) [![GitHub](https://img.shields.io/badge/GitHub-blkxenon-0891B2?logo=github&logoColor=white&labelColor=334155)](https://github.com/blkxenon)

## Inhaltsverzeichnis

* [Zweck](#zweck)
* [Voraussetzungen](#voraussetzungen)
* [Konfiguration](#konfiguration)
* [Ausführung](#ausführung)
  * [Manueller Start über PowerShell](#manueller-start-über-powershell)
  * [Ablauf](#ablauf)
* [Hinweise](#hinweise)
* [Haftungsausschluss](#haftungsausschluss)

<br>

## Zweck

Mit diesem PowerShell-Skript lassen sich **vorhandene Exchange Move Requests für eine angegebene Mailbox prüfen und bei Bedarf entfernen**.

Das Skript stellt dazu eine Remote-PowerShell-Verbindung zu einem **Exchange On-Premises Server** her, fragt den Move Request der eingegebenen Mailbox ab und zeigt bei einem Treffer die wichtigsten Informationen an. Anschließend kann der Move Request nach ausdrücklicher Bestätigung entfernt werden.

<br>

## Voraussetzungen

- **Windows PowerShell 5.1** auf dem Computer oder Admin-Server, von dem die Verbindung hergestellt werden soll.
- Netzwerkzugriff auf den **Remote-PowerShell-Endpunkt** des Exchange On-Premises Servers (`http://<ExchangeServer>/PowerShell/`).
- Eine funktionierende **Remote-PowerShell-Verbindung zu Exchange** mit Kerberos-Authentifizierung.
- Ein Benutzerkonto mit den erforderlichen Exchange-Berechtigungen für `Get-MoveRequest` und gegebenenfalls `Remove-MoveRequest`.
- Die Anmeldung und Remoteverwaltung müssen in der jeweiligen Exchange-Umgebung möglich sein.

<br>

## Konfiguration

Vor dem ersten Start muss im Skript der FQDN des erreichbaren Exchange On-Premises Servers eingetragen werden:

```powershell
# FQDN des Exchange-On-Premises-Servers
$ExchangeServer = "exchange.example.local"
```

Den Platzhalter durch den tatsächlichen **vollqualifizierten Servernamen (FQDN)** der eigenen Exchange-Umgebung ersetzen.

Das Skript verwendet diesen Servernamen für die Remote-PowerShell-Verbindung über `New-PSSession` und `Import-PSSession`. Die Mailbox wird erst beim Start interaktiv abgefragt und muss nicht im Skript hinterlegt werden.

<br>

## Ausführung

Das Skript wird direkt über Windows PowerShell gestartet.

### Manueller Start über PowerShell:

1. Die `.ps1`-Datei lokal speichern.
2. **Windows PowerShell 5.1** öffnen und in den Ordner mit der Skriptdatei wechseln.
3. Das Skript starten, beispielsweise mit dem Dateinamen ohne Versionsangabe `Mailbox_MoveRequest_Check_and_Clean.ps1`:

   ```powershell
   .\Mailbox_MoveRequest_Check_and_Clean.ps1
   ```
4. Die Mailadresse der zu prüfenden Mailbox eingeben.
5. Falls ein Move Request gefunden wird, die angezeigten Informationen prüfen und die Rückfrage zum Entfernen mit `J` bestätigen oder mit `N` ablehnen.

**Hinweis:** Die Skriptdatei trägt aktuell den Namen `Mailbox_MoveRequest_Check_and_Clean_v0.0.1.ps1`. Die Versionsnummer im Dateinamen kann sich bei zukünftigen Aktualisierungen ändern. In den Beispielen wird deshalb nur der Dateiname ohne Versionsangabe verwendet. Beim Ausführen muss der Befehl an den tatsächlich vorhandenen Dateinamen inklusive Versionsnummer angepasst werden.

### Ablauf:

1. Das Skript stellt eine Remote-PowerShell-Verbindung zum konfigurierten Exchange-Server her.
2. Es fragt mit `Get-MoveRequest` den Move Request für die angegebene Mailbox ab.
3. Bei erfolgreicher Abfrage werden **DisplayName**, **Status**, **Flags**, **TargetDatabase** und **BatchName** ausgegeben.
4. Wenn ein Move Request gefunden wurde, fragt das Skript, ob dieser entfernt werden soll.
5. Nur bei Eingabe von `J` wird `Remove-MoveRequest` mit `-Confirm:$false` aufgerufen.
6. Am Ende versucht das Skript, die angelegte PowerShell-Sitzung zu schließen.

<br>

## Hinweise

- Das Skript arbeitet mit **Exchange On-Premises**, nicht mit Exchange Online.
- Der verwendete Exchange-Server muss den angegebenen Remote-PowerShell-Endpunkt bereitstellen und für den ausführenden Computer erreichbar sein.
- Die Authentifizierung erfolgt über **Kerberos** mit den Anmeldeinformationen des aktuell angemeldeten Benutzers.
- Welche Exchange-Befehle ausgeführt werden dürfen, hängt von den Berechtigungen des verwendeten Kontos ab.
- Das Entfernen eines Move Requests kann laufende oder geplante Postfachverschiebungen beeinflussen. Vor einer Bestätigung den Status und die Auswirkungen prüfen.
- Der Beispiel-Servername `exchange.example.local` muss vor der Verwendung ersetzt werden.

## Haftungsausschluss

Die Skripte werden ohne Gewährleistung bereitgestellt. Die Verwendung erfolgt auf eigene Verantwortung. Vor dem produktiven Einsatz wird eine Prüfung in einer geeigneten Testumgebung empfohlen.

---

<div align="center">

**Erstellt und gepflegt von [blkxenon](https://github.com/blkxenon)**

</div>
