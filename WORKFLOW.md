# Mit dem lokalen Modell an Memory Pulse arbeiten

## Der erste Auftrag

Öffne in DeepSeek Harness den Git-Projektordner im Codex Workspace. Die ältere Kopie in dsh work ist unabhängig. Wenn das Modell den Ordner nicht lesen darf, nutze dafür einen eigenen Worktree im freigegebenen Bereich. Starte für jede Idee einen neuen Chat. Verwende beispielsweise diesen Prompt.

> Lies AGENTS.md und WORKFLOW.md. Lege für diese Änderung einen eigenen Branch in einem separaten Worktree ab aktuellem main an. Zeige mir in der Menüleiste optional die Spitze der letzten Minute. Teste beide Sprachen, committe nur die relevanten Dateien und öffne einen Draft Pull Request. Pushe nur den eigenen Branch. Lass main und die installierte App unverändert. Gib mir den Link und eine Testanleitung. Kein Merge.

Falls du keine Veröffentlichung willst, ersetze den GitHub-Teil durch „Nur lokal committen. Kein Push oder Pull Request.“ Prüfe vor dem Start, dass das Modell Datei- und Terminalzugriff im richtigen Projekt hat. LM Studio liefert das Modell. Die zugelassenen Werkzeuge des Hosts führen Git-Befehle aus.

## Begriffe

Git speichert den Verlauf lokal. GitHub hält die hochgeladene Kopie und die Reviews. Ein Repository umfasst Dateien und Verlauf. Ein Commit ist ein gespeicherter Stand mit Beschreibung und eindeutiger ID. Ein Tag gibt einem Stand einen Namen, etwa v1.4. Ein Branch hat seine eigene Folge von Änderungen. Ein Worktree ist ein weiterer Ordner für einen Branch im selben Repository. Ein Fork ist ein eigenes Repository auf Basis eines anderen, meist für die Mitarbeit an fremden Projekten. Für dieses Projekt reicht ein Branch.

Ein Issue beschreibt eine Idee oder einen Fehler. Ein Push überträgt lokale Commits. Ein Pull Request (PR) schlägt die Übernahme eines Branches vor. Ein Draft ist ein Entwurf. Merge übernimmt die Änderung. Pull aktualisiert einen lokalen Branch aus GitHub. Ein Revert macht eine bestehende Änderung durch einen neuen Commit rückgängig.

## Beispiel für eine getrennte Arbeitskopie

Erst nach Einrichtung von GitHub im Projektordner ausführen. Für jeden Auftrag einen neuen Namen und einen unbenutzten Ordner wählen.

```bash
git status --short --branch
git fetch origin
git worktree add -b feature/swap-peak "../Memory Pulse - Swap Peak" origin/main
cd "../Memory Pulse - Swap Peak"
```

Diesen neuen Ordner in DeepSeek Harness öffnen. So kann das Modell seine eigene App bauen. Die bisherige App vor einem manuellen Test beenden, da beide Kopien dieselben Einstellungen verwenden. Prüfe bei unbekanntem Code vor dem Ausführen auch das Build-Skript.

```bash
bash check.sh
git diff --check
git diff
# Nur tatsächlich geänderte Dateien angeben
git add Sources/Settings.swift
git diff --cached
git commit -m "Add optional one-minute swap peak"
git push -u origin HEAD
gh pr create --draft --base main --web
```

Im Browser Titel und Testanleitung vervollständigen. Alternativ kann das Modell direkt mit gh pr create --draft --base main --title "..." --body "..." einen Entwurf erstellen. Für Nachbesserungen weitere Commits auf denselben Branch pushen. Der offene PR aktualisiert sich.

## Deine Entscheidung

Unter Pull requests → Files changed siehst du die Unterschiede. Gib Feedback im PR oder direkt an das Modell. Bei Ablehnung Close pull request wählen. Zum Übernehmen erst Ready for review, dann bevorzugt Squash and merge und bestätigen. Das fasst den Vorschlag in einem Commit zusammen. Danach im ursprünglichen Projektordner bei sauberem Arbeitsstand git switch main und git pull --ff-only ausführen. Zum Aktualisieren der App neu bauen. Ein Merge ersetzt keine installierte App.

## Zurück zu einem sicheren Stand

Vor einem Merge genügt es, main zu verwenden und den Vorschlag zu schließen. Nach einem Merge die Schaltfläche Revert im zusammengeführten PR verwenden und den neuen Rücknahme-PR prüfen. Bei Konflikten auf einem frischen Branch vom aktuellen main den Squash-Commit mit git revert COMMIT-ID rückgängig machen, testen und einen neuen PR öffnen.

Für eine separate Kopie des ursprünglichen Stands im Projektordner ausführen. Dabei bleiben alle aktuellen Dateien unangetastet.

```bash
git worktree add --detach "../Memory Pulse - v1.4" v1.4
cd "../Memory Pulse - v1.4"
bash build.sh
```

Die lokale Kopie enthält zwei Git-Hooks gegen direkte Commits und Pushes auf main. In neuen Klonen nach Durchsicht mit git config core.hooksPath .githooks aktivieren. Hooks sind ein Schutz vor Versehen. Wer dieselben Rechte wie du besitzt, kann sie umgehen. Für stärkere Trennung gib dem Modell nur lokalen Zugriff und übernimm Push und Merge selbst. Vermeide GitHub-Tokens in Prompts. Eine Shell mit Zugriff auf deine angemeldete GitHub CLI kann unter deinem Konto handeln.
