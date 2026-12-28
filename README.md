# Memory Pulse 1.4

Die App läuft direkt aus diesem Ordner. Für die spätere Installation nur Memory Pulse.app nach /Applications verschieben, während die App beendet ist.

## Bedienung

Klick auf die Menüleistenanzeige öffnet die Details. Das Zahnrad öffnet die Einstellungen im selben Fenster. Änderungen wirken sofort, Done oder Fertig führt zurück. Die Pinnadel hält die Ansicht offen, das Kurvensymbol öffnet die Aktivitätsanzeige. Ein weiterer Klick auf den Menüleisteneintrag schließt auch eine angeheftete Ansicht.

Standard sind Englisch, zwei Sekunden und RAM, Swap und Auslagerungsrate. Ohne Häkchen bleibt nur der farbige Punkt. Die Grafik zeigt standardmäßig die letzten zwei Minuten. Die Raten beruhen auf den Änderungen der macOS-Seitenzähler und geben keine physisch auf die SSD geschriebenen Bytes an. Die folgenden Formeln beschreiben die abgeleiteten Werte.

## Einstellungen in Version 1.4

- **Allgemein** bietet 2, 5, 15 oder 30 Minuten Verlauf. Der Wechsel nutzt bereits erfasste Messwerte. Beim Aufwachen beginnt die Grafik neu. Das aktive Intervall beträgt 1, 2 oder 5 Sekunden. Bei geschlossenem Fenster, normalem Druck und 30 Sekunden ohne Swap-Ein- oder -Auslagerung schaltet die adaptive Messung auf 8 Sekunden. Bei Aktivität oder erhöhtem Druck kehrt die App beim nächsten Messpunkt zum gewählten Intervall zurück. Kurze Druckspitzen können zwischen Messungen liegen. Der Timer hat 10 Prozent Toleranz.
- **Menüleiste** erlaubt freie Reihenfolge mit den Pfeiltasten neben jeder Zeile, kompakte Beschriftung und optionale Einheiten. R steht für RAM, A für App-Speicher, W für Wired, C für komprimierten Speicher, F für Dateicache und S für Swap. Ohne Auswahl bleibt der Druckpunkt. Bei einem Alarm erscheint zusätzlich ein Warnsymbol.
- **Swap** zeigt seit Start oder dem letzten Statistik-Reset ein- und ausgelagerte Daten, die höchste gemessene Auslagerungsrate eines Intervalls und das zeitgewichtete Mittel der letzten 60 Sekunden. Die Summen beruhen auf Kernelzählern und bleiben über den Ruhezustand hinweg erhalten. Die Raten beginnen nach Messpausen neu. „Statistik neu“ setzt nur die Anzeige zurück und leert keinen Swap.
- **Warnung** ist standardmäßig aktiv. Über die letzten 60 Sekunden muss das Mittel mindestens 10 MB/s betragen, wählbar sind 5, 10, 25 oder 50 MB/s. In mindestens 30 Sekunden des Fensters muss die Intervallrate mindestens die halbe Grenze erreichen. Das Symbol verschwindet bei weniger als der halben Grenze im Mittel oder weniger als 15 aktiven Sekunden. Nach geänderter Grenze beginnt eine neue Messminute. Die Grenzwerte sind einstellbare Hinweise und keine Hardwaregrenzwerte.
- **macOS-Mitteilungen** sind optional. Erst beim Einschalten wird die Berechtigung erfragt. Pro Warnphase wird höchstens eine lokale Mitteilung angefordert, mit mindestens fünf Minuten Abstand bis zur nächsten. Bei verweigerter Berechtigung in den macOS-Systemeinstellungen unter Mitteilungen nachsehen. Keine Messwerte werden an einen externen Dienst gesendet.
- **Info** zeigt über das i-Symbol Version und Build aus dem App-Paket. Die Kennung local.neil.Speicherblick bleibt für die vorhandenen Einstellungen erhalten.

## Entfernen

App über Quit oder Beenden schließen. Für die gespeicherten Einstellungen im Terminal `defaults delete local.neil.Speicherblick` ausführen. Die Einstellungen gelten für alle Kopien dieser App. Falls noch nichts gespeichert wurde, kann die Domain fehlen. App in den Papierkorb legen. Den optionalen macOS-Grafikcache mit `open "$(getconf DARWIN_USER_CACHE_DIR)"` im Finder suchen und dort nur den Unterordner local.neil.Speicherblick entfernen. Es werden weder Anmeldeobjekte noch Dienste installiert. Messwerte bleiben im RAM.

## Entwicklung

Im Projektordner bei geschlossener App mit `bash build.sh` neu bauen. Benötigt die Swift-Toolchain von Apple. Ohne SWIFT_CACHE verwendet der Build den temporären Ordner $TMPDIR/MemoryPulseBuild. Die App ist lokal ad hoc signiert.

`"Memory Pulse.app/Contents/MacOS/Memory Pulse" --test` prüft die Messwerte. Mit `--preview` werden die Bedienelemente getestet und PNG-Vorschauen ins aktuelle Verzeichnis geschrieben.

## Messwerte ab Version 1.2

Alle Seitenzahlen stammen aus host_statistics64 (HOST_VM_INFO64) und werden mit der Seitengröße multipliziert. App Memory ist die Differenz aus internal_page_count und purgeable_count. Memory Used ist die Summe aus App Memory, wire_count und compressor_page_count in Bytes. Cached Files umfasst external_page_count und purgeable_count. Unplausible negative Differenzen werden als fehlender Wert dargestellt. Swap Used stammt aus vm.swapusage, die Druckstufe aus kern.memorystatus_vm_pressure_level. Die Höhe der durchgehenden Fläche zeigt drei Stufen, keinen kontinuierlichen Prozentwert. Die Raten sind logische Speicherseiten pro tatsächlich verstrichener Zeit, umgerechnet in MB/s.

Die Größen verwenden binäre Einheiten (1 GB entspricht hier 1024³ Bytes). Werte im Menü sind stärker gerundet als im Detailfenster. Apple garantiert keine Identität der abgeleiteten Größen mit der Aktivitätsanzeige. Menüleistenkürzel W und Comp bzw. Komp stehen für Wired und komprimierten Speicher. Der Pfeil nach oben zeigt Swap-out und der nach unten Swap-in. Wenn die Menüleiste zu voll wird, einzelne Werte abwählen.

Die neuen Auswahlfelder sind optional. Einstellungen der Version 1.1 bleiben lesbar.

## Entwicklung mit Git

Siehe [Arbeitsablauf für lokale Modelle](WORKFLOW.md) und [Projektregeln](AGENTS.md).
