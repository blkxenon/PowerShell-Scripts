# AD-ClearGroupManager

![Version](https://img.shields.io/badge/Version-0.0.9-0078D4?labelColor=334155) ![PowerShell](https://img.shields.io/badge/Windows_PowerShell-5.1-0078D4?labelColor=334155) ![Autor](https://img.shields.io/badge/Autor-Daniel._H-0891B2?labelColor=334155) [![GitHub](https://img.shields.io/badge/GitHub-blkxenon-0891B2?logo=github&logoColor=white&labelColor=334155)](https://github.com/blkxenon)

## Inhaltsverzeichnis

* [Zweck](#zweck)
* [Voraussetzungen](#voraussetzungen)
* [Einrichtung](#einrichtung)
* [Ausnahmen definieren](#ausnahmen-definieren)
* [Verwendung](#verwendung)
* [Einstellungen beim Aufruf überschreiben](#einstellungen-beim-aufruf-überschreiben)
* [CSV-Status und Filterung](#csv-status-und-filterung)
* [Ausgabe und Sicherheit](#ausgabe-und-sicherheit)
* [Haftungsausschluss](#haftungsausschluss)

<br>

## Zweck

Das Skript durchsucht eine definierte OU nach Sicherheits- und Verteilergruppen mit hinterlegter E-Mail-Adresse. Es ermöglicht die Erstellung einer CSV-Übersicht der betroffenen Gruppen einschließlich ihrer aktuellen Einstellungen sowie die Bereinigung des unter **„Verwaltet von“ (managedBy)** eingetragenen Benutzers und seiner zugehörigen Berechtigung zur Mitgliederverwaltung.
Bei der Bereinigung werden der managedBy-Eintrag sowie die entsprechende explizite Schreibberechtigung (WriteProperty) auf das Attribut member entfernt. Geerbte oder anderweitig delegierte Berechtigungen bleiben unverändert.

## Voraussetzungen

Windows PowerShell 5.1, RSAT-Modul ActiveDirectory, AD-Lese- und Schreibrechte für Gruppen und deren Berechtigungen. Nur für klassisches lokales AD. Im Test zuerst mit einer Test-OU ausführen.

## Einrichtung

Die mitgelieferte Beispielkonfiguration AD-ClearGroupManager.sample.psd1 in AD-ClearGroupManager.psd1 umbenennen bzw. kopieren und anschließend die gewünschten Einstellungen, insbesondere die Ziel-OU, anpassen.

```powershell
Copy-Item .\AD-ClearGroupManager.sample.psd1 .\AD-ClearGroupManager.psd1
```

## Ausnahmen definieren

Über `ActiveDirectory.ExcludedGroups` in der Datei `AD-ClearGroupManager.psd1` können einzelne AD-Gruppen von der Verarbeitung ausgeschlossen werden. Die Ausnahmen gelten sowohl für den Modus `Export` als auch für `Apply`: Diese Gruppen erscheinen nicht in der CSV-Übersicht und werden nicht bereinigt.

Mehrere Gruppen können in der Konfiguration untereinander eingetragen werden:

```powershell
# Ausnahmen: exakte Namen, SAM-Kontonamen oder Distinguished Names.
ExcludedGroups = @(
    'IT-Administratoren'
    'Verteilergruppe-Personal'
    'CN=Spezialgruppe,OU=Gruppen,DC=example,DC=com'
)
```

* Pro Zeile einen Gruppennamen in einfachen Anführungszeichen angeben. Zwischen den Einträgen sind keine Kommas erforderlich.
* Unterstützt werden der **Name**, der **SamAccountName** oder der **DistinguishedName** (eindeutiger AD-Pfad) der Gruppe.
* Die Werte müssen **exakt übereinstimmen**; Groß- und Kleinschreibung spielt keine Rolle.
* Platzhalter wie `IT-\*` oder reguläre Ausdrücke werden nicht unterstützt.
* Wenn keine Gruppen ausgeschlossen werden sollen, `ExcludedGroups = @()` verwenden.

Die Ausnahmeliste kann für einen einzelnen Lauf auch über den Aufrufparameter `-ExcludedGroups` überschrieben werden:

```powershell
.\AD-ClearGroupManager.ps1 -Mode Export -ExcludedGroups @('Gruppe1', 'Gruppe2')
```

Die PSD1 bleibt bei einer solchen Überschreibung unverändert. Vor einer Bereinigung empfiehlt sich ein Export zur Kontrolle der tatsächlich berücksichtigten Gruppen.

## Verwendung

### Betriebsmodi (`Settings.Mode` beziehungsweise `-Mode`)

|Modus|Funktion|Änderungen im Active Directory|
|-|-|-|
|`Export`|Erstellt eine CSV nur für Gruppen mit eingetragenem Manager und zeigt den Status seiner zugehörigen Mitgliedschaftsberechtigung.|**Nein**|
|`Apply` mit `DryRun = $true`|Erstellt denselben CSV-Bericht und zeigt den Testlauf an.|**Nein**|
|`Apply` mit `DryRun = $false`|Erstellt zunächst den CSV-Bericht. Nach Eingabe von `BEREINIGEN` werden die exakt passenden expliziten Mitgliedschaftsrechte des bisherigen Managers entfernt und anschließend `managedBy` geleert. Eine Ergebnis-CSV protokolliert den Lauf. Eine DACL-Sicherung entsteht nur vor einer geplanten Berechtigungsänderung.|**Ja, nach Bestätigung**|

**Aufruf mit den Einstellungen aus der PSD1:**

```powershell
.\AD-ClearGroupManager.ps1
```

Ohne Aufrufparameter verwendet das Skript die Werte aus `AD-ClearGroupManager.psd1`. Ob der Lauf nur exportiert, eine Bereinigung simuliert oder nach Bestätigung Änderungen durchführt, hängt von `Mode` und `DryRun` in der Konfiguration ab.

**Einstellungen für einen Lauf überschreiben:** Explizit übergebene Parameter haben Vorrang. Für alle nicht angegebenen Parameter gelten weiterhin die Werte aus der PSD1. Die Konfigurationsdatei bleibt unverändert. Die Zuordnung steht unter [Einstellungen beim Aufruf überschreiben](#einstellungen-beim-aufruf-überschreiben).

**Nur exportieren, unabhängig vom konfigurierten Modus:**

```powershell
.\AD-ClearGroupManager.ps1 -Mode Export
```

**Bereinigung simulieren:**

```powershell
.\AD-ClearGroupManager.ps1 -Mode Apply -DryRun:$true
```

**Bereinigung durchführen (erst nach Eingabe von `BEREINIGEN`):**

```powershell
.\AD-ClearGroupManager.ps1 -Mode Apply -DryRun:$false
```

## Einstellungen beim Aufruf überschreiben

Explizite Aufrufparameter haben Vorrang vor der PSD1. Die Datei bleibt unverändert. Standardwerte stehen nur in der PSD1.

```powershell
.\AD-ClearGroupManager.ps1 -OrganizationalUnit 'OU=Test,DC=example,DC=com' -Recursive:$false
```

Aus CMD mit Zeichenkettenparameter:

```cmd
powershell.exe -NoProfile -File "AD-ClearGroupManager.ps1" -Mode Export
```

|PSD1-Schlüssel|Parameter|
|-|-|
|Settings.Mode|`-Mode`|
|Settings.OutputPath|`-OutputPath`|
|Settings.DryRun|`-DryRun:$true` / `-DryRun:$false`|
|ActiveDirectory.OrganizationalUnit|`-OrganizationalUnit`|
|ActiveDirectory.Recursive|`-Recursive:$true` / `-Recursive:$false`|
|ActiveDirectory.ExcludedGroups|`-ExcludedGroups @('Gruppe1','Gruppe2')`|

**Wichtig:** Parameter mit Wahrheitswerten ($true/$false) oder mehreren Werten (Arrays) sollten direkt in einer PowerShell-Sitzung übergeben werden, da diese bei einem Aufruf über die Windows-Eingabeaufforderung (CMD) nicht automatisch als PowerShell-Ausdrücke interpretiert werden.

## CSV-Status und Filterung

Die CSV enthält nur Gruppen mit einem eingetragenen Manager (`managedBy`). Gruppen ohne Manager werden nicht ausgegeben.

|ManagerStatus|Mitgliedschaftsberechtigung|Bedeutung|
|-|-|-|
|Manager vorhanden|Berechtigung zum Ändern vorhanden|Exakt passende explizite Berechtigung des Managers erkannt.|
|Manager vorhanden|Keine passende Berechtigung zum Ändern vorhanden|Manager eingetragen, aber keine exakt passende explizite Berechtigung erkannt.|
|Manager vorhanden|Prüfung fehlgeschlagen|Berechtigung konnte nicht geprüft werden; Fehlerdetails stehen in der Spalte `Fehler`.|



## Ausgabe und Sicherheit

**Ausgabeordner:** <br>
Beide Konfigurationen verwenden `OutputPath = 'Output'`. Das Skript legt den Unterordner `Output` neben der PS1 bei Bedarf an. Die CSV-Berichte und DACL-Sicherungen landen unabhängig vom aktuellen Arbeitsverzeichnis in diesem Ordner. Der Parameter `-OutputPath` überschreibt den Ausgabeordner für den jeweiligen Lauf. Relative Pfade gelten ab dem Skriptordner, absolute Laufwerks- und UNC-Pfade werden direkt verwendet.



Das Skript liest und speichert über LDAP nur die Zugriffsregeln (DACL). Es verwendet für die AD-Abfragen, die Änderung und die Nachkontrolle denselben beschreibbaren Domänencontroller. Nach dem Speichern liest das Skript die Berechtigung erneut. `managedBy` wird erst geleert, wenn keine passende explizite Regel mehr vorhanden und der bisherige Manager unverändert ist. Ist bereits keine passende Regel vorhanden, wird die DACL nicht geschrieben. Bei einem Fehler vor dem Leeren bleibt der Eintrag unter „Verwaltet von“ bestehen.

Vor Änderungen schreibt das Skript eine CSV mit dem Ist-Zustand. Darin steht auch der bisherige Eintrag unter „Verwaltet von“. Eine Ergebnis-CSV protokolliert Erfolg und Fehler. Beide CSV-Dateien verwenden Semikolon als Trennzeichen.

**Wann entsteht eine `ACL\_\*.txt`?** <br>
Nur im bestätigten Bereinigungslauf und nur für Gruppen, bei denen das Skript eine passende Berechtigung zur Mitgliederverwaltung entfernen soll. Die Datei enthält die bisherigen Zugriffsregeln (DACL) als SDDL-Text. Die Sicherung dient als Referenz für eine manuelle Wiederherstellung. Der Dateiname folgt dem Muster `ACL\_<Gruppenname>\_<Objekt-GUID>\_<Zeitstempel>.txt`. Der Gruppenname steht vorne, damit die Sicherung direkt zugeordnet werden kann. Für Windows-Dateinamen unzulässige Zeichen werden durch `\_` ersetzt; lange Namen werden auf höchstens 64 Zeichen gekürzt. Die GUID unterscheidet auch gleichnamige Gruppen. Bereits vorhandene Sicherungen werden nicht umbenannt oder überschrieben. Kann die Datei nicht gespeichert werden, überspringt das Skript die Bereinigung dieser Gruppe und protokolliert den Fehler. Scheitert die AD-Änderung erst nach der Sicherung, bleibt die Datei erhalten.

Wird nur „Verwaltet von“ (`managedBy`) geleert, entsteht keine `ACL\_\*.txt`: Die Zugriffsregeln bleiben unverändert und der bisherige Manager steht in der Vorher-CSV. Auch `Export` und `DryRun` erstellen keine DACL-Sicherungen. Das Skript stellt Änderungen nicht automatisch wieder her. Der Ausgabeordner sollte vor unbefugtem Zugriff geschützt sein, da die Dateien Gruppen- und Berechtigungsdaten enthalten.

**Wichtig:** <br>
Die Option `„Manager kann Mitgliedschaftsliste aktualisieren“` in den Eigenschaften einer AD-Gruppe wird über eine entsprechende Berechtigung gesteuert und nicht über ein eigenes Attribut.
Bei der Bereinigung entfernt das Skript den unter `„Verwaltet von“` eingetragenen Benutzer sowie dessen eindeutig zuordenbare Berechtigung zur Mitgliederverwaltung. Andere, beispielsweise geerbte oder zusätzlich vergebene Berechtigungen bleiben unverändert. Dadurch kann der bisherige Benutzer unter Umständen weiterhin zur Verwaltung der Gruppenmitglieder berechtigt sein.
Kann der eingetragene Benutzer nicht eindeutig ermittelt werden, wird die betreffende Gruppe übersprungen. Nach der Bereinigung wird geprüft, ob der Eintrag `„Verwaltet von“ (managedBy)` erfolgreich entfernt wurde. Die Berechtigungen können bei Bedarf zusätzlich in den Gruppeneigenschaften kontrolliert werden.
Treten während der Verarbeitung Fehler auf, werden bereits durchgeführte Änderungen nicht automatisch rückgängig gemacht.

## Haftungsausschluss

Die Skripte werden ohne Gewährleistung bereitgestellt. Die Verwendung erfolgt auf eigene Verantwortung.

Vor dem produktiven Einsatz sollten die Skripte geprüft und auf ihre Eignung für die jeweilige Active-Directory-Umgebung getestet werden.