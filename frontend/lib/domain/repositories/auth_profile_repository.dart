import '../models/app_models.dart';

/// Antarmuka repository autentikasi, profil usaha, dan pengaturan aplikasi.
/// Tim backend cukup mengganti implementasi di `lib/data/demo/`.
abstract interface class AuthProfileRepository {
  Future<AuthStateData> loadAuth();

  Future<AuthActionResult> login({
    required String email,
    required String password,
  });

  Future<AuthActionResult> register({
    required String name,
    required String email,
    required String password,
    required bool aiConsent,
  });

  Future<void> logout();

  Future<void> deleteAccount();

  Future<BusinessProfileData> loadProfile();

  Future<BusinessProfileData> saveProfile(
    BusinessProfileData profile, {
    bool markSetupComplete = true,
  });

  Future<AppPreferencesData> loadPreferences();

  Future<AppPreferencesData> setAiConsent(bool enabled);

  Future<AppPreferencesData> setReduceMotion(bool enabled);

  Future<AppPreferencesData> setOfflinePreview(bool enabled);

  Future<AppPreferencesData> setScenario(DemoScenario scenario);

  Future<AppPreferencesData> toggleDayOneStep(int stepIndex);

  Future<void> resetDemoData();
}
