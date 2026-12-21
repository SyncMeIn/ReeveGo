# Documentation Structure and Localization

**Languages:** [简体中文](../../README.md) | English | [日本語](../../README.ja.md) | [Français](../../README.fr.md) | [Deutsch](../../README.de.md)

This page explains the reading order, chapter numbering, and multilingual layout. The root `README.en.md` is the English overview (chapter 01). All locales preserve the same chapter numbers; chapter-directory names and Markdown filenames use the target language.

## Reading order

The documentation proceeds from overview to detail and from onboarding to deeper topics:

| Chapter | Content | Audience |
| --- | --- | --- |
| 01 | Project overview: root `README.<locale>.md` | Everyone |
| 02 | Project design: repository scope, documentation structure, feature relationships, and feature catalog | New contributors, reviewers, product readers |
| 03 | Getting started: desktop and bastion deployment | First-time users |
| 04 | Operations: sudo, backup/restore, and planned service credentials | Administrators and operators |
| 05 | Security: architecture and vulnerability reporting | Security reviewers and reporters |
| 06 | Reference: FAQ and troubleshooting | Everyone |

Start with chapter 01. Choose chapter 03 for setup; read chapter 02 to understand scope and feature boundaries; continue to chapters 04–06 for operational and security details.

## Language directories

The source language uses `zh-CN`; translations use their language codes (`en`, `ja`, `fr`, `de`). Each locale translates chapter-directory and file names while preserving chapter numbers for direct comparison.

```text
README.md                         # Chinese overview
README.en.md                      # English overview
README.ja.md                      # Japanese overview
README.fr.md                      # French overview
README.de.md                      # German overview
docs/
├── Documentation-Structure-and-Localization.md
├── zh-CN/
├── en/
├── ja/
├── fr/
└── de/
```

The root `SECURITY.md` remains the English policy entry point required by GitHub. Translated policies are maintained in each locale's `05-Security/` directory.

## Numbering and translation rules

- Top-level chapters use two-digit numbers followed by topic names in the target language, such as `02-Project-Design` and `03-Getting-Started`.
- Subchapters inherit the chapter prefix, such as `02.1-Repository-and-Documentation-Structure.md`.
- Keep chapter numbers identical across locales. Translate both chapter-directory names and Markdown filenames.
- Keep conventional root filenames such as `README.md`, `SECURITY.md`, and `CHANGELOG.md`.
- Update the root README, this index, and relative links whenever pages are added, split, or moved.
- Preserve commands, configuration keys, MCP tool names, policy enum values, and code samples. Security guarantees and planned/not-yet-released labels must match the Chinese source.
