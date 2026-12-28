part of 'remote_repositories.dart';

class RemoteDiagnosisRepository implements DiagnosisRepository {
  RemoteDiagnosisRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<DiagnosisScenarioSnapshot> getDiagnosis(DemoScenario scenario) async {
    final fallback =
        await DemoDiagnosisRepository(_localStore).getDiagnosis(scenario);
    if (!await _api.hasToken()) return fallback;
    try {
      final diag = await _api.get('/diagnosis') as Map<String, dynamic>;
      final gate = await _api.get('/diagnosis/gate') as Map<String, dynamic>;
      final probRes = await _api.get('/problems') as Map<String, dynamic>;
      final conf = diag['confidence'] as Map<String, dynamic>? ?? const {};
      final levelStr = ((conf['level'] as String?) ?? 'sedang').toLowerCase();
      final level = ConfidenceLevel.values.firstWhere(
        (e) => e.name == levelStr,
        orElse: () => ConfidenceLevel.sedang,
      );
      final reasons = (gate['reasons'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();
      final probItems = (probRes['items'] as List<dynamic>? ?? const []);
      final liveProblems = probItems
          .where((raw) => (raw as Map<String, dynamic>)['rank'] != null)
          .map((raw) {
        final m = raw as Map<String, dynamic>;
        final sevStr = ((m['severity'] as String?) ?? 'sedang').toLowerCase();
        final sev = ProblemSeverity.values.firstWhere(
          (e) => e.name == sevStr,
          orElse: () => ProblemSeverity.sedang,
        );
        return ProblemSample(
          id: m['id'] as String?,
          title: (m['title'] as String?) ?? (m['rule_id'] as String?) ?? 'Masalah',
          triggerText: 'Prioritas ${m['priority'] ?? 1}',
          severity: sev,
          description: (m['summary'] as String?) ??
              'Dampak ${m['dampak'] ?? '-'} • Kemudahan ${m['kemudahan'] ?? '-'}',
        );
      }).toList();

      final indItems = (diag['indicators'] as List<dynamic>? ?? const []);
      final liveIndicators = indItems.map((raw) {
        final m = raw as Map<String, dynamic>;
        final code = (m['code'] as String?) ?? '';
        final icon = switch (code) {
          'P' => Icons.percent_rounded,
          'L' => Icons.payments_outlined,
          'K' => Icons.account_balance_wallet_rounded,
          'S' => Icons.call_split_rounded,
          'D' => Icons.edit_calendar_rounded,
          'A' => Icons.assignment_turned_in_rounded,
          'G' => Icons.trending_up_rounded,
          _ => Icons.analytics_outlined,
        };
        final available = (m['available'] as bool?) ?? false;
        final scoreVal = available ? (m['score'] as num?)?.toInt() : null;
        final missing = m['missing_requirement'] as String?;
        return IndicatorDetailSample(
          indicator: IndicatorSample(
            name: (m['name'] as String?) ?? code,
            score: scoreVal,
            icon: icon,
            requirementNote: missing,
          ),
          summary: missing ??
              (scoreVal != null
                  ? 'Skor indikator $scoreVal/100 berdasarkan data usahamu.'
                  : 'Data belum mencukupi untuk menilai indikator ini.'),
          tip: available
              ? 'Pertahankan pencatatan rutin agar indikator ini tetap akurat.'
              : (missing ?? 'Lengkapi catatan transaksi untuk membuka indikator ini.'),
        );
      }).toList();

      final bepMap = diag['breakeven'] as Map<String, dynamic>?;
      final bepOmzet = (bepMap?['bep_harian'] as num?)?.toInt();
      final bepUnits = (bepMap?['bep_unit'] as num?)?.toInt();
      final hariData = (diag['hari_data'] as num?)?.toInt() ?? 0;
      final nInd = (diag['n_ind'] as num?)?.toInt() ?? liveIndicators.length;
      final isProvisional = (diag['is_provisional'] as bool?) ?? true;
      final confReason = (conf['reason'] as String?) ??
          (hariData < 5
              ? 'Data transaksi masih kurang dari 5 hari.'
              : 'Dihitung dari $hariData hari data.');

      final rawCategory = (diag['category'] as String?) ?? fallback.scoreSummary;
      final summaryText = isProvisional
          ? 'Skor awal sementara ($nInd dari 7 indikator) — butuh min. 5 hari catatan transaksi agar stabil.'
          : rawCategory;

      return DiagnosisScenarioSnapshot(
        scenario: scenario,
        score: (diag['score'] as num?)?.toInt() ?? 0,
        scoreSummary: summaryText,
        streakLabel: hariData == 0 ? '0 hari' : '$hariData hari data',
        streakNote: hariData == 0
            ? 'Catat transaksi pertamamu hari ini untuk mulai membangun konsistensi.'
            : 'Total $hariData hari data transaksi tercatat.',
        confidence: ConfidenceSample(
          level: level,
          shortReason: confReason,
          suggestion: level == ConfidenceLevel.rendah
              ? 'Catat transaksi harian secara rutin agar keyakinan skor meningkat.'
              : 'Pertahankan pencatatan rutin agar skor dan laporan tetap akurat.',
          factors: [
            ConfidenceFactor('Hari data tercatat', '$hariData hari'),
            ConfidenceFactor('Indikator aktif', '$nInd dari 7 indikator'),
            ConfidenceFactor(
              'Status skor',
              isProvisional ? 'Sementara (data awal)' : 'Stabil',
            ),
          ],
        ),
        indicators: liveIndicators,
        bepRevenueText: bepOmzet != null ? formatRupiah(bepOmzet) : '-',
        bepUnitsText: bepUnits != null ? '$bepUnits unit/hari' : '-',
        bepNote: (bepMap?['keterangan'] as String?) ??
            'Catat penjualan dan biaya rutin agar titik impas dapat dihitung.',
        problems: liveProblems,
        growthUnlocked: (gate['met'] as bool?) ?? false,
        growthUnlockReason: reasons.join(' • '),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) return fallback;
      rethrow;
    }
  }

  @override
  Future<List<ActionPlanData>> getActionPlans() async {
    if (!await _api.hasToken()) return _localStore.actionPlans;
    try {
      final res = await _api.get('/action-cards') as Map<String, dynamic>;
      final cards = (res['cards'] as List<dynamic>? ?? const []);
      return cards.map((raw) {
        final m = raw as Map<String, dynamic>;
        final st = (m['status'] as String?) ?? 'belum_mulai';
        final status = st == 'selesai'
            ? ActionStatus.selesai
            : (st == 'dikerjakan'
                ? ActionStatus.sedangJalan
                : ActionStatus.belumMulai);
        return ActionPlanData(
          id: m['id'] as String,
          title: m['title'] as String,
          targetDate: (m['target_date'] as String?) ?? 'Target: 14 hari',
          status: status,
          isPriority: ((m['rank'] as num?)?.toInt() ?? 9) == 1,
          verifiedByData: (m['verified_by_data'] as bool?) ?? false,
          iconKey: 'flag',
        );
      }).toList();
    } on ApiException {
      return _localStore.actionPlans;
    }
  }

  @override
  Future<ActionPlanData> addActionFromProblem(ProblemSample problem) async {
    await _api.post('/action-plan/generate');
    final cards = await getActionPlans();
    if (cards.isNotEmpty) return cards.first;
    return ActionPlanData(
      id: 'empty',
      title: problem.title,
      targetDate: 'Target: 14 hari',
      status: ActionStatus.belumMulai,
      isPriority: false,
      verifiedByData: false,
      iconKey: 'flag',
    );
  }

  @override
  Future<ActionPlanData> updateActionStatus(
    String id,
    ActionStatus nextStatus,
  ) async {
    final apiStatus = nextStatus == ActionStatus.selesai
        ? 'selesai'
        : (nextStatus == ActionStatus.sedangJalan
            ? 'dikerjakan'
            : 'belum_mulai');
    await _api.patch('/action-cards/$id', body: {'status': apiStatus});
    final list = await getActionPlans();
    return list.firstWhere(
      (e) => e.id == id,
      orElse: () => ActionPlanData(
        id: id,
        title: 'Aksi',
        targetDate: 'Target',
        status: nextStatus,
        isPriority: false,
        verifiedByData: false,
        iconKey: 'flag',
      ),
    );
  }

  @override
  Future<GrowthPlanData> getGrowthPlan() async => _localStore.growthPlan;

  String _mapGrowthGoalToApi(String uiGoalId) {
    switch (uiGoalId) {
      case 'stok':
      case 'tambah_stok':
        return 'tambah_stok';
      case 'cabang':
      case 'buka_cabang':
        return 'buka_cabang';
      default:
        return 'tambah_alat';
    }
  }

  (int, int) _parseCapitalRange(String range) {
    if (range.contains('3–5') || range.contains('3-5')) {
      return (3000000, 5000000);
    }
    if (range.contains('5–10') || range.contains('5-10')) {
      return (5000000, 10000000);
    }
    if (range.contains('10–20') || range.contains('10-20')) {
      return (10000000, 20000000);
    }
    if (range.contains('20')) {
      return (20000000, 35000000);
    }
    return (3000000, 5000000);
  }

  @override
  Future<GrowthProjectionData?> projectGrowth({
    required String goalId,
    required String capitalRange,
  }) async {
    if (!await _api.hasToken()) return null;
    try {
      final (invMin, invMax) = _parseCapitalRange(capitalRange);
      final res = await _api.post(
        '/growth/projection',
        body: {
          'goal': _mapGrowthGoalToApi(goalId),
          'investasi_min': invMin,
          'investasi_maks': invMax,
        },
      ) as Map<String, dynamic>;
      final mk = res['modal_kerja'] as Map<String, dynamic>? ?? const {};
      return GrowthProjectionData(
        kebutuhanDisplay: (res['kebutuhan_display'] as String?) ?? '-',
        modalKerjaDisplay: (mk['display'] as String?) ?? '-',
        paybackDisplay: (res['payback_display'] as String?) ?? '-',
        warnings: (res['warnings'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        hariData: (res['hari_data'] as num?)?.toInt() ?? 0,
        minDataMet: (res['min_data_met'] as bool?) ?? false,
        disclaimer: (res['disclaimer'] as String?) ?? '',
      );
    } on ApiException {
      return null;
    }
  }

  @override
  Future<GrowthPlanData> saveGrowthPlan(GrowthPlanData plan) async {
    if (await _api.hasToken()) {
      final (invMin, invMax) = _parseCapitalRange(plan.capitalRange);
      final res = await _api.post(
        '/growth/plan',
        body: {
          'goal': _mapGrowthGoalToApi(plan.goalId),
          'investasi_min': invMin,
          'investasi_maks': invMax,
        },
      ) as Map<String, dynamic>;
      final rawStages = (res['stages'] as List<dynamic>? ?? const []);
      final stages = rawStages.map((raw) {
        final s = raw as Map<String, dynamic>;
        return GrowthPlanStageData(
          tahap: (s['tahap'] as num?)?.toInt() ?? 1,
          minggu: (s['minggu'] as String?) ?? '',
          tujuan: (s['tujuan'] as String?) ?? '',
          aktivitas: (s['aktivitas'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
          indikatorKeberhasilan:
              (s['indikator_keberhasilan'] as String?) ?? '',
        );
      }).toList();
      final updated = plan.copyWith(
        ringkasan: res['ringkasan'] as String?,
        banner: res['banner'] as String?,
        stages: stages,
      );
      _localStore.growthPlan = updated;
      await _localStore.persist();
      return updated;
    }
    _localStore.growthPlan = plan;
    await _localStore.persist();
    return plan;
  }

  @override
  Future<DiagnosisNarrativeData?> getNarrative() async {
    if (!await _api.hasToken()) return null;
    try {
      final now = DateTime.now();
      final today = _iso(now);
      final monthStart = _iso(DateTime(now.year, now.month, 1));
      final res = await _api.post(
        '/ai/narrative',
        body: {
          'period': {'start': monthStart, 'end': today},
        },
      ) as Map<String, dynamic>;
      final rawHighlights = (res['highlights'] as List<dynamic>? ?? const []);
      return DiagnosisNarrativeData(
        narrative: (res['narrative'] as String?) ?? '',
        highlights: rawHighlights
            .map((h) => ((h as Map<String, dynamic>)['text'] as String?) ?? '')
            .where((t) => t.isNotEmpty)
            .toList(),
        caveat: (res['caveat'] as String?) ?? '',
        fallbackUsed: (res['fallback_used'] as bool?) ?? false,
        label: res['label'] as String?,
      );
    } on ApiException {
      return null;
    }
  }

  @override
  Future<List<ScoreHistoryPointData>> getScoreHistory() async {
    if (!await _api.hasToken()) return const [];
    try {
      final res =
          await _api.get('/diagnosis/history') as Map<String, dynamic>;
      final snaps = (res['snapshots'] as List<dynamic>? ?? const []);
      return snaps.map((raw) {
        final m = raw as Map<String, dynamic>;
        final rawMonth = (m['month'] as String?) ?? '';
        final parts = rawMonth.split('-');
        final label = parts.length >= 2 ? '${parts[1]}/${parts[0]}' : rawMonth;
        return ScoreHistoryPointData(
          monthLabel: label,
          score: (m['score'] as num?)?.toInt() ?? 0,
          category: (m['category'] as String?) ?? '-',
          confidenceLevel: (m['confidence_level'] as String?) ?? 'sedang',
          deltaPrev: (m['delta_prev'] as num?)?.toInt(),
          isLive: (m['is_live'] as bool?) ?? false,
        );
      }).toList();
    } on ApiException {
      return const [];
    }
  }

  @override
  Future<List<AnomalyItemData>> getAnomalies() async {
    if (!await _api.hasToken()) return const [];
    try {
      final res = await _api.get('/anomalies') as Map<String, dynamic>;
      final items = (res['items'] as List<dynamic>? ?? const []);
      return items.map((raw) {
        final m = raw as Map<String, dynamic>;
        return AnomalyItemData(
          id: m['id'] as String,
          code: (m['code'] as String?) ?? 'A01',
          severity: (m['severity'] as String?) ?? 'Sedang',
          summary: (m['summary'] as String?) ?? 'Terdeteksi anomali catatan.',
        );
      }).toList();
    } on ApiException {
      return const [];
    }
  }

  @override
  Future<void> patchAnomaly(String id, String status) async {
    await _api.patch('/anomalies/$id', body: {'status': status});
  }

  @override
  Future<void> snoozeProblem(String problemId) async {
    await _api.patch('/problems/$problemId', body: {'status': 'diabaikan'});
  }
}

