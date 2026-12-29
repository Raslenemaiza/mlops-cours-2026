# Mission autonome — Lab 5 : mieux tenir la charge

Travail individuel : @Raslenemaiza, avec l'aide de Claude Code.

## 1. Le problème

À 1 000 utilisateurs, la machine (4 vCPU, partagés avec Locust) est saturée. Les sondes de santé
attendent derrière les prédictions et dépassent leur délai : Kubernetes retire des pods, et la
charge se concentre sur ceux qui restent.

## 2. La démarche

Même charge à chaque essai : 1 000 utilisateurs, 100 de plus par seconde, 90 s. À chaque étape,
un seul réglage change par rapport à une configuration déjà mesurée.

| Essai | Réglage | RPS | P50 (ms) | P95 (ms) | P99 (ms) | Erreurs (%) |
|---|---|---|---|---|---|---|
| base | canary promu : 1 à 5 pods | 526 | 1500 | 2500 | 5700 | 0,00 |
| base (bis) | identique | 589 | 1400 | 1900 | 2500 | 0,00 |
| cc20 | base + 20 requêtes max par pod | 664 | 750 | 3600 | 8200 | 8,52 |
| cc50 | base + 50 requêtes max par pod | 595 | 1200 | 3600 | 5300 | 0,01 |
| sonde | base + délai de sonde de 10 s | 634 | 460 | 5200 | 6000 | 0,02 |
| min5 | sonde + 5 pods dès le départ | 690 | 400 | 4300 | 5300 | 0,04 |
| min5 (bis) | identique | 682 | 200 | 5500 | 6000 | 0,02 |
| min5 + cc50 | min5 + 50 requêtes max par pod | 689 | 830 | 3100 | 4700 | 0,00 |
| min5 + cc50 (bis) | identique | 703 | 660 | 3100 | 5200 | 0,00 |
| min5 + cc10 | min5 + 10 requêtes max par pod | 831 | 330 | 3600 | 6700 | 29,69 |
| **2 pods** | sonde + 2 pods fixes | 621 | 1400 | **1600** | **1700** | 0,00 |
| **2 pods (bis)** | identique | 605 | 1400 | **1700** | **2000** | 0,00 |
| 1 pod | sonde + 1 pod fixe | 500 | 1700 | 1900 | 2100 | 0,02 |
| 1 pod (bis) | identique | 500 | 1700 | 1900 | 2000 | 0,02 |

- **Première hypothèse, fausse :** garder plus de pods prêts suffirait. La sonde tolérante
  garde bien les 5 pods, et la médiane baisse beaucoup, mais le P95 empire.
- **Limiter les requêtes par pod** n'aide pas assez. Trop basse, la limite fait refuser des
  demandes (503) : le débit affiché avec cc10 compte aussi ces refus.
- **Deuxième hypothèse, retenue :** ajouter des pods n'ajoute pas de CPU. Au-delà de 2, ils se
  gênent, et certaines requêtes attendent beaucoup plus que d'autres.

## 3. La preuve

Moyenne des deux mesures, à charge égale :

| | Avant (base) | Après (2 pods) | Gain |
|---|---|---|---|
| P95 | 2 200 ms | 1 650 ms | **−25 %** |
| P99 | 4 100 ms | 1 850 ms | **−55 %** |
| RPS | 557 | 613 | +10 % |

```bash
kubectl apply -f serving/scoring-isvc-tuned.yaml
export ISVC_HOST=scoring-model-predictor.scoring.example.com
locust -f serving/locustfile.py --host http://localhost:30080 --users 1000 --spawn-rate 100 \
    --run-time 90s --headless --processes 2 --csv=reports/m5/mission_2pods
python serving/locust_report.py "reports/m5/mission_*"
```

Les mesures brutes sont dans `reports/m5/mission_*_stats.csv`.

## 4. Les limites

- Le gain de P95 est tout juste à l'objectif, et la référence varie beaucoup d'une mesure à
  l'autre (1 900 et 2 500 ms). Avec deux mesures par réglage, le gain exact reste incertain ;
  celui du P99 est plus net.
- La configuration retenue combine deux réglages (sonde et 2 pods). Les 2 pods n'ont pas été
  testés sans la sonde tolérante.
- La médiane ne s'améliore presque pas : les requêtes sont surtout traitées plus équitablement.
- Coût : 2 pods tournent en permanence, donc plus de scale-to-zero ni de démarrage à froid. Une
  sonde de 10 s détecte aussi plus tard un pod réellement en panne.
- Ce réglage dépend de cette machine. Sur un cluster où chaque pod a son propre CPU, il faudrait
  refaire les mesures, et 5 pods seraient sans doute meilleurs.
