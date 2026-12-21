# ToneTrainer · Umsetzungsplan

[Produktkonzept und acht Superpowers](../../docs/product-spec.md) · [Native Grundlage und offene Praxistests](../../openspec/changes/swift-native-audio-foundation/tasks.md)

**Erstes nutzbares Produkt ist eine fünfminütige Hornübung auf dem iPad.** Die Lernenden hören eine Note, spielen, erhalten einen verständlichen Hinweis und prüfen selbst, was sich verändert hat. M1 und M2 bilden dafür den kürzesten Weg. M3 bis M5 folgen nach Auswertung der ersten Erprobung.

## Ausgangslage

Auf dem integrierten Stand `75c82ae` existieren Mikrofonaufnahme, Tonanalyse mit YIN, Instrumentenprofile, ein Diagnoseablauf für einen langen Ton sowie lokale Versuchsdaten. Die [native Integration](../../openspec/changes/swift-native-audio-foundation/tasks.md) dokumentiert 48 Swift-Tests und erfolgreiche Builds für Simulator und Mac. Gerätetests, echte Hornsignale und der begleitete Lerntest sind offen.

Die [Svelte/Tauri-Anwendung](../../frontend/) bleibt eine funktionale Referenz. Wir nutzen ihre Erfahrungen mit Vorspielen, Übungen, Intervallen, MusicXML und Historie. Die neue Produktentwicklung findet in [native/](../../native/README.md) statt. Die folgenden Meilensteine sind geplant. Keiner gilt durch den vorhandenen Diagnosemodus als abgenommen.

## Reihenfolge und Aufwand

Die Spannen sind erste Schätzungen für eine erfahrene Swift-Entwicklungskraft in Personentagen (PT), einschließlich fokussierter Tests. Die Verfügbarkeit von Instrumenten, Testpersonen und Geräten sowie die vierwöchige Beobachtungszeit kommen hinzu. Nach M1 und dem ersten Lerntest neu schätzen. Es gibt keinen zugesagten Veröffentlichungstermin.

