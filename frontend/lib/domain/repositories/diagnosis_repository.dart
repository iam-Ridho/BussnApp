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

  Future<GrowthProjectionData?> projectGrowth({
    required String goalId,
    required String capitalRange,
  });

  Future<GrowthPlanData> saveGrowthPlan(GrowthPlanData plan);

  Future<DiagnosisNarrativeData?> getNarrative();

  Future<List<ScoreHistoryPointData>> getScoreHistory();

  Future<List<AnomalyItemData>> getAnomalies();

  Future<void> patchAnomaly(String id, String status);

  Future<void> snoozeProblem(String problemId);
}
