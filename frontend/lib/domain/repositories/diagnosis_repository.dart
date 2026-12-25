import '../../data/dummy.dart';
import '../models/app_models.dart';

/// Antarmuka repository Diagnosis (3 skenario tetap), Action Plan, dan Growth.
abstract interface class DiagnosisRepository {
  Future<DiagnosisScenarioSnapshot> getDiagnosis(DemoScenario scenario);

  Future<List<ActionPlanData>> getActionPlans();

  Future<ActionPlanData> addActionFromProblem(ProblemSample problem);

  Future<ActionPlanData> updateActionStatus(
    String id,
    ActionStatus nextStatus,
  );

  Future<GrowthPlanData> getGrowthPlan();

  Future<GrowthPlanData> saveGrowthPlan(GrowthPlanData plan);

  Future<CapitalProjectionResult> previewCapitalProjection({
    required String goalId,
    required int minInvestRp,
    required int maxInvestRp,
    required int workingCapitalMonths,
    bool isMarginThinOrDeclining = false,
  });

  Future<void> markAnomaly(String anomalyId, AnomalyFeedback feedback);
}
