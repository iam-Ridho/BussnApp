import '../models/app_models.dart';

/// Antarmuka repository Konsultasi / Chat AI.
abstract interface class AiChatRepository {
  Future<List<ChatMessageData>> getMessages();

  Future<List<ChatMessageData>> sendMessage(
    String prompt, {
    required DemoScenario scenario,
  });

  Future<void> clearMessages();
}
