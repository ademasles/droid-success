---
title: "Projet MSDC : planning, contrat commun et fiches de tâches"
author: "Anton Demasles et Nadim Harrek"
date: "14 décembre 2026 (rendu du rapport le 21 décembre)"
---

Ce document organise le projet du 14 décembre 2026 au rendu du rapport, le lundi 21 décembre. Il contient les consignes, le calendrier, le contrat de travail commun, la description du dépôt git et une fiche par tâche. Il est versionné dans le dépôt sous `docs/plan.md`.

## 1. Consignes

Consignes de la professeure (14/12) :

- rapport à envoyer le lundi 21 décembre avant minuit, par courriel ;
- le nom des deux membres figure dans le nom du fichier PDF et en tête du rapport ;
- 8 à 15 pages hors annexes ; le code est en annexe ou dans un fichier séparé ;
- contenu : description du jeu de données et de la variable à expliquer ; tentatives de modélisation et évaluation de leur qualité ; modèle retenu et pourquoi ; courte interprétation des résultats ;

Points confirmés par Anton le 14/12 :

1. La soutenance a lieu le 4 janvier. Elle se prépare après le rendu, du 2 au 3 janvier.
2. Les deux ont R 4.5 ou plus, git et un compte GitHub.
3. Le rapport est construit avec la chaîne déjà utilisée pour les TP (knitr, pandoc, typst), sur la machine d'Anton.

## 2. Calendrier

| Date | Anton | Nadim | Jalon |
|---|---|---|---|
| Lun. 14/12 | T01 contrat, T03 données, appel de 15 min avec Nadim | T01 contrat, appel | Répartition validée, données publiées |
| Mar. 15/12 | T05 découpage, critère et `model_data()`, T09 décision sur les lignes | T04 installation (dont mixOmics), T06 description | Découpage, critère et lignes figés avant tout modèle |
| Mer. 16/12 | T09 description du manque, T11 régularisation | T07 tests multiples, T10 logistique | Section 1 du rapport en brouillon |
| Jeu. 17/12 | T11 fin, T14 GAM | T10 fin, T08 réduction de dimension | |
| Ven. 18/12 | T14 fin, T13 manque et modèle, T16 test | T08 fin, T18 reproductibilité | Gel du code le soir (tag `v1.0`) |
| Sam. 19/12 | T17 rapport | T17 rapport | Rapport complet en brouillon |
| Dim. 20/12 | T17 relecture croisée, T19 code en fichier séparé | T17 relecture croisée | Version presque finale |
| Lun. 21/12 | T17 dernières corrections, envoi à 20 h | T17 dernière lecture | Rapport envoyé avant minuit |
| 2/01 – 3/01 | T20 soutenance | T20 soutenance | Deux répétitions chronométrées |

Répartition : Anton porte les données, le manque, la régularisation, le GAM et l'évaluation finale. Nadim porte la description, les tests multiples, la logistique avec sélection et la réduction de dimension. Chaque tâche a un relecteur, qui est l'autre membre du binôme.

Le rapport s'écrit en même temps que l'analyse : une tâche n'est finie que si son paragraphe est écrit. Le samedi 19/12 sert à assembler et à couper, pas à rédiger à partir de rien.

Si on prend du retard, on coupe dans cet ordre :

1. la sPLS-DA (on garde la PLS-DA) ;
2. le GAM réduit à deux ou trois effets lisses ;
3. les tests multiples, résumés en un tableau en annexe.

On ne coupe jamais : T05 découpage, T09 étude du manque, T10 et T11 modèles logistiques, T16 évaluation sur le test, la section sur le modèle retenu.

L'inférence de réseaux est abandonnée : elle ne répond à aucune des trois rubriques demandées.

## 3. Contrat commun

Ce contrat est signé par les deux membres le 14/12 au soir. Il est copié dans le dépôt sous `CONTRIBUTING.md`. Une règle ne change que si les deux sont d'accord, et le changement est noté dans `docs/decisions.md`.

### Contenu

