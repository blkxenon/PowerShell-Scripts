<#
.SYNOPSIS
    Durchsucht eine definierte OU nach Sicherheits- und Verteilergruppen mit hinterlegter E-Mail-Adresse.
    Das Skript ermöglicht die Erstellung einer CSV-Übersicht der betroffenen Gruppen sowie die Bereinigung des
    ManagedBy-Eintrags („Verwaltet von“) und der zugehörigen Berechtigung des eingetragenen Benutzers zur Mitgliederverwaltung.

.DESCRIPTION
    Ermittelt mailaktivierte Sicherheits- und Verteilergruppen innerhalb einer OU.
    Exportiert den Ist-Zustand oder entfernt managedBy und eine exakt passende,
    explizite Schreibberechtigung des bisherigen Managers auf das Attribut member.
    Andere oder geerbte Berechtigungen bleiben erhalten.

.PARAMETER Mode
    Export: Erstellt eine CSV der Gruppen mit eingetragenem Manager.
    Zeigt Manager und zugehörige Mitgliedschaftsberechtigung getrennt.
    Gruppen ohne managedBy werden nicht aufgeführt. Keine AD-Änderungen.

    Apply: Erstellt zuerst denselben CSV-Bericht. Bei DryRun=$true bleibt
    es bei der Vorschau. Nur mit DryRun=$false und der ausdrücklichen
    Bestätigung BEREINIGEN werden passende Mitgliedschaftsrechte
    entfernt und das managedBy-Feld geleert.

.PARAMETER OrganizationalUnit
    Überschreibt die Ziel-OU (Distinguished Name).

.PARAMETER Recursive
    Überschreibt die rekursive Suche.

.PARAMETER ExcludedGroups
    Überschreibt die ausgeschlossenen Gruppennamen, SAM-Namen oder DNs.

.PARAMETER OutputPath
    Überschreibt den Ausgabeordner.

.PARAMETER DryRun
    Überschreibt den Testlauf für Apply.

.NOTES
    Autor: Daniel H.
    GitHub:  https://github.com/blkxenon
    Version: 0.0.9

    Voraussetzungen:
        Windows PowerShell 5.1, RSAT ActiveDirectory, AD-Schreibrechte.
        Ausführung im Kontext einer beschreibbaren AD-Domäne.

    Changelog:
        07.12.2026 | 0.0.9 | ACL-Dateien mit Gruppennamen; Ausgabeordner relativ zum Skript
        07.12.2026 | 0.0.8 | DACL-Sicherung nur vor einer geplanten Berechtigungsänderung
        07.12.2026 | 0.0.7 | Nur DACL speichern und Entfernung vor dem Leeren von managedBy prüfen
        07.12.2026 | 0.0.6 | Technische Regelanzahl aus CSV entfernt; interne Vorprüfung erhalten
        07.12.2026 | 0.0.5 | CSV nur mit Manager, getrennte Statusfelder für Manager und Mitgliederrecht
        07.12.2026 | 0.0.4 | LDAP-GUID-Bindung statt AD:-Pfad; ACL-Prüfung korrigiert
        07.12.2026 | 0.0.3 | Skript und zugehörige Dateien umbenannt
        07.12.2026 | 0.0.2 | Modi Export und Apply in Skript und README erläutert
        07.12.2026 | 0.0.1 | Erstversion
#>


# ============================================================================
# PARAMETER
# ============================================================================

param(
    # Export: Gruppen und vorhandene Manager-/Mitgliedschaftsrechte nur als CSV auflisten.
    # Apply: Erst CSV sichern, dann bei DryRun=$false und Bestätigung bereinigen.
    # Bei Apply mit DryRun=$true werden keine AD-Änderungen durchgeführt.
    [ValidateSet('Export','Apply')]
    [string]$Mode,

    # Eindeutiger Pfad der Ziel-OU im Active Directory.
    [string]$OrganizationalUnit,

    # Untergeordnete OUs einbeziehen oder ausschließen.
    [switch]$Recursive,

    # Gruppen anhand DN, Name oder SAM-Kontoname ausschließen.
    [string[]]$ExcludedGroups,

    # Ordner für CSV-Sicherung, Ergebnis und Protokoll.
    [string]$OutputPath,

    # Änderungen nur anzeigen oder tatsächlich ausführen.
    [switch]$DryRun
)


