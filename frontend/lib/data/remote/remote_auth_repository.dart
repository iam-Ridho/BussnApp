part of 'remote_repositories.dart';

class RemoteAuthProfileRepository implements AuthProfileRepository {
  RemoteAuthProfileRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<AuthStateData> loadAuth() async {
    final hasTok = await _api.hasToken();
    if (!hasTok) {
      return _localStore.auth.copyWith(isLoggedIn: false);
    }
    try {
      final me = await _api.get('/me') as Map<String, dynamic>;
      final user = me['user'] as Map<String, dynamic>;
      final biz = me['business'] as Map<String, dynamic>?;
      final setupDone = (biz?['setup_complete'] as bool?) ?? false;
      final updated = _localStore.auth.copyWith(
        email: (user['email'] as String?) ?? _localStore.auth.email,
        name: (biz?['name'] as String?) ?? _localStore.auth.name,
        isLoggedIn: true,
        hasCompletedSetup: setupDone,
        failedAttempts: 0,
        isLocked: false,
      );
      _localStore.auth = updated;
      await _localStore.persist();
      return updated;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _api.clearTokens();
        return _localStore.auth.copyWith(isLoggedIn: false);
      }
      rethrow;
    }
  }

  @override
  Future<AuthActionResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _api.post(
        '/auth/login',
        body: {'email': email.trim(), 'password': password},
      ) as Map<String, dynamic>;
      await _api.saveTokens(
        accessToken: res['access_token'] as String,
        refreshToken: res['refresh_token'] as String,
      );
      final auth = await loadAuth();
      return AuthActionResult(
        success: true,
        needsSetup: !auth.hasCompletedSetup,
      );
    } on ApiException catch (e) {
      return AuthActionResult(
        success: false,
        locked: e.statusCode == 429 || e.code == 'ACCOUNT_LOCKED',
        errorMessage: e.message,
      );
    }
  }

  @override
  Future<AuthActionResult> register({
    required String name,
    required String email,
    required String password,
    required bool aiConsent,
  }) async {
    try {
      await _api.post(
        '/auth/register',
        body: {
          'email': email.trim(),
          'password': password,
          'consents': [
            {
              'type': 'financial_processing',
              'version': 'v1',
              'granted': true,
            },
            {
              'type': 'ai_processing',
              'version': 'v1',
              'granted': aiConsent,
            },
          ],
        },
      );
      final loginRes = await login(email: email, password: password);
      if (loginRes.success) {
        _localStore.auth = _localStore.auth.copyWith(name: name);
        _localStore.preferences =
            _localStore.preferences.copyWith(aiConsentEnabled: aiConsent);
        await _localStore.persist();
      }
      return loginRes;
    } on ApiException catch (e) {
      return AuthActionResult(success: false, errorMessage: e.message);
    }
  }

  @override
  Future<void> logout() async {
    final rt = await _api.refreshToken;
    if (rt != null && rt.isNotEmpty) {
      try {
        await _api.post('/auth/logout', body: {'refresh_token': rt});
      } catch (_) {}
    }
    await _api.clearTokens();
    _localStore.auth = _localStore.auth.copyWith(isLoggedIn: false);
    await _localStore.persist();
  }

  @override
  Future<void> deleteAccount() async {
    await _api.delete(
      '/me',
      body: {'password': _localStore.auth.password},
    );
    await _api.clearTokens();
    await _localStore.resetToDefault(keepLoggedIn: false);
  }

  @override
  Future<BusinessProfileData> loadProfile() async {
    if (!await _api.hasToken()) return _localStore.profile;
    try {
      final res = await _api.get('/business') as Map<String, dynamic>;
      final b = res['business'] as Map<String, dynamic>;
      final accounts = (res['accounts'] as List<dynamic>? ?? const []);
      final assets = (res['assets'] as List<dynamic>? ?? const []);
      final debts = (res['debts'] as List<dynamic>? ?? const []);
      final openingCash = accounts.isNotEmpty
          ? ((accounts.first as Map<String, dynamic>)['opening_balance'] as num?)
                  ?.toInt() ??
              0
          : 0;
      final totalAssets = assets.fold<int>(
        0,
        (sum, e) => sum + (((e as Map<String, dynamic>)['value'] as num?)?.toInt() ?? 0),
      );
      final totalDebt = debts.fold<int>(
        0,
        (sum, e) =>
            sum + (((e as Map<String, dynamic>)['remaining'] as num?)?.toInt() ?? 0),
      );
      final firstDebt =
          debts.isNotEmpty ? debts.first as Map<String, dynamic> : null;
      final profile = _localStore.profile.copyWith(
        businessName: (b['name'] as String?) ?? '',
        category: (b['jenis_usaha'] as String?) ?? _localStore.profile.category,
        nibStatus: _mapNibFromApi((b['nib_status'] as String?) ?? 'belum'),
        separationStatus: (b['rekening_terpisah'] as bool? ?? false)
            ? BussnDummy.separationOptions.first
            : BussnDummy.separationOptions[1],
        initialCash: openingCash,
        initialCapital: (b['modal_awal'] as num?)?.toInt() ?? 0,
        initialAsset: totalAssets,
        hasDebt: debts.isNotEmpty,
        lenderName: (firstDebt?['creditor'] as String?) ?? 'Tidak ada',
        initialDebt: totalDebt,
        monthlyInstallment:
            (firstDebt?['monthly_installment'] as num?)?.toInt() ?? 0,
      );
      _localStore.profile = profile;
      await _localStore.persist();
      return profile;
    } on ApiException {
      return _localStore.profile;
    }
  }

  @override
  Future<BusinessProfileData> saveProfile(
    BusinessProfileData profile, {
    bool markSetupComplete = true,
  }) async {
    await _api.put(
      '/business/profile',
      body: {
        'name': profile.businessName,
        'jenis_usaha': profile.category,
        'lama_usaha_bulan': _parseMonths(profile.duration),
        'jumlah_karyawan': _parseEmployees(profile.employeeCount),
        'nib_status': _mapNibToApi(profile.nibStatus),
        'rekening_terpisah':
            profile.separationStatus == BussnDummy.separationOptions.first,
      },
    );
    await _api.put(
      '/business/setup',
      body: {
        'saldo_kas_awal': profile.initialCash,
        'modal_awal': profile.initialCapital,
        'assets': profile.initialAsset > 0
            ? [
                {'name': 'Aset Tetap Awal', 'value': profile.initialAsset}
              ]
            : <Map<String, dynamic>>[],
        'debts': profile.hasDebt && profile.initialDebt > 0
            ? [
                {
                  'creditor': profile.lenderName,
                  'remaining': profile.initialDebt,
                  'monthly_installment': profile.monthlyInstallment,
                }
              ]
            : <Map<String, dynamic>>[],
        'lewati': !markSetupComplete,
      },
    );
    _localStore.profile = profile;
    if (markSetupComplete) {
      _localStore.auth = _localStore.auth.copyWith(hasCompletedSetup: true);
    }
    await _localStore.persist();
    return profile;
  }

  @override
  Future<AppPreferencesData> loadPreferences() async {
    return _localStore.preferences;
  }

  @override
  Future<AppPreferencesData> setAiConsent(bool enabled) async {
    if (await _api.hasToken()) {
      await _api.put(
        '/me/consents',
        body: {'type': 'ai_processing', 'version': 'v1', 'granted': enabled},
      );
    }
    final next = _localStore.preferences.copyWith(aiConsentEnabled: enabled);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> setReduceMotion(bool enabled) async {
    final next = _localStore.preferences.copyWith(reduceMotion: enabled);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> setOfflinePreview(bool enabled) async {
    final next = _localStore.preferences.copyWith(offlinePreview: enabled);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> setScenario(DemoScenario scenario) async {
    final next = _localStore.preferences.copyWith(scenario: scenario);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<AppPreferencesData> toggleDayOneStep(int stepIndex) async {
    final steps = List<int>.from(_localStore.preferences.completedDayOneSteps);
    if (steps.contains(stepIndex)) {
      steps.remove(stepIndex);
    } else {
      steps.add(stepIndex);
    }
    final next = _localStore.preferences.copyWith(completedDayOneSteps: steps);
    _localStore.preferences = next;
    await _localStore.persist();
    return next;
  }

  @override
  Future<void> resetDemoData() => _localStore.resetToDefault();
}

