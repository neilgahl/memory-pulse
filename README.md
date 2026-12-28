# Memory Pulse 1.5.1

Memory Pulse zeigt RAM-Belegung, Speicherdruck und Swap-Aktivität in der macOS-Menüleiste. Ein Klick öffnet den Verlauf und die einzelnen Speicherwerte. Die App speichert Messwerte nur im Arbeitsspeicher und sendet keine Telemetrie.

## Neu in 1.5.1

- **Bereinigung:** Das Info-Panel zeigt keine Bundle-ID mehr, die Bundle-ID ist neutral (`local.memory-pulse`), und der Maintainer-Name wurde aus den Projektdateien entfernt.

## Neu in 1.5

- **RAM belegt** berücksichtigt jetzt auch löschbare Seiten. Die Berechnung orientiert sich an der Aktivitätsanzeige unter macOS 26.6.
- **Speicherdruck** zeigt Schwankungen auch dann, wenn die Farbe gleich bleibt. Die Höhe folgt einem eigenen Systemwert. Die Farbe zeigt weiterhin die Druckstufe von macOS.
- **Adaptives Messintervall** hat einen neuen Hilfetext. Halte den Mauszeiger über das Ausrufezeichen neben der Option, um zu erfahren, wann die App seltener misst.

## Bauen und starten

Du brauchst die Swift-Toolchain von Apple. Beende eine eventuell laufende Kopie von Memory Pulse und führe im Projektordner diese Befehle aus.

```bash
bash build.sh
open "Memory Pulse.app"
```

Die lokal gebaute App ist ad hoc signiert und läuft direkt aus dem Projektordner. Für eine dauerhafte Installation kannst du die beendete App nach `/Applications` verschieben. Alle Kopien teilen sich dieselben Einstellungen.

## Erste Schritte

Beim ersten Start zeigt die Menüleiste den belegten RAM, den belegten Swap und die Auslagerungsrate. Die Oberfläche startet auf Englisch. Über das Zahnrad und **General → Language → Deutsch** wechselst du die Sprache. Änderungen wirken sofort.

- Die **Pinnadel** hält das Detailfenster offen. Ein erneuter Klick auf die Menüleistenanzeige schließt es auch im angehefteten Zustand.
- Das **Kurvensymbol** öffnet die Aktivitätsanzeige. Über das **i** findest du Version und Build.
- Unter **Menüleiste** wählst du die Werte aus, änderst mit den Pfeiltasten ihre Reihenfolge und schaltest Einheiten oder Kurzbezeichnungen ein. Ohne Auswahl bleibt der farbige Punkt sichtbar. Bei einer Warnung kommt ein Symbol hinzu.

Im kompakten Modus steht **R** für RAM, **A** für App-Speicher, **W** für Wired, **C** für komprimierten Speicher, **F** für Dateicache und **S** für Swap. **↑** zeigt Auslagerungen, **↓** Einlagerungen.

## Verlauf und Messintervall

<img src="Images/Settings.png" width="338" alt="Allgemeine Einstellungen mit Sprachwahl, Messintervall, Verlauf und Hilfe zum adaptiven Messintervall">

Unter **Allgemein** wählst du zwischen 1, 2 und 5 Sekunden pro Messung. Der Verlauf umfasst 2, 5, 15 oder 30 Minuten. Voreingestellt sind 2 Sekunden und 2 Minuten. Beim Wechsel des Zeitfensters bleiben bisherige Messungen verfügbar. Nach dem Aufwachen beginnt die Grafik neu.

Das **adaptive Messintervall** ist voreingestellt. Bei geschlossenem Fenster misst die App alle 8 Sekunden, sobald der Speicherdruck 30 Sekunden lang normal war und keine Ein- oder Auslagerungen auftraten. Beim Öffnen des Fensters oder sobald die App Swap-Aktivität oder erhöhten Druck erkennt, gilt wieder dein gewähltes Intervall.

Der Timer erlaubt 10 % zeitliche Toleranz. Kurze Spitzen zwischen zwei Messungen können unentdeckt bleiben. Fallen mehrere Messungen auf denselben Bildpunkt, zeigt der Graph die höchste mit ihrer zugehörigen Farbe.

## Messwerte verstehen

### Warum kann der Graph bei grüner Ampel steigen?

macOS liefert zwei getrennte Werte. Die **Farbe** folgt der Druckstufe aus `kern.memorystatus_vm_pressure_level`. Grün bedeutet normal, Gelb erhöht, Rot kritisch und Grau unbekannt. Die **Höhe** zeigt den Graphenwert von 0 bis 100. Er ergibt sich aus 100 abzüglich des von `memorystatus_get_level` gelieferten Werts.

