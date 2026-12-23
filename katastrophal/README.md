# Katastrophal

Du bist ein Tornado, saugst eine Stadt aus Holzklötzen ein und schleuderst sie weiter. Gebaut mit Godot 4.8 (Renderer „Mobile“), zuerst für Android.

Das Spiel ist eigenständig: Code, Bilder und Einstellungen liegen nur in diesem Ordner.

Stand: Technik-Test. Die App misst rund 65 Sekunden lang die Bildrate in fünf Stufen, zeigt das Ergebnis und lässt sich danach frei spielen.

| Datei | Aufgabe |
| --- | --- |
| `skripte/spiel.gd` | Ablauf, Messung, Kamera, Wetter, Anzeige, Eingabe |
| `skripte/sturm.gd` | Tornado mit Gesicht, Staub, Flammen |
| `skripte/stadt.gd` | Endlose Stadt, Häuser, die zerbröckeln oder kippen |
| `skripte/truemmer.gd` | Klötze mit echter Physik und auf einfachen Bahnen |
| `skripte/bau.gd` | Baut Netze aus Grundformen, zeichnet viele Stücke auf einmal |
| `skripte/ton.gd` | Geräusche, beim Start berechnet |

Starten: Ordner in Godot 4.8 öffnen und F5 drücken. Ziehen lenkt, loslassen schleudert.

Die Schrift Lilita One steht unter der OFL (`schrift/OFL.txt`).
