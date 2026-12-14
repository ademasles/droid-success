---
title: "Projet MSDC : planning, contrat commun et fiches de tâches"
author: "Anton Demasles et Nadim Harrek"
date: "14 décembre 2026"
---

Ce document organise le projet du 14 décembre 2026 à la soutenance du 4 janvier 2027. Il contient le calendrier, le contrat de travail commun, la description du dépôt git et une fiche par tâche. Il sera copié dans le dépôt sous `docs/plan.md` et tenu à jour.

## 1. Hypothèses

Ces points ne sont pas confirmés. Chacun change le planning s'il est faux.

1. Le rapport et le code R sont rendus le 4 janvier, au plus tard au moment de la soutenance.
2. La soutenance dure environ 15 minutes, suivies de questions.
3. Pas de travail du 24 au 26 décembre, ni le 31 décembre et le 1er janvier.
4. La professeure valide le sujet DROID à la séance du 14/12. Sinon, on applique la tâche T00.
5. Les deux ont R 4.5 ou plus, git, un compte GitHub et la ligne de commande GitHub (`gh`), connectée une fois avec `gh auth login`.
6. Le rapport est construit avec la chaîne déjà utilisée pour les TP (knitr, pandoc, typst). Il suffit que la machine d'Anton sache le construire.

## 2. Calendrier

| Date | Anton | Nadim | Jalon |
|---|---|---|---|
| Lun. 14/12 | T00 séance, T01 contrat, T02 dépôt | T01 contrat | Contrat signé |
| Mar. 15/12 | T03 données | T04 installation | Les deux machines lancent les tests |
| Mer. 16/12 | T05 découpage test et plis | T06 description | Découpage figé, avant toute modélisation |
| Jeu. 17/12 – Ven. 18/12 | T09 étude du manque | T06 fin, T07 tests multiples | |
| Sam. 19/12 – Dim. 20/12 | T11 régularisation | T08 ACP | Point d'étape 1 (dim. soir) |
| Lun. 21/12 – Mar. 22/12 | T11 fin | T10 logistique et sélection | |
| Mer. 23/12 | Tampon (matin), point d'étape 2 | Tampon (matin), point d'étape 2 | Sections 1 à 4 du rapport en brouillon |
| 24/12 – 26/12 | Pause | Pause | |
| Dim. 27/12 – Lun. 28/12 | T13 imputation | T12 PLS-DA et sPLS-DA | |
| Mar. 29/12 | T14 GAM | T15 réseau (facultatif) | Rapport complet en brouillon |
| Mer. 30/12 | T16 évaluation sur le test, T17 assemblage | T18 vérification de reproductibilité, relecture | Gel du code (tag `v1.0`) |
| 31/12 – 01/01 | Pause | Pause | |
| Sam. 02/01 | T17 rapport final | T19 diapositives | Rapport final |
| Dim. 03/01 | T20 répétition, tampon | T20 répétition, tampon | Deux répétitions chronométrées |
| Lun. 04/01 | Soutenance | Soutenance | |

Répartition : Anton porte les données, le manque, la régularisation, l'imputation et le GAM. Nadim porte la description, les tests multiples, l'ACP, la logistique avec sélection, la PLS-DA et le réseau. Chaque tâche a un relecteur, qui est l'autre membre du binôme.

Si on prend du retard, on coupe dans cet ordre :

1. T15 réseau ;
2. le réglage de la sPLS-DA (on garde la PLS-DA) ;
3. l'imputation multiple (on garde cas complets contre une imputation simple).

On ne coupe jamais : T05 découpage, T09 étude du manque, T10 et T11 modèles logistiques, T16 évaluation sur le test.

## 3. Contrat commun

Ce contrat est signé par les deux membres le 14/12. Il est copié dans le dépôt sous `CONTRIBUTING.md`. Une règle ne change que si les deux sont d'accord, et le changement est noté dans `docs/decisions.md`.

### Contenu

- On n'utilise que des méthodes et des formules du cours. Quand on cite une formule dans le rapport, on note la diapositive d'où elle vient. Si une notion n'est pas dans le cours, on ne l'ajoute pas.
- On n'ajoute pas d'analyse en dehors des questions de la fiche du projet.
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

