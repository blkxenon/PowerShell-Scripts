# Voraussetzungen: Exchange Online PowerShell

![Windows PowerShell](https://img.shields.io/badge/Windows_PowerShell-5.1-0078D4?labelColor=334155) ![Modul](https://img.shields.io/badge/Modul-ExchangeOnlineManagement-0078D4?labelColor=334155) ![Autor](https://img.shields.io/badge/Autor-Daniel._H-0891B2?labelColor=334155) [![GitHub](https://img.shields.io/badge/GitHub-blkxenon-0891B2?logo=github&logoColor=white&labelColor=334155)](https://github.com/blkxenon)

<br>

## Inhaltsverzeichnis

* [Zweck](#zweck)
* [Online-Installation (empfohlen)](#1-online-installation-empfohlen)
* [Manuelle Installation ohne direkten Download auf dem Zielgerät](#2-manuelle-installation-ohne-direkten-download-auf-dem-zielgerät)
  * [Schritt 1: Modul herunterladen](#schritt-1-modul-herunterladen)
  * [Schritt 2: NUPKG-Datei entpacken](#schritt-2-nupkg-datei-entpacken)
  * [Schritt 3: Modulordner vorbereiten](#schritt-3-modulordner-vorbereiten)
  * [Schritt 4: Moduldateien kopieren](#schritt-4-moduldateien-kopieren)
  * [Schritt 5: Installation überprüfen](#schritt-5-installation-überprüfen)
* [Zusätzliche Hinweise](#zusätzliche-hinweise)
* [Haftungsausschluss](#haftungsausschluss)

<br>

## Zweck

Für die Verbindung zur **Exchange Online PowerShell** muss auf dem jeweiligen Computer oder Admin-Server das PowerShell-Modul **ExchangeOnlineManagement** installiert sein.

Das Modul kann entweder direkt über die PowerShell Gallery oder manuell installiert werden, wenn auf dem Zielgerät kein direkter Download möglich ist.

**Offizielle Quelle:** [ExchangeOnlineManagement in der PowerShell Gallery](https://www.powershellgallery.com/packages/ExchangeOnlineManagement)

Es sollte grundsätzlich die jeweils aktuelle, für die eingesetzte PowerShell-Version geeignete stabile Modulversion verwendet werden.

<br>

## Online-Installation (empfohlen)

Wenn der Computer oder Admin-Server Zugriff auf die PowerShell Gallery hat, kann das Modul direkt installiert werden.

1. **Windows PowerShell** unter dem Benutzer öffnen, der das Modul später verwenden soll.
2. Folgenden Befehl ausführen:

   ```powershell
   Install-Module -Name ExchangeOnlineManagement -Scope CurrentUser
   ```
3. Eventuelle Rückfragen zur Installation erforderlicher Komponenten oder zur Paketquelle prüfen und bestätigen.
4. Nach Abschluss die Installation kontrollieren:

   ```powershell
   Get-Module -ListAvailable -Name ExchangeOnlineManagement
   ```

Mit `-Scope CurrentUser` wird das Modul nur für den aktuellen Benutzer installiert. Für diese Variante sind normalerweise keine Administratorrechte erforderlich.

<br>

## Manuelle Installation ohne direkten Download auf dem Zielgerät

Wenn die Online-Installation auf dem Zielcomputer oder Admin-Server nicht möglich ist, kann das Modul auf einem anderen Computer heruntergeladen und anschließend übertragen werden.

### Schritt 1: Modul herunterladen

1. Die [PowerShell-Gallery-Seite von ExchangeOnlineManagement](https://www.powershellgallery.com/packages/ExchangeOnlineManagement) öffnen.
2. Die gewünschte aktuelle stabile Version auswählen.
3. Unter **Installation Options** den Bereich **Manual Download** auswählen.
4. Über **Download the raw nupkg file** die `.nupkg`-Datei herunterladen.
5. Die heruntergeladene Datei auf den Zielcomputer oder Admin-Server übertragen.

### Schritt 2: NUPKG-Datei entpacken

Die heruntergeladene `.nupkg`-Datei ist ein NuGet-Paket und kann beispielsweise mit **7-Zip** entpackt werden.

### Schritt 3: Modulordner vorbereiten

Die Moduldateien müssen im **Documents-Ordner des Benutzers** abgelegt werden, der das Modul später verwendet.

Für **Windows PowerShell 5.1** lautet der übliche Pfad:

```text
C:\Users\USERNAME\Documents\WindowsPowerShell\Modules
```

`USERNAME` steht für den Windows-Benutzernamen. Falls die Ordner `WindowsPowerShell` und `Modules` noch nicht existieren, müssen sie angelegt werden.

**Hinweis:** Wenn der Documents-Ordner umgeleitet wird, beispielsweise über OneDrive, kann der tatsächliche Modulpfad abweichen. Entscheidend ist, dass der verwendete Pfad in `$env:PSModulePath` enthalten ist.

### Schritt 4: Moduldateien kopieren

Im Ordner `Modules` einen Unterordner mit dem Namen **`ExchangeOnlineManagement`** erstellen und die entpackten Moduldateien direkt hineinkopieren.

Die gewünschte Struktur für eine einzelne Modulversion sieht so aus:

```text
C:\Users\USERNAME\Documents\WindowsPowerShell\Modules\
└── ExchangeOnlineManagement\
    ├── ExchangeOnlineManagement.psd1
    ├── ExchangeOnlineManagement.psm1
    └── ... weitere Moduldateien und Unterordner
```

**Wichtig:**

- Der Modulordner muss **`ExchangeOnlineManagement`** heißen. Dieser Name entspricht dem Modulnamen und der Datei `ExchangeOnlineManagement.psd1`.
- Die Datei `ExchangeOnlineManagement.psd1` und die übrigen Moduldateien müssen bei dieser Ordnerstruktur **direkt im Ordner `ExchangeOnlineManagement`** liegen.
- Es darf keine zusätzliche Ebene wie `ExchangeOnlineManagement.3.x.x` zwischen Modulordner und Moduldateien entstehen.
- Die im Paket enthaltenen Unterordner des Moduls müssen erhalten bleiben.

### Schritt 5: Installation überprüfen

Auf dem Zielcomputer eine neue **Windows-PowerShell-Sitzung** öffnen und prüfen, ob das Modul erkannt wird:

```powershell
Get-Module -ListAvailable -Name ExchangeOnlineManagement
```

Anschließend kann es testweise geladen werden:

```powershell
Import-Module ExchangeOnlineManagement
```

Wenn beide Befehle ohne Fehler ausgeführt werden, ist das Modul grundsätzlich verfügbar.

<br>

## Zusätzliche Hinweise

- Der manuelle Download enthält **nicht automatisch alle benötigten Abhängigkeiten**. Diese müssen auf dem Zielcomputer ebenfalls vorhanden sein.
- Die manuelle Installation ist nicht vollständig gleichwertig mit `Install-Module`, da einige Installationsschritte nicht automatisch durchgeführt werden.
- Diese Anleitung verwendet den benutzerspezifischen Modulpfad von **Windows PowerShell 5.1**. Für **PowerShell 7** ist der übliche Benutzerpfad `Documents\PowerShell\Modules`.
- Für die tatsächliche Verbindung zu Exchange Online wird zusätzlich ein entsprechend berechtigtes Benutzerkonto mit entsprechenden Rechten benötigt.

## Haftungsausschluss

Die Anleitung wird ohne Gewährleistung bereitgestellt. Die Verwendung erfolgt auf eigene Verantwortung. Vor dem produktiven Einsatz sollten die beschriebenen Schritte in einer geeigneten Testumgebung geprüft werden.