Der Graphenwert beschreibt weder den prozentual belegten RAM noch eine Gefahrenwahrscheinlichkeit. Für den Anteil des belegten Speichers wähle **RAM belegt (%)**. Ist die private Systemschnittstelle für den Graphenwert nicht verfügbar oder liefert sie einen Fehler, erscheint ein Strich und die Kurve bleibt an dieser Stelle leer. Die Ampel funktioniert unabhängig davon.

### Warum ergeben RAM und Cache zusammen manchmal mehr als den physischen Speicher?

Löschbare Seiten zählen sowohl zum belegten RAM als auch zum Cache. Die Kategorien überschneiden sich. Auch App-Speicher, Wired und komprimierter Speicher müssen sich nicht zum belegten RAM addieren.

Memory Pulse liest die Seitenzähler gemeinsam mit `host_statistics64` und rechnet sie mit der Seitengröße des Systems in Bytes um.

| Anzeige | Berechnung in Speicherseiten |
| --- | --- |
| RAM belegt | Physische Seiten − (`free_count` − `speculative_count`) − `external_page_count` |
| Cache | `external_page_count` + `purgeable_count` |
| App-Speicher | `internal_page_count` − `purgeable_count` |
| Reserviert (Wired) | `wire_count` |
| Komprimiert | `compressor_page_count` |

Ungültige Werte erscheinen als Strich. Die App verwendet binäre Einheiten (1 GB = 1024³ Bytes). Die Menüleiste rundet GB auf eine Nachkommastelle, die Detailansicht auf zwei. Unterschiedliche Messzeitpunkte, Rundung und macOS-Versionen können zu Abweichungen von der Aktivitätsanzeige führen.

## Swap und Warnungen

**Swap belegt** stammt aus `vm.swapusage`. Die Raten in MB/s beruhen auf den ein- und ausgelagerten Speicherseiten pro tatsächlich verstrichener Zeit. Daraus lässt sich die physisch auf die SSD geschriebene Datenmenge nicht ablesen.

Unter **Swap** findest du die Summen seit dem Start oder dem letzten Zurücksetzen, die höchste gemessene Auslagerungsrate eines Intervalls und das zeitgewichtete Mittel der letzten 60 Sekunden. Über den Ruhezustand hinweg bleiben die Summen erhalten. Die Raten beginnen nach Messpausen neu. **Statistik neu** setzt die Anzeige zurück und lässt den Swap des Systems unverändert.

Die Warnung ist standardmäßig aktiv. Du kannst 5, 10, 25 oder 50 MB/s als Schwelle wählen. Bei der Voreinstellung von **10 MB/s** gelten folgende Regeln.

- Die Warnung erscheint, wenn das Mittel der letzten 60 Sekunden mindestens 10 MB/s beträgt und die Rate während mindestens 30 Sekunden bei 5 MB/s oder höher lag.
- Sie verschwindet, sobald das Mittel unter 5 MB/s fällt oder die Rate während weniger als 15 Sekunden mindestens 5 MB/s erreichte.

Die halbe Schwelle passt sich deiner Auswahl an. Nach einer Änderung beginnt eine neue Messminute. Die Schwellen sind Hinweise zur Swap-Aktivität und keine Hardwaregrenzwerte.

**macOS-Mitteilungen** sind optional. Erst beim Einschalten fragt die App nach der Berechtigung. Pro Warnphase fordert sie höchstens eine lokale Mitteilung an, mit mindestens fünf Minuten Abstand zur nächsten. Du kannst die Berechtigung in den macOS-Systemeinstellungen unter **Mitteilungen** ändern.

## Entfernen

Beende die App und lege sie in den Papierkorb. Memory Pulse installiert keine Dienste oder Anmeldeobjekte. Wenn du zusätzlich die Einstellungen aller Kopien löschen möchtest, führe `defaults delete local.memory-pulse` aus. Falls noch keine Einstellungen gespeichert wurden, kann die Domain fehlen.

## Entwicklung

`bash check.sh` baut die App, prüft die Messwerte und testet die englische und deutsche Oberfläche. Der letzte Ausgabeschritt nennt den temporären Ordner mit den PNG-Vorschauen. Für einzelne Prüfungen unterstützt das Programm in `Memory Pulse.app/Contents/MacOS/Memory Pulse` die Argumente `--test` und `--preview`. Bei direktem Aufruf schreibt `--preview` die Bilder ins aktuelle Verzeichnis.

Der Build verwendet standardmäßig `$TMPDIR/MemoryPulseBuild`. Mit `SWIFT_CACHE` kannst du einen anderen Ordner festlegen. Vor einer App-Store-Veröffentlichung muss die Nutzung der privaten Schnittstelle `memorystatus_get_level` geprüft werden.

Weitere Hinweise findest du im [Arbeitsablauf für lokale Modelle](WORKFLOW.md) und in den [Projektregeln](AGENTS.md).
