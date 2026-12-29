# Rapport — Lab 5 : serving avec KServe

Travail individuel : @Raslenemaiza, avec l'aide de Claude Code · Dataset : `german-credit` ·
Modèle : `scoring-model` v9 · Seuil de décision servi : 0,3182 (celui du champion MLflow)

## 1. Résumé

L'image FastAPI + ONNX du Lab 4 est servie par KServe en mode Knative : InferenceService
`scoring-model`, joignable par la passerelle Kourier sur le port 30080. L'autoscaler vise
200 requêtes/s par pod, de 0 à 5 pods. La version 2.0.0 a été déployée en canary puis promue à
100 %. À la fin du lab, elle tourne avec le réglage de la mission autonome (2 pods).

## 2. Benchmark de latence

| Run | Requêtes | RPS | P50 (ms) | P95 (ms) | P99 (ms) | Erreurs (%) |
|---|---|---|---|---|---|---|
| run_100 | 40646 | 451.2 | 7 | 52 | 170 | 0.00 |
| run_500 | 54146 | 599.8 | 570 | 1000 | 1300 | 0.00 |
| run_1000 | 57069 | 631.8 | 1200 | 3400 | 3800 | 0.03 |

Chaque run a duré 90 s, et non les 2 à 3 min de l'énoncé, l'un après l'autre et avec
2 processus Locust. Locust tourne sur la même machine que le cluster (4 vCPU).

Point de saturation : entre 100 et 500 utilisateurs. Le débit plafonne vers 600 à 630 requêtes/s :
de 500 à 1 000 utilisateurs, il ne gagne que 5 %, alors que le P95 passe de 1 à 3,4 s.

## 3. Scale-up observé

| Run | Pods prêts (max observé) | CPU moyen par pod | Temps pour atteindre ce nombre de pods |
|---|---|---|---|
| run_100 | 4 (départ : 1) | 130 à 380 m | environ 34 s |
| run_500 | 4 (déjà présents), puis baisse jusqu'à 1 | 210 à 340 m | 0 s |
| run_1000 | 5 (départ : 2), puis baisse jusqu'à 2 | 210 à 310 m | environ 8 s |

Les pods n'atteignent pas leur limite d'un CPU, mais la machine est saturée : la charge moyenne
monte à 40 pour 4 vCPU. Les sondes `/health` dépassent alors leur délai d'une seconde et
Kubernetes retire des pods au moment où on en a le plus besoin.

Scale-to-zero : 0 pod après 90 s sans trafic · démarrage à froid : 2,02 s (une seule mesure),
contre 0,01 s à chaud.

## 4. Analyse canary

- Répartition observée sur 200 requêtes : 178 × 1.0.0 / 22 × 2.0.0.
- Ce résultat est cohérent avec 90/10 : on attend 20 requêtes sur la v2, avec un écart-type
  d'environ 4.
- Décision : promotion à 100 %. Les deux versions ont donné exactement les mêmes réponses sur les
  200 lignes de test. Après la promotion, 200 requêtes sur 200 ont été servies par la 2.0.0. La
  latence et les erreurs de chaque version n'ont pas été comparées séparément pendant le canary.

## 5. Points d'amélioration

- Lancer Locust depuis une autre machine : le débit maximal mesuré serait alors celui du service
  seul.
- Automatiser la décision du canary à partir du taux d'erreur et du P95 de chaque version :
  vérifier qu'une version volontairement lente est annulée sans intervention.
- Garder au moins un pod pendant les heures d'ouverture : la mesure à suivre est le nombre de
  requêtes de plus d'une seconde après une période calme.
