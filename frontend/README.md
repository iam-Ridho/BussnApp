# Frontend (Flutter)

Aplikasi Flutter BussnApp (Android, iOS, dan Web/Chrome). Membutuhkan Dart SDK `>= 3.14.4`. Semua perintah dijalankan dari folder `frontend/`.

## Pertama kali
```powershell
flutter pub get
flutter analyze
```

## Menjalankan

### 1. Mode Demo (tanpa backend, data lokal)
```powershell
flutter run -d chrome
# atau di Android Emulator:
flutter run
```

### 2. Mode Real Backend (terhubung ke FastAPI)
Pastikan backend sudah berjalan di port `8000` (lihat `backend/README.md`).

- **Chrome / Web:**
  ```powershell
  flutter run -d chrome --dart-define=USE_DEMO=false --dart-define=API_URL=http://localhost:8000/api/v1
  ```
- **Android Emulator:**
  ```powershell
  flutter run --dart-define=USE_DEMO=false --dart-define=API_URL=http://10.0.2.2:8000/api/v1
  ```
- **HP Fisik (satu jaringan Wi-Fi):**
  Gunakan IP LAN laptop yang menjalankan backend `--host 0.0.0.0`, mis. `http://192.168.1.10:8000/api/v1`.

> **Catatan login Mode Real:** Database backend tidak memiliki akun bawaan. Silakan daftar akun baru melalui layar **Daftar** di aplikasi terlebih dahulu. (Untuk Mode Demo, akun bawaan adalah `said.usaha@gmail.com` / `usahamaju2026`.)

## Build Rilis
Arahkan `API_URL` ke domain HTTPS server backend produksi:
```powershell
flutter build apk --release --dart-define=USE_DEMO=false --dart-define=API_URL=https://api.domainkamu.com/api/v1
flutter build web --release --dart-define=USE_DEMO=false --dart-define=API_URL=https://api.domainkamu.com/api/v1
```

## Aturan Arsitektur (PRD 7.3)
- Layar di `lib/screens/` hanya berinteraksi dengan `bussnAppProvider` (`lib/state/app_providers.dart`).
- Switch mode Demo/Real dikontrol di `lib/state/app_providers.dart` melalui `--dart-define=USE_DEMO`.
- Tidak ada rumus bisnis di layar: semua angka perhitungan di mode real berasal dari respons server.
