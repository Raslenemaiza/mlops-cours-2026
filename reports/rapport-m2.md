# Rapport comparatif — Kubeflow Pipelines vs Airflow (Lab 2)

**Monôme :** Raslene Maiza (@Raslenemaiza) · **Date :** 2026-12-29 ·
**Machine :** GitHub Codespaces (4 vCPU, 16 Go de RAM, Ubuntu 24.04) ·
**Dataset :** german-credit

## 1. Contexte

Le pipeline prédit le risque de crédit sur German Credit (1 000 lignes, 30 % de mauvais
payeurs). Il enchaîne six étapes : chargement, validation, préparation, entraînement,
évaluation, enregistrement dans MLflow. Avec les deux outils, chaque étape est un pod du
cluster kind et utilise la même image, `scoring-pipeline:1.0.0` : seul l'orchestrateur change.

## 2. Résultats quantitatifs

| Mesure | KFP | Airflow |
|---|---|---|
| Installation de zéro (min) | 5,4 | 8,5 |
| Installation + premier run réussi (min, hors écriture du code) | 9,8 | 11,1 |
| Durée du premier run complet (min) | 4,4 (5 steps, sans register) | 2,6 (6 tasks) |
| Relance avec les mêmes paramètres (min) | 2,4 (3 steps en cache) | 1,0 (aucun cache) |
| Hot-reload : modifier un step et voir le résultat (min) | non mesuré | non mesuré |
| Lignes de code propres à l'orchestrateur | 284 | 71 |
| Mémoire consommée par l'outil (Go) | 1.1 | 2,0 |

Les deux outils donnent le même modèle : ROC AUC 0,8094, coût métier 108.

Le premier run Kubeflow a été lancé avant l'ajout de `register` et sans cache.

## 3. Analyse qualitative

### Developer experience

Le DAG Airflow est plus court (71 lignes contre 284), car il ne décrit que des commandes.
Les composants KFP demandent plus de code, mais déclarent leurs entrées et sorties typées :
KFP transporte les fichiers lui-même, alors qu'avec Airflow il faut passer par S3 et réserver
XCom aux petites valeurs. KFP permet aussi d'exécuter tout le pipeline en local en 54 s, avant
de le lancer sur le cluster.

### Scaling

Les deux outils créent un pod par étape et fixent ses limites de mémoire. KFP lance en plus un
pod *driver* avant chaque étape : sur un dataset aussi petit, ce surcoût dépasse le temps de
calcul, et Airflow est plus rapide. Le cache de KFP a évité trois étapes à la relance ; il
deviendrait plus utile avec une préparation de données longue.

### Debugging

Un run KFP lancé avec un modèle inexistant a échoué en 1,7 min. L'étape `train` était marquée en
échec, `register` n'a pas tourné et le journal du pod donnait la cause
(`invalid choice: 'inexistant'`). Le même essai n'a pas été fait avec Airflow.

## 4. Recommandation

Pour ce projet, KFP est retenu comme orchestrateur principal : la traçabilité des données et des
modèles compte plus que la vitesse dans un cas de crédit, et l'historique relie chaque modèle à
ses données. Airflow serait préférable pour une équipe qui l'exploite déjà, ou si l'entraînement
n'est qu'une étape parmi des traitements planifiés (extractions, exports, rapports).

## 5. Limites de la comparaison

Les durées viennent d'un ou deux runs par outil, sur une seule machine de 4 vCPU : elles donnent
un ordre de grandeur, pas une moyenne. Le premier run inclut le téléchargement de l'image par
les nœuds. Le dataset est très petit. Ni un vrai cluster cloud, ni le KubernetesExecutor
d'Airflow, ni l'exécution parallèle, ni le hot-reload n'ont été testés.
