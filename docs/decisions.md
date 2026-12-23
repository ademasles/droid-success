# Décisions

Une entrée par décision, la plus récente en haut : date, décision, raison, qui.

## 23/12/2026 (relecture, choix du modèle)

- T11 : la grille de $\lambda$ du ridge descend jusqu'à $10^{-8}$ fois le plus grand $\lambda$, car son minimum tombait sur le dernier point de la grille par défaut. Le lasso et l'elastic-net gardent la grille par défaut. T08 et T11 enregistrent l'entropie croisée de chaque pli ; T11 réévalue la logistique complète sur les mêmes plis pour la comparer au lasso pli par pli. (Anton)
- Modèle retenu : le lasso avec $\lambda$ min (accord d'Anton et de Nadim). La PLS-DA à 50 composantes fait un peu mieux en moyenne, mais l'écart est plus petit que son erreur-type sur les 5 plis ; à performance égale, nous prenons le modèle le plus lisible. Le choix est écrit dans `config.yml` avant d'ouvrir le test. (Anton)
- T16 : test ouvert une seule fois, après le commit qui fixe `final_model`. Lasso $\lambda$ min : entropie croisée 0,355, erreur 0,140, AUC 0,87 (constant 0,553). Sur le test, la sélection AIC fait un peu mieux (0,352) ; six autres modèles sont à moins de 0,01 du lasso. Le modèle retenu ne change pas. (Anton)
- Rapport : « téléopérateur » partout ; le texte dit que les plis sont remplis par une règle fixe et qu'ils sont très inégaux ; les erreurs de validation croisée des modèles réglés sont toutes un peu optimistes. (Anton)

## 23/12/2026 (intégration, T16, T17)

- T07 : `pos_grip_mean` est une copie exacte de `grip_mean` ; elle n'est testée qu'une fois (73 tests). (Anton)
- T08 : la grille de la PLS-DA va jusqu'à 50 composantes, car à 20 l'erreur de validation croisée baissait encore ; celle de la sPLS-DA part d'une variable (1, 2, 3, 5, 10, 20, 40). Ces choix remplacent ceux du 21/12. Le minimum de la PLS-DA reste au bord de la grille, c'est dit dans le rapport. (Anton)
- T10 : les cinq sélections BIC faites sur chaque jeu de quatre plis donnent aussi une erreur de validation croisée honnête pour la procédure BIC. Les sept sélections tournent en parallèle, avec un seul fil BLAS par processus : sans cela, un `glm` passait de moins d'une seconde à plusieurs minutes. Le test du rapport de vraisemblance compare « laboratoire + tâche » au modèle complet, fixé à l'avance, et non au modèle BIC, choisi sur les mêmes données. (Anton)
- T16 : script `analyses/09_test.R` (le numéro 08 est pris par T13). Il n'ouvre le test que si le modèle retenu est écrit dans `config.yml` (`final_model`), choisi sur la seule validation croisée. Tous les candidats sont réajustés sur tout l'apprentissage et évalués une fois, avec et sans les épisodes immobiles. (Anton)
- T17 : rapport assemblé dans `rapport/rapport.Rmd`, sections filles d'un niveau plus haut (`##`). `rapport/build.R` produit `rapport/Demasles_Harrek_rapport_MSDC.pdf` et le fichier de code `rapport/Demasles_Harrek_code_MSDC.R`. (Anton)

## 21/12/2026 (T06, T07, T08, T10)

- Correction : `quantitative_vars()` renvoyait aussi `fold` après `add_split()`. Les modèles T11 et T13 avaient donc le numéro de pli comme variable explicative. `fold` est exclu dans `R/donnees.R`, un test le vérifie. T11 et T13 sont à relancer. (Nadim)
- `grip_mean` et `pos_grip_mean` sont la même colonne. On garde les 74 variables de la fiche ; dans la logistique complète, un coefficient est donc non estimable (NA). (Nadim)
- T07 : test de Welch par variable, Holm et Bonferroni pour le FWER, Benjamini-Hochberg pour le FDR ; taille de l'écart en différence standardisée. Laboratoires comparés deux à deux par un test de proportions. (Nadim)
- T08 : la PLS-DA donne un score ; pour l'entropie croisée, il est transformé en probabilité par une logistique à une variable ajustée sur les plis d'apprentissage. Nombre de composantes (1 à 20) et sPLS-DA (5, 10, 20 ou 40 variables, 1 ou 2 composantes) choisis par la validation croisée de T05. Pas de sous-échantillon : le calcul tient en 3 minutes. (Nadim)
- T10 : sélection pas à pas ascendante depuis « laboratoire + tâche », par AIC et par BIC, faite une fois sur tout l'apprentissage ; le modèle choisi est réajusté sur chaque pli (erreur de VC un peu optimiste, dit dans le rapport). Stabilité : sélection BIC refaite sur chaque jeu de quatre plis. (Nadim)

## 14/12/2026 (T09)

- La catégorie de tâche manque exactement pour les épisodes non rattachés à une fiche d'origine (26 409). Le manque dépend du laboratoire et du succès (rapport de cotes 2,5 à laboratoire et trajectoire égaux). Pas MCAR ; MAR ou MNAR indécidable.
- Décision confirmée : analyse principale sur les cas complets (`model_data()`), sans modalité « manquante ». Vérification par imputation dans T13.
- `load_data()` lit aussi le texte « N/A » comme manquant : 1 664 valeurs de `building` étaient lues comme une modalité.

## 14/12/2026 (T05)

- Découpage figé dans `splits/` : 38 opérateurs en test (13 612 épisodes, 20 % des lignes de `model_data()`), le reste en 5 plis par opérateur. Ne plus régénérer.
- Chaque laboratoire garde au moins deux opérateurs en apprentissage, dans deux plis différents. Sinon un modèle avec effet laboratoire ne pourrait pas prédire le pli qui contient le seul opérateur du laboratoire.
- GuptaLab est retiré de `model_data()` : un seul opérateur, son effet ne se sépare pas de celui de l'opérateur. Il reste 68 069 épisodes, 12 laboratoires, 80,0 % de succès.
- Le pli 1 ne contient que 4 opérateurs mais 26 % des lignes : un opérateur a 16 661 épisodes à lui seul. C'est inévitable avec un découpage par opérateur.
- Critère commun : entropie croisée moyenne (−loglik / n, la perte de la régression logistique pénalisée du cours 3), calculée sur chaque pli puis moyennée. Sont aussi rapportés le taux d'erreur au seuil 0,5 et l'AUC (TP4). Référence : modèle constant.

## 14/12/2026

- Sujet : DROID, unité = épisode, Y = succès. Jeu complet (95 603 épisodes). Anton et Nadim.
- `reward_sum`, `instr_present` et `instr1` exclus des variables explicatives : fuites du succès.
- Variables qualitatives explicatives : laboratoire et catégorie de tâche. Opérateur, lieu et scène servent seulement au découpage (le test contient des opérateurs jamais vus).
- Analyse principale sur les cas complets en laboratoire et catégorie de tâche (69 182 épisodes), à confirmer par T09 le 15/12. Pas de modalité « manquant » : le rattachement aux fiches d'origine utilise le succès comme clé.
