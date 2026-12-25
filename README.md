# BussnApp

Aplikasi kesiapan keuangan UMKM. Acuan: `docs/PRD_Teknis_BussnApp_Fix.md`.

## Struktur
- `backend/`: FastAPI + PostgreSQL + Redis (Rido, Febri)
- `frontend/`: Flutter (Arya, Agam, Said)
- `contracts/`: kontrak API; sumber kebenaran bersama backend dan frontend
- `docs/`: PRD, MVP, UML/ERD

## Alur kerja (PRD 7.3)
- Cabang tetap: `main` (hanya RC/rilis) dan `develop` (integrasi).
- Cabang kerja dari `develop`: `feat/<ID>-<slug>` (mis. `feat/A-02-login`), `fix/<slug>`,
  `contract/<gelombang>-<slug>`, `chore/<slug>`. Hapus cabang setelah merge.
- Commit: Conventional Commits + ID fitur, mis. `feat(A-02): login JWT`.
- PR: judul `[A-02] ...`, satu ID fitur per PR.
- Merge: squash ke `develop`.
- Merge ke `develop` setelah CI hijau. Reviewer tidak diwajibkan.
- Perubahan di `contracts/` dan `backend/migrations/`: kabari grup sebelum merge.
- Rahasia (kunci AES, kunci AI) tidak pernah di-commit.

## Kontrak API
`contracts/openapi.json` dihasilkan dari backend; jangan diedit tangan. Perubahan kontrak
lewat cabang `contract/<gelombang>-<slug>` dan diumumkan ke tim.

## Menjalankan Aplikasi

### 1. Backend (`backend/`)
Jalankan dari folder `backend/` (butuh Docker untuk PostgreSQL 16 & Redis):
```powershell
uv sync
copy .env.example .env        # Mac/Linux: cp .env.example .env
docker compose up -d
uv run alembic upgrade head
uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```
Dokumentasi API interaktif: `http://localhost:8000/docs`. Detail tambahan di `backend/README.md`.

### 2. Frontend (`frontend/`)
Jalankan dari folder `frontend/` (butuh Flutter dengan Dart SDK `>= 3.14.4`):
```powershell
flutter pub get

# Mode Demo (tanpa backend, data lokal):
flutter run -d chrome

# Mode Real Backend — Chrome (pastikan backend aktif di port 8000):
flutter run -d chrome --dart-define=USE_DEMO=false --dart-define=API_URL=http://localhost:8000/api/v1

# Mode Real Backend — Android Emulator:
flutter run --dart-define=USE_DEMO=false --dart-define=API_URL=http://10.0.2.2:8000/api/v1
```
Detail tambahan & cara build rilis lihat `frontend/README.md`.