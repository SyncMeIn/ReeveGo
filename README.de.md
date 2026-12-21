# Reeve-Go

**Server sicher mit KI betreiben – ohne Zugangsdaten oder Sicherheitsgrenzen preiszugeben.**

Reeve-Go ist eine **abhängigkeitsfreie, einzelne Binärdatei als KI-Operations-Kontrollinstanz und LAN-Bastion** für Coding-Agenten wie Claude Code, Cursor, Codex und Devin. Sie sitzt zwischen dem KI-Client und SSH-Servern: Das Modell sieht niemals echte Server-IP-Adressen, Passwörter oder private Schlüssel; riskante Aktionen erfordern eine menschliche Freigabe; Ausgaben werden bereinigt; und Vorgänge fließen in eine manipulationssichere, verschlüsselte Audit-Kette.

![Freigabewarteschlange](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7hy3y.webp?2)

> Dieses Repository ist die offizielle Reeve-Go-Vertriebs- und Dokumentationsstelle. Es enthält plattformübergreifende vorkompilierte Binärdateien ([Releases](https://github.com/SyncMeIn/ReeveGo/releases)), Installationsskripte, Deployment-Vorlagen und vollständige Nutzerdokumentation.

**Sprachen:** [简体中文](README.md) | [English](README.en.md) | [日本語](README.ja.md) | [Français](README.fr.md) | Deutsch

---

## Warum Reeve-Go?

| Risiko | Direkter SSH-Zugriff für KI / ungeschütztes MCP | Reeve-Go-Kontrollinstanz |
| :--- | :--- | :--- |
| **Server-Zugangsdaten** | Passwörter und Schlüssel können in Prompts oder Client-Konfigurationen landen | AES-256-GCM-verschlüsselter Tresor; **keine Zugangsdaten im Klartext für das Modell**; IP-Adressen und Benutzernamen werden abgeschirmt |
| **Gefährliche Befehle** | `rm -rf /` oder Änderungen an `sudoers` könnten direkt ausgeführt werden | **91 harte Sperrregeln in drei Risikostufen**, fünf KI-Richtlinienmodi und Aktivierungssperre je Asset-Gruppe |
| **Menschliche Prüfung** | Riskante Befehle sind in einem scrollenden Terminal schwer zu beurteilen | Natives, syntaxhervorgehobenes Freigabefenster (`Esc` ablehnen / `Ctrl+Enter` freigeben) oder WeCom-, Feishu- und DingTalk-Karten |
| **root / sudo** | Gefahr des Kontrollverlusts oder der Passwortoffenlegung | Einmalige `DANGEROUS`-sudo-Freigabe und verwaltete, minimale `/etc/sudoers.d/`-Regeln mit `visudo`-Validierung |
| **Sensible Ausgaben** | Geheimnisse aus Logs oder Konfigurationsdateien könnten an das Modell zurückgegeben werden | Ausgehende Bereinigung von PEM-Schlüsseln, Cloud-Zugangsschlüsseln, JWTs, DSN-Passwörtern, Tokens und Webhook-Geheimnissen |
| **Nachvollziehbarkeit** | Textprotokolle können verändert werden | **Manipulationserkennende HMAC-SHA256-Audit-Kette**, Filter, Offline-Integritätsprüfung und verschlüsselte Archive |
| **Team-Betrieb** | Oft auf einen lokalen Benutzer beschränkt | Eine Binärdatei unterstützt **Desktop-Modus** und eine **Mehrbenutzer-LAN-Bastion** (RBAC, SoD-Vier-Augen-Prüfung und TOTP) |

---

## Zwei Betriebsmodi, eine Binärdatei

### 1. Desktop-Modus (Einzelentwickler)
Starten Sie `reeve-go ui` über die Kommandozeile oder die ausführbare Datei. Reeve-Go bleibt im Infobereich aktiv und öffnet einen lokalen Web-Arbeitsbereich (blaues Symbol) mit einem nativen, stets im Vordergrund angezeigten Freigabedialog. KI-Clients verbinden sich über die Bridge `reeve-go mcp`, ohne dass das Master-Passwort weitergegeben wird.

Siehe [Desktop-Schnellstart](docs/de/03-Schnellstart/03.1-Desktop-Schnellstart.md).

### 2. LAN-Bastion-Modus (Betriebs- und Entwicklungsteams)
Führen Sie `reeve-go server` unter Linux aus, um eine HTTPS-Konsole mit mehreren Rollen, den standardmäßigen Streamable-HTTP-Endpunkt `/mcp`, Asset-Gruppen-Isolierung, SoD-Vier-Augen-Prüfung, WeCom-/Feishu-/DingTalk-Benachrichtigungen und prozessinterne verschlüsselte Backup-Wiederherstellung bereitzustellen.

Siehe [Bastion-Deployment-Leitfaden](docs/de/03-Schnellstart/03.2-Mehrbenutzer-LAN-Bastion-Deployment.md).

---

## Schnellinstallation

### Linux / macOS
```bash
curl -fsSL https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.sh | sh
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.ps1 | iex
```

Alternativ können Sie die passende Binärdatei von [GitHub Releases](https://github.com/SyncMeIn/ReeveGo/releases/latest) herunterladen und mit `sha256sums.txt` prüfen:

```bash
sha256sum -c sha256sums.txt --ignore-missing
```

---

## Integrierte MCP-Funktionen

| Einsatzbereich | Beispielwerkzeuge | Funktionen und Schutzmaßnahmen |
| :--- | :--- | :--- |
| Host-Inventar und Diagnose | `list_servers`, `system_info`, `disk_usage`, `tail_log` | Listet für den Aufrufer freigegebene Hosts und liest System- bzw. Log-Informationen; sensible Ausgaben werden kontrolliert und bereinigt |
| SSH-Befehle | `ssh_exec` | Jede Ausführung durchläuft Richtlinien, Regeln für gefährliche Befehle, Freigabe und Audit |
| Asynchrone Langläufer | `ssh_exec_async`, `ssh_job_list`, `ssh_job_poll`, `ssh_job_cancel` | Startet Jobs, liefert Status und inkrementelle Ausgaben und bricht laufende Jobs ab |
| Dateioperationen | `sftp_read`, `sftp_write`, `sftp_upload`, `sftp_upload_prepare` | Kontrolliertes Lesen, Schreiben und Hochladen großer Dateien; Inhalte werden geprüft und durch einmalige Tickets geschützt |
| Überwachung und Befunde | `get_host_monitor`, `list_ops_findings`, `get_ops_finding`, `triage_ops_finding` | Liest Host-Metriken und Prüfbefunde; MCP kann Analysen ergänzen, aber Warnungen nicht stillschweigend schließen |
| Wissen und Automatisierung | `recall_experience`, `evaluate_skills`, `runbook_dry_run`, `run_runbook` | Ruft geprüfte Erfahrungen und Skills ab und zeigt parametrisierte Runbooks vor der Ausführung an; Ausführungen bleiben Richtlinien, Freigaben und Audits unterworfen |

Den vollständigen Funktionskatalog einschließlich integriertem KI-Assistenten, Web-Terminal, Bastion-Governance, Tresor, Backups und Grenzen geplanter Funktionen finden Sie im [Funktionskatalog 02.3](docs/de/02-Projektdesign/02.3-Produktfunktionskatalog.md).

---

## Dokumentation

- [Dokumentstruktur und Lokalisierung](docs/de/Dokumentationsstruktur-und-Lokalisierung.md)
- **02 Projektdesign**
  - [02.1 Repository- und Dokumentstruktur](docs/de/02-Projektdesign/02.1-Repository-und-Dokumentationsstruktur.md)
  - [02.2 Beziehungen der Produktfunktionen](docs/de/02-Projektdesign/02.2-Beziehungen-der-Produktfunktionen.md)
  - [02.3 Produktfunktionskatalog](docs/de/02-Projektdesign/02.3-Produktfunktionskatalog.md)
- **03 Schnellstart**
  - [03.1 Desktop-Schnellstart und KI-Client-Einrichtung](docs/de/03-Schnellstart/03.1-Desktop-Schnellstart.md)
  - [03.2 Deployment einer Mehrbenutzer-LAN-Bastion](docs/de/03-Schnellstart/03.2-Mehrbenutzer-LAN-Bastion-Deployment.md)
- **04 Betrieb**
  - [04.1 Temporäre Rechtefreigabe und sudo-Verwaltung](docs/de/04-Betrieb/04.1-Temporäre-Rechtefreigabe-und-sudo-Verwaltung.md)
  - [04.2 Verschlüsselte Sicherung und Wiederherstellung](docs/de/04-Betrieb/04.2-Verschlüsseltes-Backup-und-Wiederherstellung.md)
  - [04.3 Dienstzugänge und SSH-Schlüsseltresor (geplant)](docs/de/04-Betrieb/04.3-Dienstzugänge-und-SSH-Schlüsseltresor-Roadmap.md)
- **05 Sicherheit**
  - [05.1 Sicherheitsarchitektur](docs/de/05-Sicherheit/05.1-Sicherheitsarchitektur.md)
  - [05.2 Sicherheitslücken melden und Downloads prüfen](docs/de/05-Sicherheit/05.2-Sicherheitsrichtlinie-und-Schwachstellenmeldung.md)
- **06 Referenz**
  - [06.1 FAQ und Fehlerbehebung](docs/de/06-Referenz/06.1-FAQ-und-Fehlerbehebung.md)

## Screenshots

![Systemüberwachung](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7g6f8.webp)

![Web-Terminal](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7timg.webp)

| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7vz56.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7xjzx.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7ydfr.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7z6nd.webp?2) |
| --- | --- | --- | --- |
| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq815qr.webp?2) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq80mer.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq81ubq.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq82lj1.webp) |

![Wissensdatenbank und Runbooks](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7pr55.webp)

![Audit-Protokoll](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7qpk7.webp)

![Persönliche Sicherheit](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7rma7.webp)

## Danksagung

Das Projekt wurde unter anderem von Ideen des [reeve-Tools](https://reeve.ruoyi.plus/) inspiriert. Dafür möchten wir unseren Dank aussprechen.

## Feedback

Fragen und Funktionswünsche können Sie als [Issue](https://github.com/SyncMeIn/ReeveGo/issues) einreichen. Sicherheitslücken melden Sie bitte vertraulich gemäß der [Sicherheitsrichtlinie](docs/de/05-Sicherheit/05.2-Sicherheitsrichtlinie-und-Schwachstellenmeldung.md).