- On n'utilise que des méthodes et des formules du cours. Quand on cite une formule dans le rapport, on note la diapositive d'où elle vient. Si une notion n'est pas dans le cours, on ne l'ajoute pas.
- On n'ajoute pas d'analyse en dehors des questions de la fiche du projet.
- Le rapport est écrit par nous. Chacun note au fil du projet les tâches où il a utilisé une IA, pour la section du rapport prévue à cet effet.
- Le rapport est en français, en phrases courtes. Le code, les noms de variables et les messages de commit sont en anglais.

### Code R

- Style tidyverse, vérifié par `lintr` et mis en forme par `styler`. Indentation de 2 espaces, lignes de 100 caractères au plus.
- Noms en `snake_case`. Une fonction réutilisée va dans `R/`. Un script d'analyse va dans `analyses/`, numéroté dans l'ordre d'exécution.
- Pas de `setwd()`, pas de chemin absolu, pas de `install.packages()` dans un script. Les chemins viennent de `config.yml`.
- La graine vient de `config.yml` (`seed: 42`). Chaque script l'appelle une fois, au début.
- Les paquets sont figés par `renv`. Un nouveau paquet s'ajoute avec `renv::install()` puis `renv::snapshot()`, dans la même pull request que le code qui l'utilise.
- Un script d'analyse lit les données préparées, calcule, puis enregistre ses résultats dans `resultats/` (fichiers `.rds`) et ses figures dans `figures/`. Le rapport ne fait aucun calcul long : il lit ces fichiers.
- Aucun chiffre n'est tapé à la main dans le rapport. Il vient d'un code R en ligne.

### Données

- Aucune donnée dans git. Le jeu complet est publié une fois comme pièce jointe d'une release GitHub (`donnees-v1`). Son empreinte SHA-256 est dans `config.yml`, et le chargement s'arrête si le fichier ne correspond pas. Le dépôt est public : le script télécharge le fichier directement, sans compte.
- Les données brutes ne sont jamais modifiées. Toute transformation passe par `R/donnees.R`.
- Le découpage entre apprentissage et test est figé le 15/12, avant tout modèle. Les fichiers qui le décrivent sont versionnés.
- L'échantillon de test est évalué une seule fois, le 18/12 au soir, avec les modèles déjà choisis. Personne ne l'ouvre avant.
- `reward_sum` et `instr_present` ne sont jamais des variables explicatives. L'opérateur, le lieu et la scène non plus : ils servent au découpage. Un test automatique le vérifie.
- Tous les modèles utilisent les mêmes lignes et les mêmes variables, données par `model_data()`.
- Tous les modèles sont comparés avec le même critère, fixé dans T05, et au modèle constant.

### Git et GitHub

- `main` est protégée : on n'y pousse jamais directement. Chaque tâche a sa branche, nommée `prenom/tache`, par exemple `nadim/t07-tests-multiples`.
- Une pull request par tâche. L'autre membre la relit (délai plus bas). Les tests automatiques doivent passer. On fusionne en « squash ».
- Messages de commit courts, à l'impératif, en anglais, avec le numéro de tâche : `T07: add Holm and BH adjustments`.
- Une issue GitHub par fiche de tâche, avec son responsable et son échéance. Un jalon GitHub par jalon du calendrier.
- Avant de pousser : `styler`, `lintr` et `testthat` passent en local (`Rscript verifier.R`). `pre-commit` le fait à chaque commit ; si son installation bloque sous Windows, on s'en passe : la CI fait foi.

### Communication et délais

- Canal unique pour le projet (à choisir le 14/12, par exemple WhatsApp ou Discord). Ce qui est décidé est noté dans `docs/decisions.md`, avec la date.
- Points d'étape de 15 minutes en visio les 16/12, 18/12 et 20/12 à 18 h. Les autres jours, un message le soir : fait, à faire, bloqué.
- Une pull request est relue dans les 3 heures. Passé ce délai, son auteur la fusionne si la CI passe, et la relecture se fait après coup.
- Qui prévoit d'être en retard sur une échéance le dit dès qu'il le sait, avec une nouvelle date.
- Une tâche est finie quand ses critères de fin sont remplis, que sa pull request est fusionnée et que son paragraphe du rapport est écrit.

## 4. Dépôt git

