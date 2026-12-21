# Security Policy

**Languages:** [简体中文](docs/zh-CN/05-安全/05.2-安全漏洞报告.md) | English | [日本語](docs/ja/05-セキュリティ/05.2-脆弱性報告とダウンロード検証.md) | [Français](docs/fr/05-Securite/05.2-Signalement-de-vulnerabilite-et-verification-des-telechargements.md) | [Deutsch](docs/de/05-Sicherheit/05.2-Sicherheitsrichtlinie-und-Schwachstellenmeldung.md)

Reeve-Go is a high-sensitivity AI operations security control plane. We take binary distribution integrity and vulnerability response seriously.

## Verify downloaded artifacts

Every official [GitHub Release](https://github.com/SyncMeIn/ReeveGo/releases) includes `sha256sums.txt`. We strongly recommend verifying checksums before deployment:

```bash
# Linux / macOS
sha256sum -c sha256sums.txt --ignore-missing
```

```powershell
# Windows (PowerShell)
Get-FileHash .\reeve-go-windows-amd64.exe -Algorithm SHA256
```

## Security commitments

1. **No credentials in the model:** Real server IP addresses, ports, usernames, passwords, and private keys are never exposed to AI clients through MCP.
2. **The local master password stays local:** The master password and derived keys remain only in protected memory, are cleared when the vault locks, and are never written to configuration files or logs.
3. **No automatic sudo password entry:** Reeve-Go never injects a sudo password into AI commands. It supports only an explicitly approved one-time operation or a minimal `/etc/sudoers.d/` rule validated with `visudo -cf`.
4. **Tamper-evident audit:** Approvals, blocks, reviews, and administrative operations are persisted in an HMAC-SHA256 chained log that supports offline verification.

## Report a vulnerability

If you discover a security issue (policy bypass, privilege escalation, credential exposure, XSS/CSRF/SSRF, etc.), **do not publish exploit details in a public Issue**. Submit a report through GitHub **Security Advisories (Private vulnerability reporting)** and, if possible, include:

- The affected version (run `reeve-go --version`) and operating mode (`ui` / `server`)
- Reproduction steps or a minimal PoC
- An assessment of potential impact

We will acknowledge reports as soon as possible and release a fix when ready.
