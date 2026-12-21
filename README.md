

# Reeve-Go

**语言:** 简体中文 | [English](README.en.md) | [日本語](README.ja.md) | [Français](README.fr.md) | [Deutsch](README.de.md)

**让 AI 安全运维你的服务器，而不交出任何凭据与底线。**

Reeve-Go 是一个面向 AI Coding Agent（Claude Code、Cursor、Codex、Devin 等）的 **零依赖、单二进制 AI 安全运维控制面与局域网堡垒机**。它位于 AI 客户端与真实 SSH 服务器之间，确保大模型**永远看不到服务器 IP、密码或私钥**，所有高危操作必须经过人类审批，所有输出自动脱敏，所有操作写入不可篡改的加密审计链。

![审批队列](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7hy3y.webp?2)

> 本仓库为 **Reeve-Go 官方公开分发与帮助中心**，提供跨平台预编译二进制（[Releases](https://github.com/SyncMeIn/ReeveGo/releases)）、一键安装脚本、部署模板与完整使用文档。

---

## 为什么选择 Reeve-Go？

| 风险维度 | 直接给 AI 配 SSH / 无护栏 MCP | 使用 Reeve-Go 安全控制面 |
| :--- | :--- | :--- |
| **服务器凭据安全** | 密码/私钥暴露在上下文或配置中 | AES-256-GCM 加密金库，**零明文进大模型**，主机 IP 与用户名均隔离 |
| **高危命令误操作** | `rm -rf /`、改 `sudoers` 可能直接执行 | 内置 **91 条三级黑名单** 硬拦截 + 五档 AI 策略 + 资产组布防闸门 |
| **人工确认体验** | 终端刷屏难以看清命令风险 | 原生语法高亮风险弹窗（`Esc` 拒绝 / `Ctrl+Enter` 批准）或企微/飞书/钉钉卡片提醒 |
| **root / sudo 提权** | 易失控或被迫明文传密码 | 一次性 `DANGEROUS` 临时 sudo 审批 + 托管最小化 `/etc/sudoers.d/`（`visudo` 校验） |
| **敏感信息泄露** | 日志/配置文件里的密钥直接回传模型 | 出口自动脱敏（PEM 私钥、云 AK、JWT、DSN 密码、Token、Webhook 密钥） |
| **事后审计追责** | 普通文本日志可随意篡改 | **HMAC-SHA256 链式防篡改审计** + 统计过滤 + 离线完整性校验 + 加密归档 |
| **团队协作** | 仅限个人本机 | 单二进制同时支持 **本机桌面模式** 与 **局域网多用户堡垒机**（RBAC / SoD 双人复核 / TOTP） |

---

## 两种运行模式，一个二进制

### 1. 本机桌面模式（个人开发者）
双击或命令行运行 `reeve-go ui`，常驻系统托盘，打开本机 Web 工作台（蓝色图标）与原生置顶审批弹窗。AI 客户端通过零主密码薄桥 `reeve-go mcp` 接入。

👉 查看 [桌面端快速上手指南](docs/zh-CN/03-快速开始/03.1-桌面端快速上手.md)

### 2. 局域网多用户堡垒机模式（运维 / 研发团队）
在 Linux 服务器运行 `reeve-go server`，提供 HTTPS 多角色控制台（绿色图标）、标准 Streamable HTTP `/mcp` 端点、资产组隔离、SoD 双人复核、企微/飞书/钉钉分级提醒与进程内热切换加密备份。

👉 查看 [局域网堡垒机部署指南](docs/zh-CN/03-快速开始/03.2-堡垒机部署指南.md)

---

## 快速安装

### Linux / macOS
```bash
curl -fsSL https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.sh | sh
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.ps1 | iex
```

或前往 [GitHub Releases](https://github.com/SyncMeIn/ReeveGo/releases/latest) 手动下载对应平台二进制，并使用 `sha256sums.txt` 校验完整性：

```bash
sha256sum -c sha256sums.txt --ignore-missing
```

---

## 内置 MCP 能力概览

| 场景 | 代表工具 | 能力与安全护栏 |
| :--- | :--- | :--- |
| 主机清单与诊断 | `list_servers`、`system_info`、`disk_usage`、`tail_log` | 按调用身份列出授权主机并查询系统与日志信息；敏感输出受控并脱敏 |
| SSH 命令 | `ssh_exec` | 每次执行经过策略、危险规则、审批和审计链 |
| 异步长任务 | `ssh_exec_async`、`ssh_job_list`、`ssh_job_poll`、`ssh_job_cancel` | 启动长任务、查看状态与增量输出、取消在途任务 |
| 文件操作 | `sftp_read`、`sftp_write`、`sftp_upload`、`sftp_upload_prepare` | 受控读取、写入和大文件上传；上传内容校验并使用一次性票据保护 |
| 监控与待办 | `get_host_monitor`、`list_ops_findings`、`get_ops_finding`、`triage_ops_finding` | 查询主机指标和自动巡检线索；MCP 可补充分析，但不能静默关闭告警 |
| 知识与自动化 | `recall_experience`、`evaluate_skills`、`runbook_dry_run`、`run_runbook` | 检索经审核的经验和技能、预演或执行参数化剧本；执行仍受策略、审批和审计约束 |

完整能力目录、内置 AI 助手、Web 终端、堡垒机治理、金库与备份等功能，以及规划中项目的状态边界，见[产品功能特性总览](docs/zh-CN/02-项目设计/02.3-产品功能特性总览.md)。

---

## 文档导航

- [文档目录与多语言约定](docs/文档目录与多语言约定.md)
- **02 项目设计**
  - [02.1 仓库与文档目录结构](docs/zh-CN/02-项目设计/02.1-仓库与文档目录结构.md)
  - [02.2 产品功能模块关系](docs/zh-CN/02-项目设计/02.2-产品功能模块关系.md)
  - [02.3 产品功能特性总览](docs/zh-CN/02-项目设计/02.3-产品功能特性总览.md)
- **03 快速开始**
  - [03.1 桌面端快速上手与 AI 客户端接入](docs/zh-CN/03-快速开始/03.1-桌面端快速上手.md)
  - [03.2 局域网多用户堡垒机部署](docs/zh-CN/03-快速开始/03.2-堡垒机部署指南.md)
- **04 运维功能**
  - [04.1 临时 sudo 审批与托管免密 sudo](docs/zh-CN/04-运维功能/04.1-临时提权审批指南.md)
  - [04.2 全加密备份与进程内热切换恢复](docs/zh-CN/04-运维功能/04.2-备份与恢复指南.md)
  - [04.3 服务凭据与 SSH 密钥库（规划中）](docs/zh-CN/04-运维功能/04.3-服务凭据与密钥库路线图.md)
- **05 安全**
  - [05.1 安全架构白皮书](docs/zh-CN/05-安全/05.1-安全架构白皮书.md)
  - [05.2 安全漏洞披露与下载校验](docs/zh-CN/05-安全/05.2-安全漏洞报告.md)
- **06 参考**
  - [06.1 常见问题与排障（FAQ）](docs/zh-CN/06-参考/06.1-常见问题与排障.md)


---

## 部分截图

![系统监控](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7g6f8.webp)


![web终端](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7timg.webp)

| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7vz56.webp)| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7xjzx.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7ydfr.webp)  |![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7z6nd.webp?2) |
| --- | --- | --- | --- |
| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq815qr.webp?2) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq80mer.webp)| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq81ubq.webp?2) | ![端口](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq82lj1.webp) |


![知识库和剧本](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7pr55.webp)

![审计日志](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7qpk7.webp)

![个人安全](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7rma7.webp)

## 致敬

本项目在设计过程中参考了 [reeve 工具](https://reeve.ruoyi.plus/) 的相关原理与思路，并从中获得灵感。在此向 reeve 致敬。

---

## 问题反馈

使用中遇到任何问题或功能建议，欢迎在本仓库提交 [Issue](https://github.com/SyncMeIn/ReeveGo/issues)。安全漏洞请优先按 [SECURITY.md](SECURITY.md) 指引私密报告。
