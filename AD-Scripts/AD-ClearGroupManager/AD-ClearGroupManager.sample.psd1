@{
    Settings = @{
        # Mode = Export: Nur CSV-Bericht erstellen, keine AD-Änderungen.
        # Mode = Apply: Bericht erstellen und managedBy sowie exakt passende
        #
        # Mitgliedschaftsberechtigung bereinigen, sofern DryRun = $false
        # und die Sicherheitsabfrage mit BEREINIGEN bestätigt wurde.
        Mode = 'Export'

        # Ausgabeordner für Sicherungen und Berichte. Relative Pfade gelten ab dem Skriptordner.
        OutputPath = 'Output'

        # Standardmäßig alle Änderungen nur simulieren.
        DryRun = $true
    }

    ActiveDirectory = @{
        # Ziel-OU als eindeutiger AD-Pfad (vor Ausführung anpassen).
        OrganizationalUnit = 'OU=Example,DC=example,DC=invalid'

        # Untergeordnete OUs ebenfalls durchsuchen.
        Recursive = $false

        # Ausnahmen: exakte Namen, SAM-Kontonamen oder Distinguished Names.
        ExcludedGroups = @('Beispiel-Ausnahmegruppe')
    }
}