# ============================================================================
# KONFIGURATION
# ============================================================================

# Konfigurationsdatei neben dem Skript.
$ConfigPath = Join-Path $PSScriptRoot 'AD-ClearGroupManager.psd1'

if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
    throw "Konfiguration fehlt: $ConfigPath"
}

try {
    # Persönliche Konfiguration sicher als PowerShell-Datendatei laden.
    $Config = Import-PowerShellDataFile -LiteralPath $ConfigPath -ErrorAction Stop
} catch {
    throw "Konfiguration konnte nicht geladen werden: $($_.Exception.Message)"
}

# Explizite Parameter haben Vorrang; die Datei bleibt unverändert.
if ($PSBoundParameters.ContainsKey('Mode')) { $Config.Settings.Mode = $Mode }
if ($PSBoundParameters.ContainsKey('OrganizationalUnit')) { $Config.ActiveDirectory.OrganizationalUnit = $OrganizationalUnit }
if ($PSBoundParameters.ContainsKey('Recursive')) { $Config.ActiveDirectory.Recursive = [bool]$Recursive }
if ($PSBoundParameters.ContainsKey('ExcludedGroups')) { $Config.ActiveDirectory.ExcludedGroups = $ExcludedGroups }
if ($PSBoundParameters.ContainsKey('OutputPath')) { $Config.Settings.OutputPath = $OutputPath }
if ($PSBoundParameters.ContainsKey('DryRun')) { $Config.Settings.DryRun = [bool]$DryRun }

# Fehlende oder ungültige Sicherheitswerte blockieren den Lauf.
if ($Config.Settings -isnot [hashtable] -or $Config.ActiveDirectory -isnot [hashtable]) { throw 'Settings und ActiveDirectory müssen PSD1-Sektionen sein.' }
if ($Config.Settings.Mode -notin @('Export','Apply')) { throw 'Settings.Mode muss Export oder Apply sein.' }
if ($Config.Settings.DryRun -isnot [bool]) { throw 'Settings.DryRun muss ein boolescher Wert sein.' }
if ($Config.ActiveDirectory.Recursive -isnot [bool]) { throw 'ActiveDirectory.Recursive muss ein boolescher Wert sein.' }
if ($Config.ActiveDirectory.ExcludedGroups -isnot [array]) { throw 'ActiveDirectory.ExcludedGroups muss ein Array sein.' }
if ($Config.Settings.OutputPath -isnot [string] -or [string]::IsNullOrWhiteSpace($Config.Settings.OutputPath)) {
    throw 'Settings.OutputPath muss ein nicht leerer Dateisystempfad sein.'
}

# Relative Ausgabeordner beziehen sich auf die PS1, nicht auf den Aufrufordner.
if ($Config.Settings.OutputPath -notmatch '^(?:[A-Za-z]:[\\/]|[\\/]{2}[^\\/]+[\\/][^\\/]+)') {
    if ([System.IO.Path]::IsPathRooted($Config.Settings.OutputPath) -or $Config.Settings.OutputPath.Contains(':')) {
        throw 'Settings.OutputPath muss ein relativer Ordner oder ein vollständiger Laufwerks- oder UNC-Pfad sein.'
    }
    $Config.Settings.OutputPath = Join-Path -Path $PSScriptRoot -ChildPath $Config.Settings.OutputPath -ErrorAction Stop
}
if ($Config.ActiveDirectory.OrganizationalUnit -notmatch '^OU=.+,DC=.+') { throw 'Eine gültige Ziel-OU als DN ist erforderlich.' }
if ($Config.ActiveDirectory.OrganizationalUnit -match 'example|invalid') { throw 'Bitte den Beispielwert für die Ziel-OU ersetzen.' }


# ============================================================================
# FUNKTIONEN
# ============================================================================

