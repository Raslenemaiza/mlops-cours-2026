# Journal de bord (monôme)

<!--
Mode d'emploi (à garder en tête du fichier) :
- Une entrée par séance (et par session de travail importante hors séance), la plus récente en bas.
- 3 à 5 lignes : qui a piloté, ce qui a été fait, ce qui a bloqué ou ce qui a été appris,
  la prochaine étape. Pas de roman : c'est un outil de pilotage, pas un rapport.
- Titre d'entrée au format exact « ## S<n> — AAAA-MM-JJ — <sujet> » (date réelle) :
  le pré-contrôle de rendu (make check-m10) compte les entrées datées.
- Liez les PR, issues et ADR (#12, docs/adr/0003-...). Les problèmes non résolus restent
  visibles : c'est précisément ce qui aide l'enseignant à vous débloquer.
- L'entrée d'exemple ci-dessous (date AAAA-MM-JJ) n'est pas comptée ; supprimez-la
  quand vous aurez écrit la vôtre.
-->

**Monôme :** @Raslenemaiza (Raslene Maiza) — travail individuel, organisation de type option B
**Repo :** https://github.com/Raslenemaiza/mlops-cours-2026
**Dataset :** german-credit (fil rouge du cours)
**Extension :** à confirmer avec l'enseignante (piste : @Raslenemaiza → ext/gate-equite)

<!-- Vos entrées commencent ici. Modèle :

## S1 — AAAA-MM-JJ — Lab 0 : setup

- **Pilote / copilote :**
- **Fait :**
- **Bloqué / appris :**
- **Prochaine étape :**

-->

## S1 — 2026-11-26 — Lab 0 : setup (rattrapage)

- **Pilote / copilote :** @Raslenemaiza (seul)
- **Fait :** VM du cours recréée (6 Go, 4 vCPU), cluster kind 3 nœuds, SeaweedFS + MLflow, `uv sync`, smoke tests MLflow et DVC ; `make check-m0` 19/19 ; PR #1 fusionnée.
- **Bloqué / appris :** ancienne VM VirtualBox « inaccessible » qui bloquait `vagrant up` (désenregistrée) ; PC à 7,8 Go de RAM avec Hyper-V actif (VM lente, suffisant pour les Labs 0-1 seulement) ; première PR ouverte par erreur vers le repo du cours (fermée) : vérifier la *base repository*.
- **Prochaine étape :** Lab 1 (DVC + MLflow sur German Credit) ; demander à l'enseignante une solution de repli matérielle pour le Lab 2+ et valider l'extension.

## S2 — 2026-11-26 — Lab 1 : versioning (DVC, MLflow, Feast)

- **Pilote / copilote :** @Raslenemaiza (seul)
- **Fait :** German Credit versionné par une stage DVC `download` (remote `s3://dvc-store/scoring`) ; pipeline `download → prepare → train → evaluate` ; 22 runs de grid search dans MLflow ; `scoring-model` v3 (régression logistique, ROC AUC 0,809, coût métier 108, seuil 0,318) en `@champion`, `dummy` refusé par le seuil 0,70 ; feature store Feast ; repro vérifiée (`dvc repro --force` : métriques identiques) ; `make check-m1` 18/18.
- **Bloqué / appris :** grid search interrompu une fois (incident passager, VM juste en RAM) ; le seuil coût-optimal (1/6, ou 0,318 avec `class_weight=balanced`) porte la décision plus que les poids ; commits du Lab 1 réattribués au compte Raslenemaiza (adresse noreply).
- **Prochaine étape :** obtenir une solution de repli matérielle (16 Go requis) avant le Lab 2 (Kubeflow) ; déclarer l'extension.

## S3 — 2026-12-29 — Lab 2 : orchestration (Kubeflow, Airflow)

- **Pilote / copilote :** @Raslenemaiza (seul), avec l'aide de Claude Code
- **Fait :** passage sur GitHub Codespaces (4 cœurs, 16 Go) ; image `scoring-pipeline:1.0.0` ; pipeline KFP de 6 composants et DAG Airflow équivalent, mêmes métriques qu'au Lab 1 (ROC AUC 0,8094, coût 108) ; rapport comparatif `reports/rapport-m2.md`.
- **Bloqué / appris :** vérification Azure for Students refusée ; après un redémarrage, les IP des nœuds kind changent et MLflow n'atteint plus S3 (réparé par `.devcontainer/resume.sh`) ; disque de 32 Go vite rempli.
- **Prochaine étape :** Lab 3 (gates de validation) ; soutenance le 2027-01-07 ; déploiement final prévu sur Google Cloud Run.

## S4 — 2026-12-29 — Lab 3 : gates de validation

- **Pilote / copilote :** @Raslenemaiza (seul), avec l'aide de Claude Code
- **Fait :** trois gates dans `scoring-pipeline` (image 1.2.0) : contrat Great Expectations (67 règles), drift entraînement/test (KS ou chi2 et PSI), validation du modèle (Evidently et 8 tests comportementaux) ; données corrompues bloquées par `validate-data` ; drift simulé détecté sur `duration`, `credit_amount` et `age`.
- **Bloqué / appris :** trois runs lancés ensemble ont téléchargé l'image en même temps : disque saturé, `etcd` trop lent, runs figés ; repris après un redémarrage de `workflow-controller`. Lancer un seul run après chaque nouvelle image.
- **Prochaine étape :** Lab 4 (image de l'API de scoring).

## S5 — 2026-12-29 — Lab 4 : image Docker de l'API de scoring

- **Pilote / copilote :** @Raslenemaiza (seul), avec l'aide de Claude Code
- **Fait :** modèle champion exporté en ONNX (mêmes décisions que scikit-learn sur les 200 lignes de test, 46 fois plus rapide) ; API FastAPI ; image `scoring-api:1.0.0` sans root dans le registre local ; scans Trivy et ModelScan ; mission autonome : image réduite de 25,5 %.
- **Bloqué / appris :** l'image du lab faisait 536 Mo ici, au-dessus de la limite de 500 ; `pandas` et `uvloop` étaient embarqués sans être nécessaires. L'image naïve contient le fichier `.env` : ne jamais la publier.
- **Prochaine étape :** Lab 5 (déploiement sur Kubernetes).

## S6 — 2026-12-29 — Lab 5 : serving avec KServe

- **Pilote / copilote :** @Raslenemaiza (seul), avec l'aide de Claude Code
- **Fait :** API déployée sur KServe (Knative, Kourier) ; scale-to-zero et démarrage à froid de 2 s ; tests de charge à 100, 500 et 1 000 utilisateurs ; canary 90/10 de la version 2.0.0 puis promotion ; mission autonome : P95 réduit de 25 % et P99 de 55 % avec 2 pods.
- **Bloqué / appris :** sur 4 vCPU, ajouter des pods améliore la médiane mais dégrade les requêtes les plus lentes. Les sondes de santé échouent quand la machine est saturée.
- **À garder pour le projet en ligne :** au moins une instance active pour éviter le démarrage à froid.
- **Prochaine étape :** Lab 6 (CI/CD), puis déploiement sur Google Cloud Run.
