# droid-success

Qu'est-ce qui distingue un épisode robotique réussi d'un échec ?
Projet du cours « Statistics for high dimensional data » (A. Gégout-Petit, M2 IMSD), Anton Demasles et Nadim Harrek. Rapport rendu le 21 décembre 2026, soutenance prévue le 4 janvier 2027.

Données : DROID 1.0.1 (Khazatsky et al., RSS 2024), 95 603 épisodes, 74 variables de trajectoire, plus le laboratoire et la catégorie de tâche. Le dictionnaire des données est joint à la release `data-v1`.

## Installation

Il faut R 4.5 ou plus et git. Pour le rapport : pandoc 3.8 ou plus et typst.

```r
install.packages("renv")   # une seule fois
renv::restore()            # installe les versions de renv.lock
```

`pre-commit` (une fois après le clone) : `uvx pre-commit install`, ou `pip install pre-commit` puis `pre-commit install`.

## Commandes

| Commande | Effet |
|---|---|
| `Rscript analyses/00_preparer_donnees.R` | Télécharge les données, vérifie l'empreinte, met le jeu typé en cache dans `data/` |
| `Rscript verifier.R` | styler, lintr et tests, comme la CI |
| `Rscript run_all.R` | Toutes les analyses dans l'ordre ; résultats dans `resultats/`, figures dans `figures/` |
| `Rscript analyses/09_test.R` | Évaluation unique sur le test ; ne tourne que si `final_model` est rempli dans `config.yml` |
| `Rscript rapport/build.R` | Le rapport `rapport/Demasles_Harrek_rapport_MSDC.pdf` et le code `rapport/Demasles_Harrek_code_MSDC.R`, à partir de `resultats/` |

Sous Windows, si `Rscript` n'est pas dans le PATH, ouvrir R dans le dossier du dépôt et faire `source("verifier.R")`.

## Organisation

| Dossier | Contenu |
|---|---|
| `R/` | Fonctions partagées : configuration, téléchargement, chargement, contrôles |
| `analyses/` | Un script numéroté par tâche, exécuté par `run_all.R` |
| `splits/` | Opérateurs du test et plis de validation croisée, figés le 16/12 |
| `tests/testthat/` | Tests, sur un échantillon versionné de 1 000 épisodes |
| `rapport/`, `soutenance/` | Rapport et diapositives |
| `docs/` | Planning (`plan.md`), décisions datées (`decisions.md`) |
| `data/`, `resultats/`, `figures/` | Ignorés par git, recalculables |

## Règles

Voir `CONTRIBUTING.md`. En bref : pas de données dans git, une branche et une pull request relue par tâche, l'échantillon de test n'est évalué qu'une fois, `reward_sum` et `instr_present` ne sont jamais des variables explicatives.