Dépôt GitHub public `droid-success` (<https://github.com/ademasles/droid-success>), créé par Anton, avec Nadim comme collaborateur. Le squelette y est poussé et la CI passe. Il a été testé : `verifier.R` passe (19 tests) sur l'échantillon, et le chargement du jeu complet donne 95 603 démonstrations, 74 variables quantitatives et une empreinte conforme.

```
droid-success/
├── README.md              objet, installation, commandes pour tout reproduire
├── CONTRIBUTING.md        le contrat commun
├── config.yml             chemins, graine, paramètres partagés
├── renv.lock              versions exactes des paquets
├── verifier.R             styler + lintr + testthat
├── run_all.R              exécute analyses/ dans l'ordre
├── R/                     fonctions : téléchargement, chargement, contrôles
├── analyses/              01_description.R, 02_tests_multiples.R, ...
├── splits/                operateurs_test.txt, plis_cv.csv (versionnés)
├── tests/testthat/        tests sur un petit échantillon versionné
├── rapport/               rapport.Rmd, sections/*.Rmd (une par section), build.R
├── soutenance/            diapositives
├── docs/                  plan.md, decisions.md, resultats.md
├── data/                  ignoré par git
├── resultats/             ignoré par git, recalculable
└── figures/               ignoré par git, recalculable
```

Règles du dépôt :

- `.gitignore` exclut `data/`, `resultats/`, `figures/`, les caches de knitr, `.Rhistory`, `.RData`, `renv/library/` et les fichiers `.env`.
- Le rapport est découpé en un fichier enfant par section (`rapport/sections/`). Chacun écrit dans les siens, ce qui évite les conflits git.
- `.gitattributes` force les fins de ligne LF : nous travaillons sous Windows et les différences de fin de ligne rendent les diff illisibles.
- `pre-commit` refuse les fichiers de plus de 2 Mo et lance `styler` et `lintr`.
- GitHub Actions lance `lintr` et `testthat` à chaque pull request, sur l'échantillon versionné de 1 000 lignes (`tests/testthat/fixtures/droid_echantillon.csv`). Le jeu complet n'est pas nécessaire pour la CI.
- La release `donnees-v1` contient `droid_complet.csv.gz` (26 Mo), son empreinte et le dictionnaire des données.
- Au gel du code (18/12), tag `v1.0`. La release `v1.0` contient ensuite le rapport PDF.

## 5. Fiches de tâches

Chaque fiche donne l'objectif, les entrées, les sorties, le chapitre du cours, le responsable, le relecteur, l'échéance et les critères de fin. Une fiche devient une issue GitHub. L'ancienne T12 (PLS-DA) est fusionnée dans T08, et T15 (réseau) est abandonnée.

### T00. Consignes de la séance du 14/12

- Fait le 14/12 : consignes notées en section 1.
- Hypothèses confirmées par Anton le 14/12 ; rendu avant minuit le 21/12.

### T01. Contrat commun

- Objectif : se mettre d'accord sur les règles de la section 3.
- Responsables : Anton propose, Nadim relit. Échéance : 14/12 au soir.
- Sorties : `CONTRIBUTING.md` approuvé, canal de communication choisi.
- Fin : les deux ont approuvé la pull request qui modifie `CONTRIBUTING.md`, ou ont écrit « d'accord » sur l'issue.

### T02. Création du dépôt

- Fait le 14/12 : dépôt public, squelette poussé, CI verte.
- Reste (Anton, 14/12) : ajouter Nadim, protéger `main` (CI obligatoire, pas de poussée directe), `renv::init()` puis `renv::snapshot()` et commit de `renv.lock`, créer les issues de ces fiches.

### T03. Publication des données

- Objectif : chacun obtient exactement le même jeu, sans le mettre dans git.
- Responsable : Anton. Relecteur : Nadim. Échéance : 14/12.
- Déjà fait : `R/donnees.R` (téléchargement, vérification de l'empreinte SHA-256, types, contrôles, cache `data/droid.rds`), échantillon versionné de 1 000 lignes, 19 tests.
- Reste : créer la release `donnees-v1` avec `droid_complet.csv.gz`, le fichier exact de `projet/donnees/` (sinon l'empreinte ne correspond pas), et le dictionnaire des données.
- Fin : `Rscript analyses/00_preparer_donnees.R` affiche 95 603 démonstrations sur les deux machines.

### T04. Installation chez Nadim

- Responsable : Nadim. Échéance : 15/12 à midi.
- Sorties : clone, `renv::restore()`, `Rscript verifier.R` qui passe, données chargées. Installer tout de suite glmnet, mgcv et mixOmics (Bioconductor, via `BiocManager`) pour repérer un problème d'installation le premier jour.
- Fin : Nadim ouvre une première pull request (par exemple une correction du README) qui passe la CI.

### T05. Découpage apprentissage, test et plis

- Objectif : un échantillon de test et des plis de validation croisée qui respectent la dépendance entre démonstrations d'un même opérateur.
- Responsable : Anton. Relecteur : Nadim. Échéance : 15/12.
- Chapitre : sélection de modèle (validation croisée).
- Méthode : on tire les opérateurs dans un ordre aléatoire (graine du `config.yml`) et on les met dans le test tant que le test reste sous 20 % des démonstrations et que chaque laboratoire garde au moins un opérateur en apprentissage (GuptaLab n'en a qu'un). Le reste est réparti en 5 plis par opérateur, de tailles proches.
- Critère commun, fixé ici pour tous les modèles : la déviance de validation croisée (l'entropie croisée du cours) et l'AUC (comme en TP3), à vérifier sur les slides. Le taux d'erreur seul ne suffit pas : prédire « succès » partout donne déjà 17,5 % d'erreur. Chaque tableau compare au modèle constant.
- `model_data()` (déjà dans `R/donnees.R`) donne à tous les modèles les mêmes lignes (choix de T09) et les mêmes variables (74 quantitatives, laboratoire, catégorie de tâche).
- Sorties : `splits/operateurs_test.txt`, `splits/plis_cv.csv`, tableau qui compare les plis et le test (taille, taux de succès, laboratoires), `R/evaluation.R` avec le critère et le modèle constant.
- Fin : fusionné dans `main` le 15/12 au soir, avant toute pull request de modélisation ; un test vérifie qu'aucun opérateur n'est à la fois en apprentissage et en test, et que chaque laboratoire est présent en apprentissage.

### T06. Description des données

- Objectif : la rubrique « descriptif du jeu de données et de la variable à expliquer ».
- Responsable : Nadim. Relecteur : Anton. Échéance : 15/12.
- Entrées : `load_data()`, jeu d'apprentissage seulement.
- Sorties : `analyses/01_description.R` ; effectifs et taux de succès par laboratoire et catégorie de tâche ; distributions de quelques indicateurs globaux selon le succès ; corrélations des 74 variables ; démonstrations immobiles.
- Fin : section 1 du rapport en brouillon, deux pages et trois figures au plus.

### T07. Tests multiples

- Objectif : quelles variables quantitatives diffèrent entre succès et échec, en contrôlant les erreurs.
- Responsable : Nadim. Relecteur : Anton. Échéance : 16/12.
- Chapitre : tests multiples (FWER, FDR).
- Méthode : un test par variable (74 tests), correction de Bonferroni ou Holm pour le FWER et de Benjamini-Hochberg pour le FDR. Avec environ 76 000 démonstrations d'apprentissage, presque tout sera significatif : on présente aussi la taille des différences.
- Sorties : `analyses/02_tests_multiples.R`, tableau des p-valeurs brutes et corrigées.
- Fin : un paragraphe dans la section 1, le tableau complet en annexe.

### T08. Réduction de dimension

- Objectif : résumer les 74 variables et voir si succès et échec se séparent.
- Responsable : Nadim. Relecteur : Anton. Échéance : 18/12.
- Chapitre : réduction de dimension.
- Méthode : ACP normée (éboulis, cercle des corrélations du premier plan) ; puis `mixOmics::plsda` comme modèle de classement, évalué sur les plis de T05 ; `splsda` si le temps le permet. Sur un sous-échantillon d'apprentissage si le calcul l'impose (taille notée dans `config.yml`).
- Sorties : `analyses/03_reduction_dimension.R`, erreur de validation croisée de la PLS-DA.
- Fin : un paragraphe dans la section 2, avec la PLS-DA dans le tableau comparatif.

### T09. Étude du manque

- Objectif : décrire le mécanisme du manque de `task_category` et de `lab`, et décider quelles démonstrations entrent dans les modèles.
- Responsable : Anton. Relecteur : Nadim. Échéances : décision sur les lignes le 15/12 au soir, description le 16/12.
- Décision recommandée (déjà codée par défaut dans `model_data()`) : cas complets sur le laboratoire et la catégorie de tâche pour l'analyse principale. Pas de modalité « manquant » : notre rattachement aux fiches d'origine utilise le succès comme clé, donc le manque porte en partie l'information du succès. Cela garde 69 182 démonstrations (80,1 % de succès). T13 vérifie l'effet de ce choix.
- Chapitre : données manquantes.
- Méthode : motifs de manque, taux de succès et variables de trajectoire selon le manque, régression logistique de l'indicateur de manque. On sépare d'abord le manque dû à notre appariement (fiche d'origine absente ou ambiguë) du reste, car ils n'ont pas le même mécanisme.
- Sorties : `analyses/04_manque.R`, une figure, une conclusion sur MCAR, MAR ou MNAR.
- Fin : le choix des lignes est dans `model_data()` et dans `docs/decisions.md` le 15/12 ; un paragraphe dans la section 1 le 16/12.

### T10. Régression logistique et sélection de modèle

- Objectif : un modèle logistique interprétable.
- Responsable : Nadim. Relecteur : Anton. Échéance : 17/12.
- Chapitre : sélection de modèle (AIC, BIC, validation croisée).
- Entrées : apprentissage, plis de T05, choix de T09.
- Méthode : modèle constant, puis modèle avec laboratoire et catégorie de tâche seuls, puis ajout des variables de trajectoire ; sélection pas à pas par AIC et par BIC ; critère de T05 sur les plis de T05. Les variables sont très corrélées (position et commande presque identiques) : la sélection pas à pas sera instable, à dire dans le rapport.
- Sorties : `analyses/05_logistique.R`, tableau des modèles et de leurs critères.
- Fin : un paragraphe dans la section 2 et une ligne par modèle dans le tableau comparatif.

### T11. Régression logistique régularisée

- Objectif : ridge, lasso et elastic-net sur les 74 variables et les facteurs. Avec 76 000 lignes pour 74 variables, on n'est pas en grande dimension : l'intérêt attendu est de gérer la corrélation entre variables, pas de gagner en prédiction. Le rapport le dit.
- Responsable : Anton. Relecteur : Nadim. Échéance : 17/12.
- Chapitre : régularisation.
- Méthode : `glmnet` avec `family = "binomial"`, variables centrées réduites, choix de lambda par `cv.glmnet` avec `foldid` tiré des plis de T05 ; quelques valeurs de alpha pour l'elastic-net ; chemins de régularisation ; variables gardées par le lasso.
- Sorties : `analyses/06_regularisation.R`, une figure de validation croisée, modèle retenu sauvé.
- Fin : un paragraphe dans la section 2 et trois lignes dans le tableau comparatif.

### T13. Manque et modèle retenu

- Objectif : vérifier que le traitement du manque ne change pas les conclusions.
- Responsable : Anton. Relecteur : Nadim. Échéance : 18/12.
- Chapitre : données manquantes.
- Méthode : modèle de T11 sur les cas complets, puis avec une imputation du cours (une seule méthode) ; comparaison des coefficients et de l'erreur de validation croisée.
- Fin : un paragraphe dans la section 2, trois phrases au plus pour la conclusion.

### T14. GAM

- Objectif : tester des effets non linéaires.
- Responsable : Anton. Relecteur : Nadim. Échéance : 18/12.
- Chapitre : modèles additifs.
- Méthode : `mgcv` avec `family = binomial` (`gam` sur un sous-échantillon d'apprentissage si le calcul est trop long ; `bam` seulement s'il est dans le cours), effets lisses de trois à cinq variables retenues par T10 et T11, effet aléatoire du laboratoire (`bs = "re"`), vérification par `gam.check`, comparaison par AIC et en validation croisée avec le modèle linéaire.
- Sorties : `analyses/07_gam.R`, une figure des effets lisses.
- Fin : un paragraphe dans la section 2 et une ligne dans le tableau comparatif.

### T16. Évaluation sur l'échantillon de test

- Objectif : mesurer une seule fois les modèles candidats sur des opérateurs jamais vus.
- Responsable : Anton. Relecteur : Nadim. Échéance : 18/12 au soir, après le gel du code.
- Entrées : modèles de T08, T10, T11 et T14 ; `splits/operateurs_test.txt`.
- Sorties : `analyses/08_test.R`, le tableau comparatif final (validation croisée et test, modèle constant compris), avec et sans les 1 207 démonstrations immobiles, qui se classent trivialement.
- Fin : tableau dans la section 3. On ne change plus aucun modèle après cette étape.

### T17. Rapport

- Objectif : le rapport demandé, construit depuis le dépôt.
- Responsable : Anton (assemblage et envoi). Chacun écrit les paragraphes de ses tâches.
- Fichier : `Demasles_Harrek_rapport_MSDC.pdf`, avec les deux noms en tête.
- Plan et pages (cible 12, maximum 15 hors annexes) :
  1. Données et variable à expliquer (3 p.) : source, unité, succès, variables, fuites exclues, manque, découpage par opérateur, premiers constats et tests multiples ;
  2. Tentatives de modélisation et évaluation (5 p.) : protocole d'évaluation, logistique avec AIC et BIC, ridge, lasso, elastic-net, PLS-DA, GAM, effet du traitement du manque ;
  3. Modèle retenu et pourquoi (2 p.) : tableau comparatif, choix, résultat sur le test ;
  4. Interprétation (1 p.) : variables qui comptent et sens de leur effet ;
  5. Limites (0,5 p.) : variables mesurées sur toute la démonstration (on distingue, on ne prédit pas à l'avance), succès déclaré, manque lié au rattachement ;
  6. Usage de l'IA (0,5 p.) : tâches concernées, ce que nous avons vérifié nous-mêmes ;
  - Annexes : tableau des tests multiples, dictionnaire des variables.
- Échéances : brouillon complet le 19/12, relecture croisée le 20/12, version finale et envoi le 21/12 vers 20 h, pour garder une marge avant minuit.
- Fin : `rapport/build.R` produit le PDF depuis un clone propre ; aucun chiffre tapé à la main ; entre 8 et 15 pages hors annexes.

### T18. Vérification de reproductibilité

- Objectif : le dépôt se reproduit sur une autre machine.
- Responsable : Nadim. Échéance : 18/12 au soir.
- Méthode : nouveau clone, `renv::restore()`, `Rscript run_all.R`.
- Fin : mêmes résultats que chez Anton, tag `v1.0` posé.

### T19. Code en fichier séparé

- Objectif : le code rendu avec le rapport.
- Responsable : Anton. Échéance : 20/12.
- Sorties : `Demasles_Harrek_code_MSDC.R`, qui rassemble les scripts d'`analyses/` dans l'ordre, et le lien vers le dépôt dans le rapport.
- Fin : le fichier s'exécute de bout en bout après `analyses/00_preparer_donnees.R`.

### T20. Soutenance

- Objectif : présentation et réponses prêtes pour le 4/01 (si la date est confirmée).
- Responsables : les deux. Échéances : diapositives le 2/01, deux répétitions chronométrées le 3/01.
- Questions probables à préparer : critère d'évaluation et modèle constant, pourquoi l'opérateur n'est pas une variable, choix du découpage par opérateur, fuites, mécanisme du manque, choix de lambda, lecture d'un effet lisse, usage de l'IA.

## 6. Le projet est fini quand

- Le rapport respecte les consignes de la section 1 et il est envoyé le 21/12.
- Un clone propre reproduit tous les résultats et le rapport avec les commandes du README.
- L'échantillon de test n'a été évalué qu'une fois.
- Le tag `v1.0` existe.
