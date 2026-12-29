# Mission autonome — Lab 4 : une image plus légère

Travail individuel : @Raslenemaiza, avec l'aide de Claude Code.

## 1. Le problème

L'image du lab pesait 536 Mo sur cette machine, au-dessus de la limite de 500 Mo. Les
dépendances (`/deps`) en occupaient 264, dont `pandas` 75 Mo et `uvloop` 17 Mo. L'API n'utilise
pas `pandas` pour répondre : il était seulement importé au chargement de
`src/dataset_config.py`.

## 2. La démarche

1. Mesure du poids de chaque paquet avec `du -sm /deps/*`.
2. Dans `src/dataset_config.py`, `pandas` n'est plus importé qu'à l'intérieur des trois méthodes
   qui s'en servent. L'entraînement et les tests fonctionnent comme avant.
3. Dans `packaging/requirements.txt`, suppression de `pandas` et passage de `uvicorn[standard]` à
   `uvicorn` (sans `uvloop`, `httptools`, `watchfiles` ni `websockets`).

`onnxruntime` (67 Mo) et `numpy` (70 Mo) sont conservés : l'API en a besoin.

## 3. La preuve

| Mesure | Avant | Après |
|---|---|---|
| `docker image inspect -f '{{.Size}}'` | 535 679 833 | 398 920 620 (**−25,5 %**) |
| `du -sm /deps` | 264 Mo | 161 Mo |

```text
$ python packaging/sample_request.py -n 200 > /tmp/r200.json
$ curl -s localhost:8000/predict -H Content-Type:application/json -d @/tmp/r200.json   # avant, puis après
$ cmp /tmp/avant.json /tmp/apres.json && echo "200 réponses identiques"
200 réponses identiques
$ curl -s localhost:8000/health
{"status":"ok","model_loaded":true}
$ docker exec scoring id
uid=10001(ml) gid=10001(ml) groups=10001(ml)
```

Après le changement, les 17 tests pytest passent, ainsi que la validation des données et du modèle.

## 4. Les limites

- Le débit n'a été mesuré qu'après le changement (785 requêtes/s). Sans `uvloop`, il est
  peut-être plus faible qu'avant.
- Les méthodes de `dataset_config` qui lisent des CSV ne marchent plus dans l'image. L'API ne les
  appelle pas.
- La taille de la base `python:3.12-slim` n'a pas été réduite.