function Get-ManagerMemberRule {
    param(
        # Gruppe mit gesetztem managedBy und eindeutiger Objekt-GUID.
        [Parameter(Mandatory)]$Group,
        # GUID des AD-Attributs member.
        [Parameter(Mandatory)][guid]$MemberGuid,
        # Domänencontroller für AD-Abfragen und LDAP-Bindung.
        [Parameter(Mandatory)][string]$Server
    )

    # SID des eingetragenen Managers ermitteln.
    $Manager = Get-ADObject -Identity $Group.ManagedBy -Server $Server -Properties objectSid -ErrorAction Stop
    if (-not $Manager.objectSid) { throw 'Manager besitzt keine auflösbare SID.' }
    $ManagerSid = New-Object System.Security.Principal.SecurityIdentifier($Manager.objectSid.Value)

    # Über die Objekt-GUID binden: unabhängig von Sonderzeichen im Gruppennamen.
    # Die Bindung wird im aufrufenden Block immer wieder geschlossen.
    $Entry = [System.DirectoryServices.DirectoryEntry]::new("LDAP://${Server}/<GUID=$($Group.ObjectGUID)>")
    try {
        # Durch Lesen des Objekts wird die LDAP-Bindung geprüft.
        # Nur die Zugriffsregeln lesen; Besitzer, Gruppe und Überwachung bleiben außen vor.
        $null = $Entry.psbase.NativeObject
        # .NET-Optionen direkt abrufen, ohne den PowerShell-ADSI-Adapter.
        $Options = $Entry.psbase.Options
        if ($null -eq $Options) { throw 'LDAP-Bindung liefert keine DirectoryEntry-Optionen.' }
        $Options.SecurityMasks = [System.DirectoryServices.SecurityMasks]::Dacl
        # Zugriffsregeln der Gruppe (DACL).
        $Acl = $Entry.psbase.ObjectSecurity
        $Rules = @($Acl.GetAccessRules($true, $false, [System.Security.Principal.SecurityIdentifier]) | Where-Object {
            $_.IdentityReference.Value -eq $ManagerSid.Value -and
            $_.AccessControlType -eq [System.Security.AccessControl.AccessControlType]::Allow -and
            -not $_.IsInherited -and
            $_.ObjectType -eq $MemberGuid -and
            $_.ActiveDirectoryRights -eq [System.DirectoryServices.ActiveDirectoryRights]::WriteProperty -and
            $_.InheritanceType -eq [System.DirectoryServices.ActiveDirectorySecurityInheritance]::None
        })
        return [pscustomobject]@{ Acl = $Acl; Rules = $Rules; ManagerSid = $ManagerSid.Value }
    } finally {
        $Entry.psbase.Dispose()
    }
}

function Set-ManagerMemberRules {
    param(
        # Gruppe, deren Berechtigungen geändert werden sollen.
        [Parameter(Mandatory)]$Group,
        # Vorher geprüfte und zu entfernende Einzelberechtigungen.
        [Parameter(Mandatory)]$Info,
        # Derselbe Domänencontroller wie bei der Vorprüfung.
        [Parameter(Mandatory)][string]$Server
    )

    # Neue Bindung nur für die tatsächliche Änderung herstellen.
    $Entry = [System.DirectoryServices.DirectoryEntry]::new("LDAP://${Server}/<GUID=$($Group.ObjectGUID)>")
    try {
        # Nur die Zugriffsregeln lesen; Besitzer, Gruppe und Überwachung bleiben außen vor.
        $null = $Entry.psbase.NativeObject
        # .NET-Optionen direkt abrufen, ohne den PowerShell-ADSI-Adapter.
        $Options = $Entry.psbase.Options
        if ($null -eq $Options) { throw 'LDAP-Bindung liefert keine DirectoryEntry-Optionen.' }
        $Options.SecurityMasks = [System.DirectoryServices.SecurityMasks]::Dacl
        # Zugriffsregeln der Gruppe (DACL).
        $Acl = $Entry.psbase.ObjectSecurity
        # Nur auf Basis der unmittelbar zuvor gesicherten DACL schreiben.
        if ($Acl.GetSecurityDescriptorSddlForm([System.Security.AccessControl.AccessControlSections]::Access) -cne
            $Info.Acl.GetSecurityDescriptorSddlForm([System.Security.AccessControl.AccessControlSections]::Access)) {
            throw 'Die DACL wurde seit der Sicherung geändert. Keine Bereinigung.'
        }
        foreach ($Rule in $Info.Rules) {
            # Die exakte Regel muss im aktuellen Zustand weiterhin vorhanden sein.
            $Found = @($Acl.GetAccessRules($true, $false, [System.Security.Principal.SecurityIdentifier]) | Where-Object {
                $_.IdentityReference.Value -eq $Rule.IdentityReference.Value -and
                $_.ActiveDirectoryRights -eq $Rule.ActiveDirectoryRights -and
                $_.ObjectType -eq $Rule.ObjectType -and
                $_.InheritanceType -eq $Rule.InheritanceType -and
                $_.AccessControlType -eq $Rule.AccessControlType -and
                -not $_.IsInherited
            })
            if ($Found.Count -ne 1) { throw 'ACL hat sich geändert; keine Bereinigung.' }
            $Acl.RemoveAccessRuleSpecific($Found[0])
        }
        $Entry.psbase.ObjectSecurity = $Acl
        $Entry.psbase.CommitChanges()
    } finally {
        $Entry.psbase.Dispose()
    }
}

