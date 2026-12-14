# Contrat commun

Ce contrat est signé par les deux membres le 14/12 au soir. Une règle ne change que si les deux sont d'accord, et le changement est noté dans `docs/decisions.md`.

## Contenu

- On n'utilise que des méthodes et des formules du cours. Quand on cite une formule dans le rapport, on note la diapositive d'où elle vient. Si une notion n'est pas dans le cours, on ne l'ajoute pas.
- On n'ajoute pas d'analyse en dehors des questions de la fiche du projet.
- Le rapport est écrit par nous. Chacun note au fil du projet les tâches où il a utilisé une IA, pour la section du rapport prévue à cet effet.
- Le rapport est en français, en phrases courtes. Le code, les noms de variables et les messages de commit sont en anglais.

## Code R

- Style tidyverse, vérifié par `lintr` et mis en forme par `styler`. Indentation de 2 espaces, lignes de 100 caractères au plus.
- Noms en `snake_case`. Une fonction réutilisée va dans `R/`. Un script d'analyse va dans `analyses/`, numéroté dans l'ordre d'exécution.
- Pas de `setwd()`, pas de chemin absolu, pas de `install.packages()` dans un script. Les chemins viennent de `config.yml`.
- La graine vient de `config.yml` (`seed: 42`). Chaque script l'appelle une fois, au début.
- Les paquets sont figés par `renv`. Un nouveau paquet s'ajoute avec `renv::install()` puis `renv::snapshot()`, dans la même pull request que le code qui l'utilise.
- Un script d'analyse lit les données préparées, calcule, puis enregistre ses résultats dans `resultats/` (fichiers `.rds`) et ses figures dans `figures/`. Le rapport ne fait aucun calcul long : il lit ces fichiers.
- Aucun chiffre n'est tapé à la main dans le rapport. Il vient d'un code R en ligne.

## Données

- Aucune donnée dans git. Le jeu complet est publié une fois comme pièce jointe d'une release GitHub (`donnees-v1`). Son empreinte SHA-256 est dans `config.yml`, et le chargement s'arrête si le fichier ne correspond pas. Le dépôt est public : le script télécharge le fichier directement, sans compte.
- Les données brutes ne sont jamais modifiées. Toute transformation passe par `R/donnees.R`.
- Le découpage entre apprentissage et test est figé le 15/12, avant tout modèle. Les fichiers qui le décrivent sont versionnés.
- L'échantillon de test est évalué une seule fois, le 18/12 au soir, avec les modèles déjà choisis. Personne ne l'ouvre avant.
- `reward_sum` et `instr_present` ne sont jamais des variables explicatives. L'opérateur, le lieu et la scène non plus : ils servent au découpage. Un test automatique le vérifie.
- Tous les modèles utilisent les mêmes lignes et les mêmes variables, données par `model_data()`.
- Tous les modèles sont comparés avec le même critère, fixé dans T05, et au modèle constant.

## Git et GitHub

- `main` est protégée : on n'y pousse jamais directement. Chaque tâche a sa branche, nommée `prenom/tache`, par exemple `nadim/t07-tests-multiples`.
- Une pull request par tâche. L'autre membre la relit (délai plus bas). Les tests automatiques doivent passer. On fusionne en « squash ».
- Messages de commit courts, à l'impératif, en anglais, avec le numéro de tâche : `T07: add Holm and BH adjustments`.
- Une issue GitHub par fiche de tâche, avec son responsable et son échéance. Un jalon GitHub par jalon du calendrier.
- Avant de pousser : `styler`, `lintr` et `testthat` passent en local (`Rscript verifier.R`). `pre-commit` le fait à chaque commit ; si son installation bloque sous Windows, on s'en passe : la CI fait foi.

## Communication et délais

- Canal unique pour le projet (à choisir le 14/12, par exemple WhatsApp ou Discord). Ce qui est décidé est noté dans `docs/decisions.md`, avec la date.
- Points d'étape de 15 minutes en visio les 16/12, 18/12 et 20/12 à 18 h. Les autres jours, un message le soir : fait, à faire, bloqué.
- Une pull request est relue dans les 3 heures. Passé ce délai, son auteur la fusionne si la CI passe, et la relecture se fait après coup.
- Qui prévoit d'être en retard sur une échéance le dit dès qu'il le sait, avec une nouvelle date.
- Une tâche est finie quand ses critères de fin sont remplis, que sa pull request est fusionnée et que son paragraphe du rapport est écrit.
