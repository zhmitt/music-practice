# ToneTrainer · Produktkonzept und Umsetzungsplan
Strand: {"name":"Produktkonzept und Umsetzungsplan","kind":"change","state":"done","headline":"Produktkonzept und fünf Meilensteine verbinden alle acht Superpowers mit prüfbaren Lernaufgaben.","headline_at":"2026-12-21T17:04:43Z","chat_id":"codex://threads/01a29765-941a-7a20-8e76-b217153d4905","chat_name":"ToneTrainer - ReDev","branch":"main"}
Project: {"id":"zhmitt/music-practice","context":"zhmitt","state":"active","lane":"/Users/mschmitt/Documents/Git/music-practice","updatedAt":"2026-12-21T16:59:52Z"}

## Outcome

Das Team kann die erste hilfreiche Hornübung entwickeln und die acht Superpowers nach ihrem Beitrag zum selbstständigen Musizieren priorisieren. Der Auftrag umfasst Konzeption und Planung. Die Apps und die offenen Praxistests bleiben unverändert.

## Acceptance

- [x] Das [Produktkonzept](../../../docs/product-spec.md) beschreibt beide Zielgruppen, die fünfminütige Übung, acht Superpowers, Erfolg und Grenzen.
- [x] Der [Umsetzungsplan](../../../workflow/state/roadmap.md) ordnet jede Superpower einem Meilenstein mit Abhängigkeiten, konkreten Arbeiten und Abnahme zu. Der erste Entwicklungsschritt ist ausführbar.
- [x] README und betroffene OpenSpec-Anforderungen führen zur neuen Richtung. Die frühere Spezifikation bleibt verfügbar. Implementierung und ausstehende Praxisnachweise sind getrennt.

## Verification

Ausgangsstand 75c82ae auf main, mit origin/main abgeglichen. Die [native Grundlage](../swift-native-audio-foundation/tasks.md) ist integriert. Geräte- und Lerntests bleiben offen.

Lokale Dokumentprüfung mit Python bestanden. Alle 45 relativen Verweise und Sprungziele sind auflösbar. S1 bis S8 sind in den fünf Meilensteinen enthalten, jeweils mit Ergebnis und Abnahme. Die Desktop-Spezifikation v0.1 stimmt bytegenau mit 75c82ae überein. Nach Gegenlesen wurden gleiche Hörhilfen im Vergleich, getrennte Tondauern und das bestätigbare Hornprofil präzisiert. Keine Laufzeitänderung und keine neue Geräteabnahme.

Der Umsetzungsplan beginnt mit M1, Fall C zur Messlücke im nativen Übungsablauf. Dieser Dokumentationscommit bleibt auf main lokal, da keine Push-Freigabe vorliegt.

## Next

None.
