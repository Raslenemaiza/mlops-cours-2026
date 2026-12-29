# Benchmark de latence — german-credit, modèle v9

1000 appels par backend, après 10 appels de chauffe · x86_64 · Python 3.12.15

| Backend | P50 (ms) | P95 (ms) | P99 (ms) |
|---|---|---|---|
| sklearn_pipeline | 4.325 | 5.587 | 6.798 |
| onnx_python | 0.093 | 0.158 | 0.209 |
| onnx_batch_100 | 0.345 | 0.473 | 0.644 |

Accélération ONNX vs scikit-learn (P50, 1 ligne) : x46.5
