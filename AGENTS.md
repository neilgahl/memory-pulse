# Memory Pulse – Arbeitsweise für lokale Modelle

- Lies WORKFLOW.md. Prüfe zuerst git status --short --branch und git remote -v. Arbeite nur an der gewünschten Änderung. Lass fremde Änderungen unverändert.
- Arbeite für jeden Vorschlag in einem eigenen Branch ab aktuellem main, bevorzugt in einem eigenen Git-Worktree. Wenn dir ein solcher Branch für den Auftrag bereitgestellt wurde, verwende ihn.
- Niemals auf main committen oder pushen. Kein Merge, kein Force-Push, kein Löschen von Branches oder Tags, kein Zurücksetzen fremder Arbeit. Hooks und Zugriffsrechte nicht umgehen. Keine Änderungen an der installierten App.
- macOS, Swift und AppKit. Bewahre die deutsche und englische Oberfläche. Keine Telemetrie. Keine Zugangsdaten, privaten Messprotokolle oder App-Binaries einchecken. Versionsnummer nur bei einem Releaseauftrag ändern.
- Baue und teste mit bash check.sh. Lies den Diff, prüfe git diff --check und füge nur beabsichtigte Dateien einzeln hinzu. Schreibe kleine, verständliche Commits. Nenne fehlgeschlagene oder ausgelassene Tests.
- Nur wenn für den Auftrag erlaubt, den eigenen Branch hochladen und einen Draft Pull Request gegen main erstellen. Andernfalls lokal bleiben. Link, Prüfschritte, Commit-ID und offene Punkte zurückgeben. Der Maintainer entscheidet über das Zusammenführen.