| Meilenstein | Ergebnis für Spielende | Baut auf | Beitrag zu den Superpowers | Aufwand |
| --- | --- | --- | --- | --- |
| [M1](#m1) | Verlässliche Aussage über einen langen Ton | Integrierte Diagnose | S6, korrekte Hornnotation als Grundlage | 6–10 PT |
| [M2](#m2) | Eine vollständige fünfminütige Übung | M1 | S4 Vergleich, S5 Gehör | 8–12 PT |
| [M3](#m3) | Einen schwierigen Übergang heraushören und üben | M2 | S2 freies Spiel, S6 Horntraining, S8 Frage und Antwort | 10–16 PT |
| [M4](#m4) | Eine persönliche, begründete Wiederholung für heute | Vergleichbare Versuche aus M2 und M3 | S1 Fingerabdruck, S7 Gedächtnis | 8–14 PT |
| [M5](#m5) | Aus einer eigenen Passage eine Übung machen und zurückkehren | M3 für Tonfolgen, M4 für Wiedervorlage | S3 Übung aus dem Stück, Ausbau von S2 und S8 | 12–20 PT |

**Bis zum ersten Pilotversuch in M2 planen wir 14–22 PT Entwicklungsarbeit ein.** Schon während M1 die benötigten Geräte, eine Hornlehrkraft und zwei unterschiedliche Lernperspektiven organisieren. Ein früher Versuch mit Papier oder simulierter Anzeige kann die Verständlichkeit klären. Er ersetzt keine Prüfung der Tonerkennung.

## M1

### Dem richtigen Ton vertrauen · Grundlage für S6

**Ergebnis.** Auf einer in F geschriebenen Stimme ändert der Seitenwechsel des Doppelhorns die Zielnote nicht. Ein gleichmäßig zu hoher Ton wird als gleichmäßig und zu hoch beschrieben. Eine Unterbrechung erzeugt keine erfundene Haltedauer.

| Reihenfolge | Arbeitspaket und Einstieg im Code | Nachweis |
| --- | --- | --- |
| 1 · Signal und Haltedauer | In [DiagnosticAudioPipeline](../../native/Packages/ToneTrainerCore/Sources/PracticeEngine/DiagnosticAudioPipeline.swift) und [LongToneSession](../../native/Packages/ToneTrainerCore/Sources/PracticeEngine/LongToneSession.swift) zusammenhängende Messungen prüfen. Übungszeit vor der gedrosselten Anzeige bewerten. | Die Fälle A–E unten über denselben Auswertungspfad ausführen. |
| 2 · Horn und Notation | [InstrumentProfile](../../native/Packages/ToneTrainerCore/Sources/InstrumentProfiles/InstrumentProfile.swift) um die explizite Transposition der Stimme ergänzen. Schlüssel, physisches Horn, Seite, Stimmung und Anzeige getrennt halten. [TargetNoteView](../../native/Apps/ToneTrainerApp/TargetNoteView.swift) für den benötigten Tonvorrat korrigieren. | Für klingend B♭3 bei Stimme in F auf beiden Seiten F4 anzeigen. Zusätzlich B-Stimme, Vorzeichen, Hilfslinie und deutsche B/H-Namen mit einer Lehrkraft prüfen. Bei unklarer Darstellung vorerst den korrekten Notennamen verwenden. |
| 3 · Auswertung | Die Berechnung aus [DiagnosticLongToneModel](../../native/Apps/ToneTrainerApp/DiagnosticLongToneModel.swift) in die vorhandene PracticeEngine verschieben. Einsatz, gehaltenen Abschnitt und Ausklang getrennt betrachten. Nur geeignete Messungen in Tonzentrum und Streuung übernehmen. | Vorlauf, Nebenton und Stille verändern das Tonzentrum des bestätigten Zielabschnitts nicht. Gleiche Messdaten liefern im Test und im App-Ablauf dieselbe Beobachtung. |
| 4 · Gerät und Instrument | Den vorhandenen [Gerätetest](../../openspec/changes/swift-native-audio-foundation/tasks.md) mit einem benannten Build fortführen. Eine Hornlehrkraft prüft die musikalischen Erwartungen. | Freigabe und Ablehnung, Eingangswechsel, Unterbrechung, Hintergrund, Rückkehr und schneller Neustart prüfen. Keine alte Messung zählt zum nächsten Versuch. |

#### Erster Entwicklungsauftrag

Mit einem fehlschlagenden Test in [LongToneSessionTests](../../native/Packages/ToneTrainerCore/Tests/PracticeEngineTests/LongToneSessionTests.swift) beginnen. Zwei bestätigte Messpunkte mit zwei Sekunden Abstand reichen in der bisherigen Logik für einen Abschluss. Fehlende Zeit darf nicht als gespielte Zeit zählen. Danach synthetische Signale über Erkennung, Bestätigung und Übungszustand bis zur gespeicherten Zusammenfassung prüfen. Lücken aus verworfenen Audiopaketen und aus einer langsamen Anzeige getrennt simulieren.

Für die erste Testaufgabe gelten zwei Sekunden und ein **vorläufiger Übungsbereich von ±15 Cent**. Er dient dem reproduzierbaren Test. Die zulässige Zeitlücke aus tatsächlicher Abtastrate und erwartetem Abstand der Analysefenster ableiten. Die musikalische Toleranz mit einer Lehrkraft je Lernziel prüfen. Der Versuch endet auch auf Wunsch des Spielers. Ein offenes Intonationsziel darf die Auswertung nicht blockieren.

| Fall | Eingabe | Erwartung |
| --- | --- | --- |
| A | Zielton über mindestens zwei bestätigte Sekunden | Ziel erreicht, Dauer aus zusammenhängenden Messungen. |
| B | Richtige Note konstant +40 Cent | Note erkannt, stabil und zu hoch. Das Intonationsziel bleibt offen. Der Versuch kann regulär enden. |
| C | Zwei bestätigte Punkte mit zwei Sekunden Datenlücke | Kein durchgehender Halt. Der nächste belegte Abschnitt beginnt neu. |
| D | Falsche Oktave, Übersteuerung oder nur unsichere Messungen | Falsche Oktave und unbrauchbares Signal unterscheiden. Beide zählen nicht als Zielton. |
| E | Messwerte genau an und knapp außerhalb beider Grenzen, danach Wechsel des Versuchs | Grenzen inklusive prüfen. Kein Übertrag von Zeit oder Statistik zwischen Versuchen. |

**Abnahme.** Automatisierte Fälle und [native Prüfung](../scripts/native-verify.sh) bestehen. Auf dem Ziel-iPad in ruhigem und normalem Übungsraum mit B-, F- und Doppelhorn tiefe, mittlere und höhere bequeme Töne samt Einsätzen ausprobieren. Auf iPhone und Mac den unterstützten Ablauf und die jeweiligen Unterbrechungen gegenprüfen. Je Gerät, Eingang und Register tatsächliche Versuche, Oktavverwechslungen, fehlende Erkennung und Fehlbestätigungen getrennt zählen. Wiederholbare Oktavfehler oder fälschlich erfolgreiche Halteversuche sperren den betroffenen Bereich für das Lernfeedback.

Für die Latenz ab Aufnahme bis Analyse die [bestehenden Richtwerte](../../native/Packages/ToneTrainerCore/Sources/PracticeEngine/CaptureAnalysisLatency.swift) von p95 ≤ 100 ms und Maximum ≤ 150 ms für den ganzen Testlauf prüfen. Nach dem Aufwärmen 60 Sekunden messen, Zeit bis zur sichtbaren Rückmeldung getrennt betrachten. Bei Überschreitung die betroffene Gerätekonfiguration untersuchen und Live-Hinweise dort zurückstellen. Aufnahmen nur mit Einwilligung, sämtliche Rohdaten und gerätespezifischen Protokolle lokal belassen.

## M2

### Fünf Minuten, eine hörbare Erkenntnis

**Ergebnis.** Ein Kind und ein erwachsener Wiedereinsteiger können vom Hörbeispiel bis zur eigenen Einschätzung gelangen und wissen, was sie beim nächsten Mal probieren wollen.

1. In SwiftUI eine ruhige Übungsansicht neben dem getrennten Diagnosemodus bauen. Eine bequeme Zielnote wählen, vorspielen, Luft lassen und erst dann zuhören. Vom Notenständer aus testen.
2. Für **S4** Anfangs- und Schlussversuch mit demselben Hörbeispiel und ohne Live-Anzeige vergleichen. Die hörbare Gesamtdauer und die Zeit im Zielbereich getrennt ausweisen. Zwei markierte Verläufe und einen Satz zeigen. Die kürzere Zwischenübung separat führen. Bei unzureichendem Signal die Wiederholung anbieten.
3. Für **S5** vor der Rückmeldung „tiefer / passend / höher / unsicher“ anbieten. Referenz und Tonhöhenhilfe lassen sich zurückholen. Die eigene Einschätzung getrennt vom Messergebnis speichern.
4. Eine Beobachtung in genau eine Folgeaktion übersetzen. Stopp, Überspringen, Ablehnung der Mikrofonfreigabe und Neustart ohne Datenverlust oder erfundene Bewertung prüfen. Die Übung funktioniert offline ohne Konto.

**Abnahme im ersten Pilotversuch.** Mit freigegebenem internem Build und dem bestehenden Test der nativen Grundlage verbinden. Eine erwachsene zurückkehrende Person und ein junges Kind unter geeigneter Begleitung oder zunächst eine von der Lehrkraft angeleitete Stellvertretung durchführen lassen. Eine Stellvertretung liefert vorläufige Hinweise. Vor Aussagen über die Bedienbarkeit für Kinder direkt mit Kindern testen.

Beide bestätigen das vorbereitete Hornprofil, starten ohne Bedienhinweise, hören das Beispiel, spielen zwei vergleichbare Versuche, wiederholen ohne Live-Hilfe und erklären am Ende eine Beobachtung samt nächstem Schritt. Zeit bis zum ersten Ton, nötige Eingriffe, Fehlinterpretationen und verworfene Messungen festhalten. Kann eine Person den Hinweis nicht verwenden, zuerst Wortlaut und Ablauf überarbeiten und erneut prüfen. Erst danach weitere Übungsarten ergänzen.

**Spätere Erweiterung von S4.** Freiwilliges A/B-Anhören zunächst nur im Arbeitsspeicher. Aufnahme sichtbar starten und stoppen, bei Sitzungsende verwerfen. Ein dauerhaftes Audioarchiv ist kein Bestandteil des Piloten.

## M3

### Vom einzelnen Ton zum Übergang

**Ergebnis.** Der Spieler kann eine kurze Folge frei spielen, eine Stelle auswählen und den Übergang im musikalischen Zusammenhang wiederholen.

1. Aus bestätigten Messungen ein Tonereignis mit Beginn, Ende, Tonhöhenverlauf, Stabilität und Messabdeckung ableiten. Dieselben Ereignisse für freie und geführte Folgen verwenden. Stille als Pause, Lücken als unbekannt behandeln.
2. **S6** mit G–C aufwärts und C–G abwärts beginnen. Ersten Einsatz und später erreichten Ton getrennt zeigen. Hornseite und Griff nur aus freiwilliger Angabe übernehmen. Eine Naturtonverwechslung höchstens als plausible Beobachtung anbieten.
3. **S8** als Wechselspiel umsetzen. Zwei bis vier Töne mit bekanntem Puls vorspielen, dann in der Pause nachspielen lassen. Eingänge der eigenen Wiedergabe ausschließen. Rhythmushinweise nur bei bekanntem Einsatzpunkt geben.
4. **S2** mit manueller Auswahl einer wiederholten Folge beginnen. Eine automatisch vermutete Wiederholung erst nach Bestätigung in eine Übung übernehmen. Ohne Vorlage weder falsche Noten noch falsches Tempo behaupten.

**Abnahme.** Mit einem bekannten Beispiel, einem absichtlich veränderten Einsatz, einer Pause und einer freien Variante prüfen. Der Spieler kann eine Auswahl korrigieren, G–C isolieren und in die komplette Folge zurückkehren. Die eigene Wiedergabe löst keinen Erfolg aus. Bei unklaren Tonübergängen bleibt die manuelle Wahl verfügbar.

## M4

### Die nächste Übung hat einen persönlichen Grund

**Ergebnis.** „Heute“ schlägt eine Übung vor und erklärt anhand vergleichbarer Versuche, warum sie passt. „Entwicklung“ zeigt die Grundlage.

1. Für **S1** pro Aufgabe, Register, Stimmung, Instrument, Hilfestufe und Analyseversion passende Beobachtungen gruppieren. Tonzentrum, Streuung und Umfang der Daten ausweisen. Als erste zu prüfende Regel mindestens drei vergleichbare Versuche an zwei Übungstagen verlangen.
2. Für **S7** zunächst eine gemeinsame Entscheidungsregel für Startansicht und Rückblick bauen. Ein selbst gewähltes Ziel geht vor, dann folgen eine fällige Wiederholung, eine wiederkehrende Beobachtung oder eine neutrale Einstiegsübung. Jede Empfehlung kann verschoben werden.
3. Alte Zusammenfassungen bleiben lesbar. Fehlende Kontextdaten schließen sie aus Vergleichen aus. Vor einem Speicherwechsel die bisherige lokale Ablage mit einem längeren Verlauf prüfen und nur bei belegtem Bedarf migrieren.
4. Einen vierwöchigen Lernversuch nach dem [Produktkonzept](../../docs/product-spec.md) begleiten. Aufgabe, Hilfestufe und Merkmal vorab festlegen. Pro Woche eine kurze Probe ohne Live-Hilfe durchführen und zum Schluss einen ähnlichen neuen Übergang ergänzen.

**Abnahme.** Für leere Historie, Übungspause, ausgelassene Töne, wechselnde Stimmung und gegensätzliche Abweichungen entsteht keine unbelegte Schwäche. Eine wiederkehrende Tendenz führt zu einer nachvollziehbaren Empfehlung. Die Person kann die zugrunde liegenden Versuche aufrufen, den Vorschlag ändern und den Verlauf ohne Hilfe erklären. Ergebnisse des Lernversuchs einschließlich Gegenbeispielen getrennt von der technischen Abnahme festhalten. Bei ausbleibendem Transfer die Übung überarbeiten.

## M5

### Vom eigenen Stück zurück ins eigene Stück

**Ergebnis.** Eine schwierige Stelle aus der eigenen Hornstimme wird zu einer kurzen Übung. Die letzte Wiederholung findet wieder im ursprünglichen Takt statt.

1. **S3** auf einstimmige MusicXML-Stimmen begrenzen. Tonhöhen, Transposition, Takt, Tempo, Dauern und Pausen erhalten. Den [früheren Import](../../frontend/src/lib/import/musicxml.ts) als Referenz nutzen. Dessen Rundung auf 2–8 Sekunden und das Auslassen von Pausen würden die musikalische Aufgabe verändern.
2. Takte manuell wählen, vorspielen und einen Übergang isolieren. Langsam wiederholen, angrenzende Töne ergänzen und zur Originalstelle im Ausgangstempo zurückkehren. Die Stelle für später vormerken.
3. **S2** um einen bestätigungspflichtigen Vorschlag für eine wiederholte Stelle erweitern. Ein verworfener Vorschlag verändert weder die Vorlage noch das Lernprofil.
4. **S8** zunächst durch eine feste zweite Stimme erweitern. Mitspielmodus und bewertete Solopassage trennen. Tempofolgende Begleitung erst erproben, wenn sich das eigene Wiedergabesignal zuverlässig vom Instrument unterscheiden lässt.

**Abnahme.** Eine selbst erstellte achttaktige Teststimme mit Auftakt, Pause, unterschiedlichen Notenlängen und einem Sprung importieren. Eine Lehrkraft prüft Zielnoten und Rhythmus gegen die Vorlage. Anfangs- und Schlussversuch nutzen dieselben Takte und dasselbe Tempo. Mehrstimmige oder unlesbare Eingaben liefern eine klare Erklärung und lassen die bestehende Übung unverändert.

## Wie wir den Plan ausführen

- **Produkt und Pädagogik** legen pro Übung ein hörbares Ziel und einen Beispielsatz fest. Eine Hornlehrkraft prüft Notation und musikalische Deutung vor dem Lerntest.
- **Native Entwicklung** bleibt bei SwiftUI, AVAudioEngine und den vorhandenen Swift-Modulen. SignalAnalysis misst, PracticeEngine wertet musikalisch aus, die Oberfläche zeigt das Ergebnis. Geräteeingang und lokale Testsignale durchlaufen dieselben Regeln.
- **Verifikation** beginnt mit dem konkreten Gegenbeispiel. Für Apple-Änderungen anschließend `workflow/scripts/native-verify.sh` ausführen. Den tatsächlich getesteten Build und offene Gerätegrenzen im jeweiligen OpenSpec-Arbeitsstrang festhalten.
- **Priorisierung** erfolgt nach dem beobachteten Nutzen. Können Spielende einen Hinweis noch nicht selbst anwenden, verbessern wir zuerst diese Übung. Weitere Instrumente, Cloud, Lehrerportal und generative KI erhalten vorerst keinen eigenen Meilenstein.

Der nächste Arbeitsschritt ist **M1, Fall C**. Das offene [native Arbeitspaket](../../openspec/changes/swift-native-audio-foundation/tasks.md) bleibt für den Geräte- und Lerntest zuständig. Die Roadmap ersetzt keine tatsächlichen Abnahmen.
