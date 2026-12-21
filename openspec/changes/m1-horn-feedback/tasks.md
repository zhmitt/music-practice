# M1 · Dem richtigen Ton vertrauen
Strand: {"name":"M1 Hornfeedback","kind":"change","state":"needs_martin","headline":"Der korrigierte Mac-Testbuild ist bereit. Der erste Horntest und die Geräteabnahme stehen aus.","headline_at":"2026-12-21T20:01:50Z","chat_id":"codex://threads/01a29765-941a-7a20-8e76-b217153d4905","chat_name":"ToneTrainer - ReDev","branch":"main","needs_martin":{"type":"review","question":"Welchen Ton erkennt die App bei deinem Horn, und unterbricht die Pause zwischen zwei kurzen Tönen die Haltedauer?","since":"2026-12-21T17:57:46Z"}}

## Outcome

Spielende bekommen beim langen Ton eine belegbare Beobachtung über Tonhöhe, Stabilität und Dauer. [M1](../../../workflow/state/roadmap.md#m1) betrifft die native Diagnose und ihre Tests. Keine Änderung der Desktop-Referenz, keine Veröffentlichung oder Audioaufbewahrung.

## Acceptance

- [x] Fälle A–E einschließlich Messausfällen, Anzeigeverzögerung und neuer Versuche bis zur Zusammenfassung prüfen.
- [x] Geschriebene Stimme, Hornseite und deutsche Notation trennen und die benötigten Töne korrekt anzeigen.
- [x] Gehaltenen Zielabschnitt in der PracticeEngine auswerten, manuelles Ende und lokale Speicherung unterstützen.
- [x] Native Prüfung und startfähigen Mac-Testkandidaten bereitstellen.
- [ ] Gerätetests und musikalische Abnahme mit Horn und Lehrkraft gemeinsam mit der [nativen Grundlage](../swift-native-audio-foundation/tasks.md) belegen.

## Verification

- Ausgangsstand c5302e4 auf main. Der Test missingMeasurements reproduzierte zunächst 2,0 s und review trotz Messlücke. Im Endstand bestehen 66 Swift-Tests in 12 Suites einschließlich synthetischer Signale bis zur erneut geladenen JSON-Datei. Geprüft sind auch ein 4.800-Sample-Paket, ein verzögerter Verbraucher, überlappende Unterbrechungen und die 60-Sekunden-Messung mit synthetischer Uhr.
- Die Messung läuft vor der Oberfläche. Anzahl und Dauer der bestätigten Zieltonmessungen beziehen sich auf den längsten zusammenhängenden Zielabschnitt. Die beste ununterbrochene Zeit innerhalb von ±15 Cent bleibt separat erhalten. Tonzentrum und Streuung lassen die Randwerte weg. Zwei Sekunden im Bereich schließen die Übung ab. Die Grenze von 5 Cent Standardabweichung für „ruhig“ und die Übungstoleranz sind vorläufig.
- Die Gegenprüfung führte zu getrennten Sperren für Hintergrund und Audiounterbrechung sowie einem vom längsten Tonabschnitt unabhängigen Haltewert. Diagnose und Tests speichern keinen Rohklang.
- Xcode 26.6, lokaler Mac-Release-Build unter native/DerivedData/M1-c5302e4/ToneTrainer.app mit eigenem Datenbereich de.tonetrainer.app.m1.local. Ad-hoc-Signatur mit codesign --verify --deep --strict geprüft. SHA-256 der ausführbaren Datei 11b629c739e39a806a6fda106b82e8b217479e248ecf23de2797f376c0ed6785.
- Test: workflow/scripts/native-verify.sh exit 0
- Striktes Swift-Format, alle 66 Tests und unsigned Builds für iOS-Simulator und macOS bestanden. Die überprüfte Release-App wurde separat als laufender Prozess aus dem genannten Pfad bestätigt. Die lokale Mikrofonfreigabe und das Spielen übernimmt der Nutzer.
- Der optionale Lauf mit --platform-tests wurde auf einem Zwischenstand wegen hoher Systemlast beim iPhone-Simulator unterbrochen (Exit 75). Beide temporären Simulatoren wurden beendet und entfernt. Keine Simulator-Laufzeitabnahme. Die Messung bis zur UI-Übergabe ist kein Nachweis der sichtbaren Bildschirmreaktion.

### Integration am 21.12.2026

- Stand `720d202` auf Basis von `88927b1`. Zwei zusätzliche Tests reproduzierten die Befunde der unabhängigen Durchsicht mit synthetischen Tönen. Ein kürzerer Treffer verdrängte 4,096 s Zielton durch 2,048 s in der gespeicherten Auswertung. Im Latenztest blieben Haltedauer und Streuung nach dem ersten Treffer stehen.
- Die Auswertung behält jetzt den längsten Zielabschnitt und misst die Zeit im Zielbereich separat. Die Latenzmessung reagiert nach zwei Sekunden im Zielbereich weiter auf Pausen. Gegenprüfung ohne weitere Befunde.
- `workflow/scripts/native-verify.sh` erfolgreich mit striktem Format, 68 Tests in 12 Suites und Builds für iOS-Simulator und macOS. Workflow-Prüfung, Negativtests und OpenSpec-Guard bestanden. Main integriert über `codex/integrate-m1-horn-feedback` nach grüner GitHub-CI.
- Neuer lokaler Mac-Testbuild unter `native/DerivedData/M1-720d202-integration/ToneTrainer.app`. Ad-hoc-Signatur und Sandbox geprüft. Kein Start oder Mikrofonzugriff im Integrationslauf. Der zuvor gestartete Build enthält die beiden Korrekturen noch nicht.

## Blocker

Reales Horn, Zielgeräte und fachliche Rückmeldung zur Notation sowie den Toleranzen fehlen.

## Next

Martin führt den [Horntest](horntest.md) mit dem neuen Integrationsbuild durch. Die Latenzmessung erst bei normaler Rechnerlast starten. Main wertet danach die Rückmeldung aus und prüft vor der Abnahme mit der Lehrkraft die offenen Gerätefälle.
