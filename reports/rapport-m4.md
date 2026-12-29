# Rapport — Lab 4 : packaging du modèle

Travail individuel : @Raslenemaiza, avec l'aide de Claude Code · Dataset : `german-credit` ·
Modèle : `scoring-model` v9 (régression logistique, seuil 0,318)

## 1. Comparatif des tailles

| Image | Taille | CVE HIGH + CRITICAL |
|---|---|---|
| `scoring-api:naive` | 2 224 Mo | 459 (dont 6 CRITICAL) |
| `scoring-api:optimized` | 399 Mo | 53 (dont 0 CRITICAL) |
| `scoring-api:bentoml` | 1 415 Mo | 214 (dont 3 CRITICAL) |

Tailles lues avec `docker image inspect`, scans Trivy 0.75.0 du 2026-12-29. Sur cette machine,
elles dépassent celles de l'énoncé : l'image optimisée d'origine y faisait 536 Mo au lieu
d'environ 330. Elles servent donc à comparer les images entre elles.

## 2. Comparatif des latences

1 000 appels par backend après 10 appels de chauffe, Codespace x86_64 de 4 vCPU, Python 3.12.

| Backend | P50 (ms) | P95 (ms) | P99 (ms) |
|---|---|---|---|
| sklearn_pipeline | 4,325 | 5,587 | 6,798 |
| onnx_python | 0,093 | 0,158 | 0,209 |
| onnx_batch_100 | 0,345 | 0,473 | 0,644 |

Test de charge Locust sur l'image optimisée (100 utilisateurs, 20 s) : 14 226 requêtes, aucun
échec, 785 requêtes/s, médiane 90 ms et P95 120 ms.

## 3. Interprétation

- **Taille.** L'image naïve part de `python:3.12` complet et copie tout le dépôt. L'image
  optimisée part de `python:3.12-slim`, ne récupère du premier stage que les dépendances
  installées et ne copie que six fichiers du projet. BentoML ajoute sa propre bibliothèque et
  scikit-learn.
- **Latence.** Pour une seule ligne, scikit-learn passe surtout du temps à valider le DataFrame
  et à appeler chaque transformateur en Python. ONNX Runtime exécute un graphe compilé : il est
  46 fois plus rapide (P50). Sous charge, la latence vient surtout de la file d'attente de
  l'unique processus uvicorn, pas du modèle.
- **Fidélité.** Sur les 200 lignes de test, l'écart maximal de probabilité entre ONNX et
  scikit-learn est de 8,7e-08, et les décisions sont identiques.
- **Sécurité.** L'image naïve tourne en root et contient le fichier `.env` : elle ne doit jamais
  être publiée. Les 53 CVE de l'image optimisée viennent des paquets Debian de l'image de base,
  aucune des paquets Python. ModelScan détecte le pickle piégé. Il ne signale rien sur le modèle
  ONNX, mais il l'ignore au lieu de l'analyser : la garantie vient du format, qui ne contient
  pas de code.

## 4. Choix recommandé

L'image `optimized` est retenue pour la production : c'est la plus petite, la moins exposée, elle
tourne sans root et refuse les requêtes invalides (422). Le modèle y est figé, donc une version
de l'image correspond à une seule version du modèle et le retour en arrière est simple. En
contrepartie, il faut reconstruire l'image à chaque nouveau modèle. BentoML serait utile pour
servir plusieurs modèles, mais son service charge ici un pickle.

## 5. Pistes d'amélioration

- Passer à une image de base sans système complet (type *distroless*) : mesurer le nombre de CVE
  et la taille avec les mêmes commandes.
- Lancer plusieurs processus ou plusieurs conteneurs : mesurer le débit et le P95 avec le même
  scénario Locust.
- Bloquer la CI si Trivy trouve une CVE CRITICAL corrigeable : vérifier avec l'image naïve que
  le blocage fonctionne.
