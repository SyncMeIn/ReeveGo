# Dokumentationsstruktur und Lokalisierung

**Sprachen:** [简体中文](../../README.md) | [English](../../README.en.md) | [日本語](../../README.ja.md) | [Français](../../README.fr.md) | Deutsch

Diese Seite beschreibt Lesereihenfolge, Kapitelnummerierung und mehrsprachige Ablage. Die Datei `README.de.md` im Stammverzeichnis ist die deutsche Übersicht (Kapitel 01). Alle Sprachen verwenden dieselben Kapitelnummern und chinesischen Kapitelverzeichnisse; Markdown-Dateinamen werden in der jeweiligen Zielsprache geführt.

## Lesereihenfolge

Die Dokumentation führt vom Überblick zu Details und vom Einstieg zu vertiefenden Themen:

| Kapitel | Inhalt | Zielgruppe |
| --- | --- | --- |
| 01 | Projektüberblick: `README.<locale>.md` im Stammverzeichnis | Alle |
| 02 | Projektdesign: Repository-Umfang, Dokumentationsstruktur, Funktionsbeziehungen und Katalog | Neue Mitwirkende, Reviewer, Produktleser |
| 03 | Schnellstart: Desktop und Bastion-Deployment | Neue Nutzer |
| 04 | Betrieb: sudo, Backup/Wiederherstellung und geplante Dienstzugänge | Administratoren und Betreiber |
| 05 | Sicherheit: Architektur und Meldung von Schwachstellen | Security-Reviewer und Meldende |
| 06 | Referenz: FAQ und Fehlerbehebung | Alle |

Beginnen Sie mit Kapitel 01. Kapitel 03 beschreibt die Einrichtung, Kapitel 02 den Funktionsumfang; Kapitel 04–06 vertiefen Betrieb und Sicherheit.

## Sprachverzeichnisse

Die chinesische Quelle verwendet `zh-CN`; Übersetzungen verwenden `en`, `ja`, `fr` und `de`. Jede Sprache übernimmt dieselben chinesischen Kapitelverzeichnisse; Dateinamen werden übersetzt, damit Kapitel über die Nummer direkt vergleichbar bleiben.

```text
README.md                         # Chinesischer Überblick
README.en.md / README.ja.md       # Englischer / japanischer Überblick
README.fr.md / README.de.md       # Französischer / deutscher Überblick
docs/
├── Dokumentationsstruktur-und-Lokalisierung.md
├── zh-CN/
├── en/
├── ja/
├── fr/
└── de/
```

Die Datei `SECURITY.md` im Stammverzeichnis bleibt der englische GitHub-Sicherheitseinstieg. Übersetzte Richtlinien liegen im jeweiligen Sprachverzeichnis unter `05-安全/`.

## Nummerierungs- und Übersetzungsregeln

- Hauptkapitel verwenden zweistellige Nummern und chinesische Themennamen, zum Beispiel `02-项目设计` und `03-快速开始`.
- Unterkapitel übernehmen die Kapitelnummer, etwa `02.1-Repository-und-Dokumentationsstruktur.md`.
- Kapitelnummern und chinesische Kapitelverzeichnisse bleiben in allen Sprachen gleich; Markdown-Dateinamen verwenden die jeweilige Zielsprache.
- Konventionelle Namen im Stammverzeichnis wie `README.md`, `SECURITY.md` und `CHANGELOG.md` bleiben unverändert.
- Nach Hinzufügen, Aufteilen oder Verschieben von Dokumenten müssen README im Stammverzeichnis, dieser Index und relative Links aktualisiert werden.
- Befehle, Konfigurationsschlüssel, MCP-Toolnamen, Policy-Enums und Codebeispiele bleiben unverändert. Sicherheitszusagen und Kennzeichnungen „geplant/nicht veröffentlicht“ müssen der chinesischen Quelle entsprechen.
