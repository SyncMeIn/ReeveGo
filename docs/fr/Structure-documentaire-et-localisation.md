# Structure documentaire et localisation

**Langues :** [简体中文](../../README.md) | [English](../../README.en.md) | [日本語](../../README.ja.md) | Français | [Deutsch](../../README.de.md)

Cette page présente l’ordre de lecture, la numérotation des chapitres et l’organisation multilingue. Le fichier racine `README.fr.md` est la présentation française (chapitre 01). Toutes les langues conservent les mêmes numéros de chapitre ; les répertoires et noms de fichiers Markdown sont traduits.

## Ordre de lecture

La documentation progresse de la vue d’ensemble aux détails, puis de la prise en main aux sujets avancés.

| Chapitre | Contenu | Public |
| --- | --- | --- |
| 01 | Présentation du projet : `README.<locale>.md` à la racine | Tous |
| 02 | Conception : périmètre du dépôt, structure documentaire, relations et catalogue des fonctionnalités | Nouveaux contributeurs, réviseurs, lecteurs produit |
| 03 | Démarrage : poste de travail et déploiement du bastion | Nouveaux utilisateurs |
| 04 | Exploitation : sudo, sauvegarde/restauration, identifiants planifiés | Administrateurs et opérateurs |
| 05 | Sécurité : architecture et signalement des vulnérabilités | Équipe sécurité et chercheurs |
| 06 | Référence : FAQ et dépannage | Tous |

Commencez par le chapitre 01. Consultez le chapitre 03 pour l’installation, le chapitre 02 pour comprendre le périmètre, puis les chapitres 04–06 pour les détails opérationnels et de sécurité.

## Répertoires de langue

La source chinoise utilise `zh-CN`; les traductions utilisent `en`, `ja`, `fr` et `de`. Chaque langue traduit les noms des répertoires de chapitre et des fichiers tout en conservant les numéros pour faciliter la comparaison.

```text
README.md                         # Présentation chinoise
README.en.md / README.ja.md       # Présentations anglaise et japonaise
README.fr.md / README.de.md       # Présentations française et allemande
docs/
├── Structure-documentaire-et-localisation.md
├── zh-CN/
├── en/
├── ja/
├── fr/
└── de/
```

Le `SECURITY.md` racine reste l’entrée anglaise de la politique GitHub. Les politiques traduites se trouvent dans `05-Securite/` de chaque langue.

## Numérotation et règles de traduction

- Les chapitres de premier niveau utilisent deux chiffres et un thème dans la langue cible, par exemple `02-Conception-du-projet` et `03-Demarrage-rapide`.
- Les sous-chapitres reprennent le préfixe, avec un nom de fichier dans la langue cible, par exemple `02.1-Structure-du-depot-et-de-la-documentation.md`.
- Conservez les numéros de chapitre ; traduisez les noms des répertoires et des fichiers Markdown.
- Gardez les noms conventionnels à la racine : `README.md`, `SECURITY.md` et `CHANGELOG.md`.
- Après tout ajout, découpage ou déplacement, mettez à jour le README racine, cet index et les liens relatifs.
- Ne traduisez pas les commandes, clés de configuration, noms d’outils MCP, valeurs d’énumération ni exemples de code. Les garanties de sécurité et mentions « planifié/non publié » doivent rester conformes à la source chinoise.
