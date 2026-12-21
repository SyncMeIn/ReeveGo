# Reeve-Go

**Exploitez vos serveurs avec l’aide de l’IA, sans lui confier vos identifiants ni vos garde-fous.**

Reeve-Go est un **plan de contrôle des opérations par IA et bastion LAN, sans dépendance et distribué en binaire unique**, destiné aux agents de programmation tels que Claude Code, Cursor, Codex et Devin. Il s’interpose entre le client IA et les serveurs SSH : le modèle ne voit jamais les adresses IP réelles, mots de passe ou clés privées ; les actions à haut risque requièrent une approbation humaine ; les sorties sont expurgées ; et les opérations alimentent une chaîne d’audit chiffrée et détectant les altérations.

![File d’approbation](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7hy3y.webp?2)

> Ce dépôt est le centre officiel de distribution et d’aide de Reeve-Go. Il fournit des binaires précompilés multiplateformes ([Releases](https://github.com/SyncMeIn/ReeveGo/releases)), des scripts d’installation, des modèles de déploiement et la documentation.

**Langues :** [简体中文](README.md) | [English](README.en.md) | [日本語](README.ja.md) | Français | [Deutsch](README.de.md)

---

## Pourquoi choisir Reeve-Go ?

| Risque | SSH direct pour l’IA / MCP sans garde-fous | Plan de contrôle Reeve-Go |
| :--- | :--- | :--- |
| **Identifiants serveur** | Les mots de passe et clés peuvent apparaître dans les prompts ou la configuration client | Coffre chiffré AES-256-GCM ; **aucun identifiant en clair n’est transmis au modèle** ; IP et noms d’utilisateur isolés |
| **Commandes dangereuses** | `rm -rf /` ou la modification de `sudoers` peut être exécuté directement | **91 règles de blocage réparties sur trois niveaux de risque**, cinq modes de stratégie IA et verrou d’armement par groupe d’actifs |
| **Contrôle humain** | Les commandes risquées sont difficiles à examiner dans un terminal qui défile | Fenêtre native d’approbation avec coloration syntaxique (`Esc` pour refuser / `Ctrl+Enter` pour approuver) ou cartes WeCom, Feishu et DingTalk |
| **root / sudo** | Risque de perte de contrôle ou d’exposition du mot de passe | Approbation sudo ponctuelle `DANGEROUS` et règles `/etc/sudoers.d/` minimales gérées et validées par `visudo` |
| **Sorties sensibles** | Des secrets présents dans les journaux ou fichiers de configuration peuvent être renvoyés au modèle | Masquage en sortie des clés PEM, clés d’accès cloud, JWT, mots de passe DSN, jetons et secrets Webhook |
| **Auditabilité** | Les journaux texte peuvent être modifiés | **Chaîne d’audit HMAC-SHA256 détectant les altérations**, filtres, vérification hors ligne et archives chiffrées |
| **Opérations d’équipe** | Généralement limitées à un utilisateur local | Un binaire prend en charge le **mode bureau** et un **bastion LAN multi-utilisateur** (RBAC, revue SoD à deux personnes et TOTP) |

---

## Deux modes d’utilisation, un seul binaire

### 1. Mode bureau (développeurs individuels)
Lancez `reeve-go ui` en ligne de commande ou démarrez l’exécutable. Il reste dans la zone de notification et ouvre un espace Web local (icône bleue) avec une fenêtre native d’approbation au premier plan. Les clients IA se connectent via le pont sans mot de passe maître `reeve-go mcp`.

Consultez le [guide de démarrage rapide du bureau](docs/fr/03-Demarrage-rapide/03.1-Demarrage-rapide-du-bureau.md).

### 2. Mode bastion LAN (équipes de développement et d’exploitation)
Exécutez `reeve-go server` sous Linux pour fournir une console HTTPS multi-rôles, le point de terminaison Streamable HTTP standard `/mcp`, l’isolation des groupes d’actifs, la revue SoD à deux personnes, les notifications WeCom/Feishu/DingTalk et la restauration chiffrée à chaud dans le processus.

Consultez le [guide de déploiement du bastion](docs/fr/03-Demarrage-rapide/03.2-Deploiement-du-bastion-LAN.md).

---

## Installation rapide

### Linux / macOS
```bash
curl -fsSL https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.sh | sh
```

### Windows (PowerShell)
```powershell
irm https://raw.githubusercontent.com/SyncMeIn/ReeveGo/main/scripts/install.ps1 | iex
```

Vous pouvez aussi télécharger le binaire adapté depuis [GitHub Releases](https://github.com/SyncMeIn/ReeveGo/releases/latest), puis vérifier son intégrité avec `sha256sums.txt` :

```bash
sha256sum -c sha256sums.txt --ignore-missing
```

---

## Capacités MCP intégrées

| Scénario | Outils représentatifs | Capacités et garde-fous |
| :--- | :--- | :--- |
| Inventaire et diagnostic des hôtes | `list_servers`, `system_info`, `disk_usage`, `tail_log` | Liste les hôtes autorisés pour l’appelant et consulte le système et les journaux ; les sorties sensibles sont contrôlées et expurgées |
| Commandes SSH | `ssh_exec` | Chaque exécution passe par les stratégies, règles de commandes dangereuses, approbation et audit |
| Tâches longues asynchrones | `ssh_exec_async`, `ssh_job_list`, `ssh_job_poll`, `ssh_job_cancel` | Lance des tâches, récupère leur état et les sorties incrémentales, et annule les tâches en cours |
| Opérations sur fichiers | `sftp_read`, `sftp_write`, `sftp_upload`, `sftp_upload_prepare` | Lectures, écritures et téléversements volumineux contrôlés ; contenu vérifié et tickets à usage unique |
| Surveillance et constats | `get_host_monitor`, `list_ops_findings`, `get_ops_finding`, `triage_ops_finding` | Consulte les métriques et les constats d’inspection ; MCP peut compléter l’analyse, mais ne peut pas fermer silencieusement une alerte |
| Connaissances et automatisation | `recall_experience`, `evaluate_skills`, `runbook_dry_run`, `run_runbook` | Récupère les expériences et compétences validées, prévisualise ou exécute des Runbooks paramétrés ; l’exécution reste soumise aux stratégies, approbations et audits |

Pour le catalogue complet — assistant IA intégré, terminal Web, gouvernance du bastion, coffre, sauvegardes et limites des fonctions planifiées — consultez le [catalogue des fonctionnalités 02.3](docs/fr/02-Conception-du-projet/02.3-Catalogue-des-fonctionnalites.md).

---

## Documentation

- [Structure documentaire et localisation](docs/fr/Structure-documentaire-et-localisation.md)
- **02 Conception du projet**
  - [02.1 Structure du dépôt et de la documentation](docs/fr/02-Conception-du-projet/02.1-Structure-du-depot-et-de-la-documentation.md)
  - [02.2 Relations entre les fonctionnalités](docs/fr/02-Conception-du-projet/02.2-Relations-entre-les-fonctionnalites.md)
  - [02.3 Catalogue des fonctionnalités](docs/fr/02-Conception-du-projet/02.3-Catalogue-des-fonctionnalites.md)
- **03 Démarrage**
  - [03.1 Démarrage rapide du bureau et connexion du client IA](docs/fr/03-Demarrage-rapide/03.1-Demarrage-rapide-du-bureau.md)
  - [03.2 Déploiement du bastion LAN multi-utilisateur](docs/fr/03-Demarrage-rapide/03.2-Deploiement-du-bastion-LAN.md)
- **04 Exploitation**
  - [04.1 Approbation temporaire des privilèges et gestion de sudo](docs/fr/04-Exploitation/04.1-Approbation-temporaire-des-privileges-et-sudo.md)
  - [04.2 Sauvegarde chiffrée et restauration](docs/fr/04-Exploitation/04.2-Sauvegarde-chiffree-et-restauration.md)
  - [04.3 Identifiants de service et coffre de clés SSH (planifié)](docs/fr/04-Exploitation/04.3-Identifiants-de-service-et-coffre-SSH.md)
- **05 Sécurité**
  - [05.1 Architecture de sécurité](docs/fr/05-Securite/05.1-Architecture-de-securite.md)
  - [05.2 Signalement des vulnérabilités et vérification des téléchargements](docs/fr/05-Securite/05.2-Signalement-de-vulnerabilite-et-verification-des-telechargements.md)
- **06 Référence**
  - [06.1 FAQ et dépannage](docs/fr/06-Reference/06.1-FAQ-et-depannage.md)

## Captures d’écran

![Surveillance système](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7g6f8.webp)

![Terminal Web](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7timg.webp)

| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7vz56.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7xjzx.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7ydfr.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7z6nd.webp?2) |
| --- | --- | --- | --- |
| ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq815qr.webp?2) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq80mer.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq81ubq.webp) | ![](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq82lj1.webp) |

![Base de connaissances et Runbooks](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7pr55.webp)

![Journal d’audit](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7qpk7.webp)

![Sécurité personnelle](https://s.gqmg.com/https://oray.kainy.cn:38400/_upload/./content/temp/2026/12/mxq7rma7.webp)

## Remerciements

Le projet s’inspire notamment de certaines idées de l’[outil reeve](https://reeve.ruoyi.plus/). Nous tenons à lui rendre hommage.

## Retours

Pour toute question ou demande de fonctionnalité, ouvrez une [Issue](https://github.com/SyncMeIn/ReeveGo/issues). Signalez les vulnérabilités en privé selon la [politique de sécurité](docs/fr/05-Securite/05.2-Signalement-de-vulnerabilite-et-verification-des-telechargements.md).
