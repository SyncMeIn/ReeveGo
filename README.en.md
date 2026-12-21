# Reeve-Go

**Operate your servers safely with AI—without handing over credentials or control.**

Reeve-Go is a **zero-dependency, single-binary AI operations control plane and LAN bastion** for AI coding agents such as Claude Code, Cursor, Codex, and Devin. It sits between the AI client and SSH hosts: the model never sees real server IPs, passwords, or private keys; high-risk actions require human approval; outputs are redacted; and operations are written to a tamper-evident encrypted audit chain.

![Approval queue](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7hy3y.webp?2)

> This repository is the official Reeve-Go distribution and help center. It provides cross-platform prebuilt binaries ([Releases](https://github.com/SyncMeIn/ReeveGo/releases)), one-step installation scripts, deployment templates, and user documentation.

**Languages:** [简体中文](README.md) | English | [日本語](README.ja.md) | [Français](README.fr.md) | [Deutsch](README.de.md)

---

## Why Reeve-Go?

| Risk | Direct SSH / unguarded MCP for AI | Reeve-Go control plane |
| :--- | :--- | :--- |
| **Server credentials** | Passwords and keys may enter prompts or client config | AES-256-GCM encrypted vault; **no plaintext credentials reach the model**; host IPs and usernames are isolated |
| **Dangerous commands** | Commands such as `rm -rf /` or edits to `sudoers` may run directly | **91 hard-block rules across three severity levels**, five AI policy modes, and an asset-group arming gate |
| **Human review** | Risky commands can be hard to inspect in a scrolling terminal | Syntax-highlighted native approval dialog (`Esc` to reject / `Ctrl+Enter` to approve) or WeCom, Feishu, and DingTalk cards |
| **Root / sudo** | Easy to lose control or expose a password | One-time `DANGEROUS` sudo approval and managed least-privilege `/etc/sudoers.d/` rules validated by `visudo` |
| **Sensitive output** | Secrets in logs or config files may be returned to the model | Egress redaction for PEM keys, cloud access keys, JWTs, DSN passwords, tokens, and webhook secrets |
| **Auditability** | Plain-text logs can be altered | **HMAC-SHA256 tamper-evident audit chain**, filtering, offline integrity verification, and encrypted archives |
| **Team operations** | Usually limited to one local user | One binary supports **desktop mode** and a **multi-user LAN bastion** (RBAC, two-person SoD review, and TOTP) |

---

## Two operating modes, one binary

### 1. Desktop mode (individual developers)
Run `reeve-go ui` from the command line or launch the executable. It stays in the system tray and opens a local web workspace (blue icon) with a native always-on-top approval dialog. AI clients connect through the zero-master-password bridge, `reeve-go mcp`.

See the [desktop quickstart](docs/en/03-Getting-Started/03.1-Desktop-Quickstart.md).

### 2. LAN bastion mode (operations and development teams)
Run `reeve-go server` on Linux to provide an HTTPS multi-role console, the standard Streamable HTTP `/mcp` endpoint, asset-group isolation, two-person SoD review, WeCom/Feishu/DingTalk notifications, and in-process encrypted backup recovery.

See the [bastion deployment guide](docs/en/03-Getting-Started/03.2-Multi-User-LAN-Bastion-Deployment.md).

---

## Quick installation

### Linux / macOS
```bash
curl -fsSL https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.sh | sh
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.ps1 | iex
```

Or download a platform binary from [GitHub Releases](https://github.com/SyncMeIn/ReeveGo/releases/latest) and verify it with `sha256sums.txt`:

```bash
sha256sum -c sha256sums.txt --ignore-missing
```

---

## Built-in MCP capabilities

| Scenario | Example tools | Capabilities and safeguards |
| :--- | :--- | :--- |
| Host inventory and diagnostics | `list_servers`, `system_info`, `disk_usage`, `tail_log` | Lists authorized hosts for the caller and reads system/log information; sensitive output is controlled and redacted |
| SSH commands | `ssh_exec` | Every execution passes policy checks, dangerous-command rules, approval, and audit logging |
| Long-running jobs | `ssh_exec_async`, `ssh_job_list`, `ssh_job_poll`, `ssh_job_cancel` | Starts jobs, retrieves status and incremental output, and cancels in-flight jobs |
| File operations | `sftp_read`, `sftp_write`, `sftp_upload`, `sftp_upload_prepare` | Controlled reads, writes, and large uploads; upload contents are verified and protected by one-time tickets |
| Monitoring and findings | `get_host_monitor`, `list_ops_findings`, `get_ops_finding`, `triage_ops_finding` | Reads host metrics and inspection findings; MCP may add analysis but cannot silently close alerts |
| Knowledge and automation | `recall_experience`, `evaluate_skills`, `runbook_dry_run`, `run_runbook` | Retrieves reviewed experience and skills, previews or runs parameterized runbooks; execution remains policy-, approval-, and audit-controlled |

For the complete feature catalog—including the built-in AI assistant, web terminal, bastion governance, vault, backups, and planned-feature boundaries—see [02.3 Product Features](docs/en/02-Project-Design/02.3-Product-Feature-Catalog.md).

---

## Documentation

- [Documentation structure and localization](docs/en/Documentation-Structure-and-Localization.md)
- **02 Project design**
  - [02.1 Repository and documentation structure](docs/en/02-Project-Design/02.1-Repository-and-Documentation-Structure.md)
  - [02.2 Product feature relationships](docs/en/02-Project-Design/02.2-Product-Feature-Relationships.md)
  - [02.3 Product feature catalog](docs/en/02-Project-Design/02.3-Product-Feature-Catalog.md)
- **03 Getting started**
  - [03.1 Desktop quickstart and AI client setup](docs/en/03-Getting-Started/03.1-Desktop-Quickstart.md)
  - [03.2 Multi-user LAN bastion deployment](docs/en/03-Getting-Started/03.2-Multi-User-LAN-Bastion-Deployment.md)
- **04 Operations**
  - [04.1 Temporary privilege approval and managed sudo](docs/en/04-Operations/04.1-Temporary-Privilege-Approval-and-Managed-sudo.md)
  - [04.2 Encrypted backup and in-process restore](docs/en/04-Operations/04.2-Encrypted-Backup-and-In-Process-Restore.md)
  - [04.3 Service credentials and SSH key vault (planned)](docs/en/04-Operations/04.3-Service-Credentials-and-SSH-Key-Vault-Roadmap.md)
- **05 Security**
  - [05.1 Security architecture](docs/en/05-Security/05.1-Security-Architecture.md)
  - [05.2 Vulnerability reporting and download verification](docs/en/05-Security/05.2-Security-Policy-and-Vulnerability-Reporting.md)
- **06 Reference**
  - [06.1 FAQ and troubleshooting](docs/en/06-Reference/06.1-FAQ-and-Troubleshooting.md)

---

## Screenshots

![System monitoring](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7g6f8.webp)

![Web terminal](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7timg.webp)

| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7vz56.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7xjzx.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7ydfr.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7z6nd.webp?2) |
| --- | --- | --- | --- |
| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq815qr.webp?2) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq80mer.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq81ubq.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq82lj1.webp) |

![Knowledge base and runbooks](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7pr55.webp)

![Audit log](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7qpk7.webp)

![Personal security](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7rma7.webp)

## Acknowledgments

The project was inspired in part by ideas from the [reeve tool](https://reeve.ruoyi.plus/), to which we extend our thanks.

## Feedback

For questions or feature requests, open an [Issue](https://github.com/SyncMeIn/ReeveGo/issues). Please report security vulnerabilities privately as described in the [Security Policy](docs/en/05-Security/05.2-Security-Policy-and-Vulnerability-Reporting.md).
