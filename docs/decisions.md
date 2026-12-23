# Décisions

Une entrée par décision, la plus récente en haut : date, décision, raison, qui.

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
