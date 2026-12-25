# Laporan Gate Rilis (backend)

- Dibuat: 2026-12-24T05:02:37+00:00
- RC: rc1, dibekukan 2026-12-23T21:55:44+00:00
- scoring_config: {'enabled': 2, 'weights': 1} sha256 4c044e7c8b795c6f
- rule_config: sha256 ed57b07f96c883ea
- Prompt: {'narrative': 'narrative.v1', 'action_plan': 'action_plan.v1', 'consult': 'consult.v1', 'growth_plan': 'growth_plan.v1'}
- Penyedia AI di build ini: mock (adaptor OpenAI/Gemini belum dipasang)
- Lint ruff: hijau
- Suite penuh: 313 lulus dari 313 (0 dilewati) -> hijau

| ID | Status | Keterangan |
| --- | --- | --- |
| K1 | TIDAK DAPAT DIUKUR DI BACKEND | butuh penyedia OCR asli dan log ocr_latency_ms (Q-03) |
| K2 | LULUS | {"status": "LULUS", "p95_ms": 166.5, "p99_ms": 287.8, "median_ms": 49.3, "requests": 14206, "server_5xx": 0, "unexpected_status": 0} |
| K3 | TIDAK DAPAT DIUKUR DI BACKEND | frame rate aplikasi Flutter (Q-11) |
| K4 | TIDAK DAPAT DIUKUR DI BACKEND | akurasi OCR 150 struk (Q-02) |
| K5 | LULUS | korpus AI: 12/12 tes lulus; audit manual 50 respons/minggu belum ada |
| K6 | LULUS | PDP otomatis: 10/10; PDP-05 butuh pemindaian TLS 1.3 di staging |
| K7 | LULUS | golden: 81/81 |
| K8 | TIDAK DAPAT DIUKUR DI BACKEND | sesi bebas crash dari Sentry di staging (Q-09) |
| K9 | TIDAK DAPAT DIUKUR DI BACKEND | uji usabilitas 5 pelaku UMKM (Q-10) |

## Daftar periksa UU PDP (K6)

| Item | Hasil |
| --- | --- |
| PDP-01 | lulus |
| PDP-02 | lulus |
| PDP-03 | lulus |
| PDP-04 | lulus |
| PDP-05 | lulus |
| PDP-06 | lulus |
| PDP-07 | lulus |
| PDP-08 | lulus |
| PDP-09 | lulus |
| PDP-10 | lulus |

Cacat terbuka: lihat bagian 'Perlu ditinjau' pada ringkasan Tahap 6.