- Aucune donnée dans git. Le jeu complet est publié une fois comme pièce jointe d'une release GitHub (`donnees-v1`). Son empreinte SHA-256 est dans `config.yml`, et le chargement s'arrête si le fichier ne correspond pas. Le dépôt étant privé, le téléchargement passe par `gh`.
- Les données brutes ne sont jamais modifiées. Toute transformation passe par `R/donnees.R`.
- Le découpage entre apprentissage et test est figé le 16/12, avant tout modèle. Les fichiers qui le décrivent sont versionnés.
- L'échantillon de test est évalué une seule fois, le 30/12, avec les modèles déjà choisis. Personne ne l'ouvre avant.
- `reward_sum` et `instr_present` ne sont jamais des variables explicatives. Un test automatique le vérifie.

### Git et GitHub

- `main` est protégée : on n'y pousse jamais directement. Chaque tâche a sa branche, nommée `prenom/tache`, par exemple `nadim/t07-tests-multiples`.
- Une pull request par tâche. L'autre membre la relit et l'approuve. Les tests automatiques doivent passer. On fusionne en « squash ».
- Messages de commit courts, à l'impératif, en anglais, avec le numéro de tâche : `T07: add Holm and BH adjustments`.
- Une issue GitHub par fiche de tâche, avec son responsable et son échéance. Un jalon GitHub par jalon du calendrier.
- Avant de pousser : `styler`, `lintr` et `testthat` passent en local (`Rscript verifier.R`). `pre-commit` le fait à chaque commit ; si son installation bloque sous Windows, on s'en passe : la CI fait foi.

### Communication et délais

- Canal unique pour le projet (à choisir le 14/12, par exemple WhatsApp ou Discord). Ce qui est décidé est noté dans `docs/decisions.md`, avec la date.
- Points d'étape de 30 minutes en visio : 20/12, 23/12, 29/12 et 2/01, à 18 h. On y passe en revue les issues ouvertes.
- Une pull request est relue dans les 24 heures.
- Qui prévoit d'être en retard sur une échéance le dit au moins 24 heures avant, avec une nouvelle date.
- Une tâche est finie quand ses critères de fin sont remplis, que sa pull request est fusionnée et que son paragraphe du rapport est écrit.

## 4. Dépôt git