function Write-Report {
    param(
        # Berichtsdaten für den CSV-Export.
        [Parameter(Mandatory)][object[]]$Rows,
        # Zielpfad der CSV-Datei.
        [Parameter(Mandatory)][string]$Path
    )
    $Rows | Export-Csv -LiteralPath $Path -NoTypeInformation -Delimiter ';' -Encoding UTF8 -ErrorAction Stop
}


# ============================================================================
# GRUPPEN ERMITTELN UND SICHERN
# ============================================================================

try {
    Import-Module ActiveDirectory -ErrorAction Stop
    # Schema-GUID nicht hart codieren, sondern aus der aktuellen AD-Gesamtstruktur lesen.
    # Einen beschreibbaren DC für alle AD- und LDAP-Operationen ermitteln.
    $DcInfo = Get-ADDomainController -Discover -Writable -ErrorAction Stop
    # HostName kann als Sammlung zurückgegeben werden. Nur den einzelnen Wert verwenden.
    $DcHostName = $DcInfo.HostName
    if ($DcHostName -is [string]) {
        $Dc = $DcHostName
    } elseif ($null -ne $DcHostName -and $DcHostName.Count -gt 0) {
        $Dc = [string]$DcHostName[0]
    } else {
        throw 'Es wurde kein Hostname für den Domänencontroller ermittelt.'
    }
    if ([string]::IsNullOrWhiteSpace($Dc)) { throw 'Der Hostname des Domänencontrollers ist leer.' }

    # Schema auf demselben DC abfragen.
    $RootDse = Get-ADRootDSE -Server $Dc -ErrorAction Stop
    $MemberSchema = Get-ADObject -Server $Dc -SearchBase $RootDse.SchemaNamingContext -LDAPFilter '(lDAPDisplayName=member)' -Properties schemaIDGUID -ErrorAction Stop
    $MemberGuid = New-Object guid (,$MemberSchema.schemaIDGUID)
    $Scope = if ($Config.ActiveDirectory.Recursive) { 'Subtree' } else { 'OneLevel' }
    # Nur Gruppen mit mindestens einer SMTP-Adresse berücksichtigen.
    $Groups = @(Get-ADGroup -Server $Dc -LDAPFilter '(&(objectCategory=group)(mail=*))' -SearchBase $Config.ActiveDirectory.OrganizationalUnit -SearchScope $Scope -Properties mail,managedBy,groupCategory,distinguishedName,sAMAccountName -ErrorAction Stop | Sort-Object DistinguishedName)
    $Exclusions = @($Config.ActiveDirectory.ExcludedGroups | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $Targets = @($Groups | Where-Object {
        $G = $_
        -not @($Exclusions | Where-Object { $_ -ieq $G.Name -or $_ -ieq $G.SamAccountName -or $_ -ieq $G.DistinguishedName }).Count
    })
    New-Item -Path $Config.Settings.OutputPath -ItemType Directory -Force -ErrorAction Stop | Out-Null
    $Stamp = Get-Date -Format 'ddMMyyyy_HHmmss'
    $ReportPath = Join-Path $Config.Settings.OutputPath "ADGroupManagers_$Stamp.csv"
    $Results = New-Object System.Collections.Generic.List[object]
    # Interne Regelanzahl zur Kontrolle vor der Bereinigung; nicht Teil der CSV.
    $RuleCounts = @{}

    foreach ($Group in $Targets) {
        # Gruppen ohne Manager sind für diese Bereinigung nicht betroffen.
        # Ohne managedBy lässt sich kein zugehöriger Manager-Haken zuordnen.
        if (-not $Group.ManagedBy) { continue }

        # Manager und Berechtigung getrennt und verständlich darstellen.
        $ManagerStatus = 'Manager vorhanden'
        $MembershipStatus = 'Prüfung fehlgeschlagen'
        $RuleCount = 0
        $ErrorText = ''
        try {
            $Info = Get-ManagerMemberRule -Group $Group -MemberGuid $MemberGuid -Server $Dc
            $RuleCount = @($Info.Rules).Count
            $RuleCounts[$Group.DistinguishedName] = $RuleCount
            if ($RuleCount -gt 0) {
                $MembershipStatus = 'Berechtigung zum Ändern vorhanden'
            } else {
                $MembershipStatus = 'Keine passende Berechtigung zum Ändern vorhanden'
            }
        } catch {
            # Fehler nicht mit fehlenden Berechtigungen verwechseln.
            $ErrorText = $_.Exception.Message
        }

        $Results.Add([pscustomobject]@{
            Name = $Group.Name
            SamAccountName = $Group.SamAccountName
            Kategorie = $Group.GroupCategory
            Mail = $Group.Mail
            DistinguishedName = $Group.DistinguishedName
            ManagedByVorher = $Group.ManagedBy
            ManagerStatus = $ManagerStatus
            Mitgliedschaftsberechtigung = $MembershipStatus
            Fehler = $ErrorText
        })
    }
    if ($Results.Count -gt 0) {
        Write-Report -Rows @($Results.ToArray()) -Path $ReportPath
    } else {
        # Auch bei leerem Ergebnis eine CSV mit Spaltenüberschriften erstellen.
        '"Name";"SamAccountName";"Kategorie";"Mail";"DistinguishedName";"ManagedByVorher";"ManagerStatus";"Mitgliedschaftsberechtigung";"Fehler"' |
            Set-Content -LiteralPath $ReportPath -Encoding UTF8 -ErrorAction Stop
    }
    Write-Host "Bericht: $ReportPath | Gruppen mit Manager: $($Results.Count)" -ForegroundColor Cyan
} catch {
    throw "Vorprüfung oder CSV-Sicherung fehlgeschlagen; keine Änderungen: $($_.Exception.Message)"
}

if ($Config.Settings.Mode -eq 'Export') { return }

# Ohne betroffene Gruppen ist keine Bestätigung oder Änderung erforderlich.
if ($Results.Count -eq 0) { Write-Host 'Keine Gruppen mit Manager gefunden.' -ForegroundColor Cyan; return }


# ============================================================================
# BEREINIGUNG
# ============================================================================

if ($Config.Settings.DryRun) {
    Write-Host 'DRYRUN: Es werden keine AD-Werte oder Berechtigungen geändert.' -ForegroundColor Yellow
    return
}

# Bestätigung ist zusätzlich zum ausgeschalteten DryRun erforderlich.
$Confirmation = Read-Host "Für $($Results.Count) Gruppen mit Manager die Bereinigung freigeben? Tippe BEREINIGEN"
if ($Confirmation -cne 'BEREINIGEN') { Write-Warning 'Abgebrochen; keine Änderungen.'; return }

# CSV enthält den Zustand vor dem Lauf; bei Änderungen zusätzlich die ACL sichern.
$LogPath = Join-Path $Config.Settings.OutputPath "ADGroupManagers_Ergebnis_$Stamp.csv"
$ChangeResults = New-Object System.Collections.Generic.List[object]
foreach ($Group in $Targets) {
    if (-not $Group.ManagedBy) { continue }
    $Row = @($Results | Where-Object DistinguishedName -EQ $Group.DistinguishedName)[0]
    if ($null -eq $Row -or $Row.Fehler) {
        $ChangeResults.Add([pscustomobject]@{
            Name = $Group.Name
            DistinguishedName = $Group.DistinguishedName
            Ergebnis = 'Übersprungen'
            Fehler = if ($null -eq $Row) { 'Keine Vorprüfung vorhanden.' } else { $Row.Fehler }
        })
        continue
    }
    try {
        # Verhindert Änderungen, wenn sich der Manager seit der Vorprüfung geändert hat.
        $Current = Get-ADGroup -Identity $Group.ObjectGUID -Server $Dc -Properties managedBy -ErrorAction Stop
        if ($Current.ManagedBy -ne $Group.ManagedBy) { throw 'managedBy wurde seit der Vorprüfung verändert.' }
        $Info = Get-ManagerMemberRule -Group $Group -MemberGuid $MemberGuid -Server $Dc
        if (@($Info.Rules).Count -ne $RuleCounts[$Group.DistinguishedName]) { throw 'Passende ACL-Regeln wurden seit der Vorprüfung verändert.' }

        # Nur sichern, wenn eine passende Berechtigung entfernt werden soll.
        if (@($Info.Rules).Count -gt 0) {
            # Die bisherige DACL als Referenz für eine manuelle Wiederherstellung sichern.
            # Den AD-Gruppennamen für Windows-Dateinamen bereinigen.
            $SafeGroupName = ([string]$Group.Name -replace '[<>:"/\\|?*\x00-\x1F]', '_').Trim().TrimEnd('.')
            if ([string]::IsNullOrWhiteSpace($SafeGroupName)) { $SafeGroupName = 'Gruppe' }
            if ($SafeGroupName.Length -gt 64) {
                $SafeGroupName = $SafeGroupName.Substring(0, 64)
                if ([char]::IsHighSurrogate($SafeGroupName[63])) {
                    $SafeGroupName = $SafeGroupName.Substring(0, 63)
                }
            }

            # Die Objekt-GUID unterscheidet gleichnamige Gruppen und bereinigte Namen.
            $BackupName = 'ACL_{0}_{1}_{2}.txt' -f $SafeGroupName, $Group.ObjectGUID, $Stamp
            # Vollständiger Pfad zur DACL-Sicherung.
            $BackupPath = Join-Path $Config.Settings.OutputPath $BackupName
            $Info.Acl.GetSecurityDescriptorSddlForm([System.Security.AccessControl.AccessControlSections]::Access) | Out-File -LiteralPath $BackupPath -Encoding UTF8 -NoClobber -ErrorAction Stop

            # Bei fehlgeschlagener Sicherung wird diese Änderung nicht ausgeführt.
            Set-ManagerMemberRules -Group $Group -Info $Info -Server $Dc
        }

        # Frisch lesen und vor dem Leeren prüfen, ob der Manager unverändert ist.
        $BeforeClear = Get-ADGroup -Identity $Group.ObjectGUID -Server $Dc -Properties managedBy -ErrorAction Stop
        if ($BeforeClear.ManagedBy -ne $Group.ManagedBy) {
            throw 'Der Manager wurde während der Bereinigung geändert. managedBy wurde nicht geleert.'
        }

        # Auch ohne Schreibbedarf erneut prüfen, ob keine passende Regel mehr vorhanden ist.
        $Verified = Get-ManagerMemberRule -Group $BeforeClear -MemberGuid $MemberGuid -Server $Dc
        if (@($Verified.Rules).Count -ne 0) {
            throw 'Nachkontrolle: Die passende Mitgliedschaftsberechtigung ist weiterhin vorhanden. managedBy wurde nicht geleert.'
        }

        # Erst nach bestätigter Nachkontrolle den Manager entfernen.
        Set-ADGroup -Identity $Group.ObjectGUID -Server $Dc -Clear managedBy -ErrorAction Stop
        $After = Get-ADGroup -Identity $Group.ObjectGUID -Server $Dc -Properties managedBy -ErrorAction Stop
        if ($After.ManagedBy) { throw 'Nachkontrolle: managedBy ist weiterhin gesetzt.' }
        $ResultStatus = 'SUCCESS'
        $ErrorText = ''
        Write-Host "Bereinigt: $($Group.Name)" -ForegroundColor Green
    } catch {
        $ResultStatus = 'ERROR'
        $ErrorText = $_.Exception.Message
        Write-Warning "Fehler bei $($Group.Name): $ErrorText"
    }
    $ChangeResults.Add([pscustomobject]@{ Name = $Group.Name; DistinguishedName = $Group.DistinguishedName; Ergebnis = $ResultStatus; Fehler = $ErrorText })
}
Write-Report -Rows @($ChangeResults.ToArray()) -Path $LogPath
Write-Host "Ergebnis: $LogPath" -ForegroundColor Cyan