Dépôt GitHub privé `droid-success`, créé par Anton, avec Nadim comme collaborateur. Un squelette prêt à copier est dans `projet/depot/`. Il a été testé : `verifier.R` passe (13 tests) sur l'échantillon, et le chargement du jeu complet donne 95 603 démonstrations, 74 variables quantitatives et une empreinte conforme.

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
├── rapport/               rapport.Rmd, build.R, bibliographie
├── soutenance/            diapositives
├── docs/                  plan.md, decisions.md, resultats.md
├── data/                  ignoré par git
├── resultats/             ignoré par git, recalculable
└── figures/               ignoré par git, recalculable
```

Règles du dépôt :

- `.gitignore` exclut `data/`, `resultats/`, `figures/`, les caches de knitr, `.Rhistory`, `.RData`, `renv/library/` et les fichiers `.env`.
- `.gitattributes` force les fins de ligne LF : nous travaillons sous Windows et les différences de fin de ligne rendent les diff illisibles.
- `pre-commit` refuse les fichiers de plus de 2 Mo et lance `styler` et `lintr`.
- GitHub Actions lance `lintr` et `testthat` à chaque pull request, sur l'échantillon versionné de 1 000 lignes (`tests/testthat/fixtures/droid_echantillon.csv`). Le jeu complet n'est pas nécessaire pour la CI.
- La release `donnees-v1` contient `droid_complet.csv.gz` (26 Mo), son empreinte et le dictionnaire des données.
- Au gel du code, tag `v1.0`. La release `v1.0` contient le rapport PDF et les diapositives.

## 5. Fiches de tâches

Chaque fiche donne l'objectif, les entrées, les sorties, le chapitre du cours, le responsable, le relecteur, l'échéance et les critères de fin. Une fiche devient une issue GitHub.

### T00. Retour de la séance du 14/12

- Objectif : noter les remarques de la professeure sur le sujet et les attendus (longueur du rapport, durée de la soutenance, date de rendu).
- Responsable : Anton. Échéance : 14/12.
- Sorties : `docs/decisions.md`, première entrée. Mise à jour des hypothèses de la section 1.
- Si le sujet n'est pas validé : réunion le soir même, et on décale tout le calendrier de deux jours.
- Fin : les six hypothèses sont confirmées ou corrigées.

### T01. Contrat commun

- Objectif : se mettre d'accord sur les règles de la section 3.
- Responsables : Anton rédige, Nadim relit. Échéance : 14/12 au soir.
- Sorties : `CONTRIBUTING.md` dans le dépôt, canal de communication choisi.
- Fin : les deux ont approuvé la pull request qui ajoute `CONTRIBUTING.md`.

### T02. Création du dépôt

- Objectif : un dépôt qui s'installe et se vérifie en une commande.
- Responsable : Anton. Relecteur : Nadim. Échéance : 14/12.
- Entrées : le squelette `projet/depot/`.
- Étapes : copier `projet/depot/`, `git init`, `renv::init()` puis `renv::snapshot()`, premier commit, création du dépôt privé sur GitHub, ajout de Nadim.
- Sorties : dépôt privé, protection de `main` (relecture obligatoire, CI obligatoire), `renv.lock`, `pre-commit` installé, CI verte, issues T00 à T20 et jalons créés.
- Fin : une pull request de test passe la CI et ne peut pas être fusionnée sans approbation.

### T03. Publication et chargement des données

- Objectif : chacun obtient exactement le même jeu, sans le mettre dans git.
- Responsable : Anton. Relecteur : Nadim. Échéance : 15/12.
- Entrées : `projet/donnees/droid_complet.csv.gz`, `dictionnaire_droid_complet.md`, `extraction_droid_complet.py`.
- Déjà fait dans le squelette : `R/donnees.R` avec `download_data()` (via `gh`, vérifie l'empreinte SHA-256), `load_data()` (types, facteurs, contrôles, cache `data/droid.rds`), `quantitative_vars()` et `explanatory_vars()` (sans fuites ni identifiants) ; échantillon versionné de 1 000 lignes ; 13 tests.
- Reste à faire : publier la release `donnees-v1` avec `droid_complet.csv.gz` (le fichier exact de `projet/donnees/`, sinon l'empreinte ne correspond pas) et le dictionnaire ; Nadim relit `R/donnees.R`.
- Fin : `Rscript analyses/00_preparer_donnees.R` affiche 95 603 démonstrations sur les deux machines.

### T04. Installation chez Nadim

- Objectif : la machine de Nadim reproduit l'environnement.
- Responsable : Nadim. Échéance : 15/12.
- Sorties : `gh auth login` fait, `renv::restore()` réussi, `Rscript verifier.R` passe, données chargées.
- Fin : Nadim ouvre une première pull request (par exemple une correction du README) qui passe la CI.

### T05. Découpage apprentissage, test et plis

- Objectif : un échantillon de test et des plis de validation croisée qui respectent la dépendance entre démonstrations d'un même opérateur.
- Responsable : Anton. Relecteur : Nadim. Échéance : 16/12.
- Chapitre : sélection de modèle (validation croisée).
- Méthode : on tire les opérateurs dans un ordre aléatoire (graine du `config.yml`) et on les met dans le test tant que le test reste sous 20 % des démonstrations. Le reste est réparti en 5 plis par opérateur, de tailles proches.
- Sorties : `splits/operateurs_test.txt`, `splits/plis_cv.csv`, un tableau qui compare les plis et le test (taille, taux de succès, laboratoires).
- Fin : les fichiers sont fusionnés dans `main` avant toute pull request de modélisation. Un test vérifie qu'aucun opérateur n'est à la fois en apprentissage et en test.

### T06. Description des données

- Objectif : décrire le jeu d'apprentissage et justifier les choix suivants.
- Responsable : Nadim. Relecteur : Anton. Échéance : 18/12.
- Entrées : `load_data()`, jeu d'apprentissage seulement.
- Sorties : `analyses/01_description.R` ; effectifs et taux de succès par laboratoire, opérateur et catégorie de tâche ; distributions des 10 indicateurs globaux selon le succès ; matrice des corrélations des 74 variables ; description des 1 207 démonstrations immobiles.
- Fin : section 2 du rapport en brouillon, quatre figures au plus.

### T07. Tests multiples

- Objectif : quelles variables quantitatives diffèrent entre succès et échec, en contrôlant les erreurs.
- Responsable : Nadim. Relecteur : Anton. Échéance : 18/12.
- Chapitre : tests multiples (FWER, FDR).
- Méthode : un test par variable (74 tests), puis correction de Bonferroni ou Holm pour le FWER et de Benjamini-Hochberg pour le FDR ; comparaison des taux de succès entre laboratoires deux à deux. Avec environ 76 000 démonstrations d'apprentissage, presque tout sera significatif : on présente aussi la taille des différences.
- Sorties : `analyses/02_tests_multiples.R`, tableau des p-valeurs brutes et corrigées.
- Fin : section du rapport écrite, avec le nombre de rejets pour chaque correction.

### T08. ACP

- Objectif : résumer les 74 variables de trajectoire (question 2).
- Responsable : Nadim. Relecteur : Anton. Échéance : 20/12.
- Chapitre : réduction de dimension.
- Méthode : ACP normée sur l'apprentissage, éboulis des valeurs propres, cercles des corrélations des premiers plans, individus colorés par le succès.
- Sorties : `analyses/03_acp.R`, figures, coordonnées sauvées pour T12.
- Fin : section du rapport écrite, nombre de composantes retenu justifié.

### T09. Étude du manque

- Objectif : décrire le mécanisme du manque de `task_category` et de `lab` (question 4).
- Responsable : Anton. Relecteur : Nadim. Échéance : 18/12.
- Chapitre : données manquantes.
- Méthode : motifs de manque, taux de succès et variables de trajectoire selon le manque, régression logistique de l'indicateur de manque. Point à vérifier en premier : une partie du manque vient de notre appariement (fiche d'origine absente ou ambiguë). On sépare ces deux cas, car ils n'ont pas le même mécanisme.
- Sorties : `analyses/04_manque.R`, figures du manque, conclusion sur MCAR, MAR ou MNAR.
- Fin : section du rapport écrite, avec la conséquence pour T10 et T11 : quelles démonstrations entrent dans les modèles.

### T10. Régression logistique et sélection de modèle

- Objectif : un modèle logistique interprétable (question 1).
- Responsable : Nadim. Relecteur : Anton. Échéance : 22/12.
- Chapitre : sélection de modèle (AIC, BIC, validation croisée).
- Entrées : apprentissage, plis de T05, choix de T09.
- Méthode : modèle avec laboratoire et catégorie de tâche seuls, puis ajout des variables de trajectoire ; sélection pas à pas par AIC et par BIC ; comparaison des modèles par validation croisée sur les plis de T05.
- Sorties : `analyses/05_logistique.R`, tableau des modèles et de leurs critères.
- Fin : un modèle retenu, nommé dans `docs/decisions.md`.

### T11. Régression logistique régularisée

- Objectif : ridge, lasso et elastic-net sur les 74 variables et les facteurs (question 1).
- Responsable : Anton. Relecteur : Nadim. Échéance : 22/12.
- Chapitre : régularisation.
- Méthode : `glmnet` avec `family = "binomial"`, variables centrées réduites, choix de lambda par `cv.glmnet` avec `foldid` tiré des plis de T05 ; quelques valeurs de alpha pour l'elastic-net ; chemins de régularisation ; variables gardées par le lasso.
- Sorties : `analyses/06_regularisation.R`, figures des chemins et des courbes de validation croisée, modèle retenu sauvé.
- Fin : section du rapport écrite, comparaison avec T10 sur les mêmes plis.

### T12. PLS-DA et sPLS-DA

- Objectif : séparer succès et échec dans un espace réduit (question 2).
- Responsable : Nadim. Relecteur : Anton. Échéance : 28/12.
- Chapitre : réduction de dimension.
- Méthode : `mixOmics::plsda` puis `splsda`, nombre de composantes et de variables choisi par validation croisée. Sur un sous-échantillon d'apprentissage si le temps de calcul l'impose (taille notée dans `config.yml`).
- Sorties : `analyses/07_plsda.R`, graphe des individus, variables sélectionnées.
- Fin : section du rapport écrite, comparaison des variables gardées avec T11.

### T13. Imputation

- Objectif : mesurer l'effet du traitement du manque sur le modèle de T11 (question 4).
- Responsable : Anton. Relecteur : Nadim. Échéance : 28/12.
- Chapitre : données manquantes.
- Méthode : on refait le modèle retenu sur les cas complets, puis sur des données imputées avec les méthodes du cours (imputation simple, puis imputation multiple avec `mice` si le temps le permet). On compare les coefficients et l'erreur de validation croisée.
- Sorties : `analyses/08_imputation.R`, tableau comparatif.
- Fin : section du rapport écrite, avec une conclusion en trois phrases au plus.

### T14. GAM

- Objectif : tester des effets non linéaires (question 3).
- Responsable : Anton. Relecteur : Nadim. Échéance : 29/12.
- Chapitre : modèles additifs.
- Méthode : `mgcv` avec `family = binomial`, effets lisses des variables retenues par T10 et T11, effet aléatoire du laboratoire (`bs = "re"`), vérification par `gam.check`, comparaison par AIC avec le modèle linéaire.
- Sorties : `analyses/09_gam.R`, figures des effets lisses.
- Fin : section du rapport écrite.

### T15. Réseau des variables (facultatif)

- Objectif : graphe de dépendance conditionnelle des variables de trajectoire.
- Responsable : Nadim. Relecteur : Anton. Échéance : 29/12.
- Chapitre : inférence de réseaux.
- Méthode : lasso graphique (`glasso`) sur les variables centrées réduites, pour quelques valeurs de la pénalité.
- Fin : une figure et un paragraphe, ou abandon noté dans `docs/decisions.md`.

### T16. Évaluation sur l'échantillon de test

- Objectif : mesurer une seule fois les modèles retenus sur des opérateurs jamais vus.
- Responsable : Anton. Relecteur : Nadim. Échéance : 30/12, après le gel du code.
- Entrées : modèles retenus en T10, T11 et T14 ; `splits/operateurs_test.txt`.
- Sorties : `analyses/10_test.R`, un tableau final.
- Fin : tableau dans le rapport. On ne change plus aucun modèle après cette étape.

### T17. Rapport

- Objectif : rapport complet, construit depuis le dépôt.
- Responsable : Anton (assemblage). Chacun écrit les sections de ses tâches. Relecture croisée le 30/12.
- Plan : 1 Données et questions, 2 Description, 3 Tests multiples, 4 Manque, 5 Modèles logistiques et régularisation, 6 Réduction de dimension, 7 GAM, 8 Test final, 9 Limites.
- Échéances : brouillon complet le 29/12, version finale le 2/01.
- Fin : `rapport/build.R` produit le PDF depuis un clone propre ; aucun chiffre tapé à la main.

### T18. Vérification de reproductibilité

- Objectif : le dépôt se reproduit sur une autre machine.
- Responsable : Nadim. Échéance : 30/12.
- Méthode : nouveau clone, `renv::restore()`, téléchargement des données, `source("run_all.R")`, construction du rapport.
- Fin : mêmes résultats que chez Anton, tag `v1.0` posé.

### T19. Diapositives

- Objectif : support de 15 minutes, une question par diapositive.
- Responsable : Nadim, relu par Anton. Échéance : 2/01.
- Sorties : `soutenance/`, figures reprises de `figures/`.
- Fin : 12 diapositives au plus, chacun sait présenter les parties de l'autre.

### T20. Répétition

- Objectif : soutenance dans le temps, réponses prêtes.
- Responsables : les deux. Échéance : 3/01.
- Méthode : deux passages chronométrés ; liste de questions probables (choix du découpage par opérateur, fuites, mécanisme du manque, choix de lambda, lecture d'un effet lisse).
- Fin : durée sous 15 minutes, réponses notées dans `docs/questions_soutenance.md`.

## 6. Le projet est fini quand

- Un clone propre reproduit tous les résultats et le rapport avec les commandes du README.
- Les quatre questions de la fiche ont une réponse dans le rapport.
- L'échantillon de test n'a été évalué qu'une fois.
- Le tag `v1.0` existe, et sa release contient le rapport et les diapositives.
