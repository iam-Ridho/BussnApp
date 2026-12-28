part of 'remote_repositories.dart';

class RemoteAiChatRepository implements AiChatRepository {
  RemoteAiChatRepository(this._api, this._localStore);

  final BussnApiClient _api;
  final DemoLocalStore _localStore;

  @override
  Future<List<ChatMessageData>> getMessages() async {
    if (!await _api.hasToken()) return _localStore.chatMessages;
    try {
      final res = await _api.get('/ai/consult/history') as Map<String, dynamic>;
      final msgs = (res['messages'] as List<dynamic>? ?? const []);
      return msgs.reversed.map((raw) {
        final m = raw as Map<String, dynamic>;
        return ChatMessageData(
          isUser: m['role'] == 'user',
          text: (m['content'] as String?) ?? '',
        );
      }).toList();
    } on ApiException {
      return _localStore.chatMessages;
    }
  }

  @override
  Future<List<ChatMessageData>> sendMessage(
    String prompt, {
    required DemoScenario scenario,
  }) async {
    final current = List<ChatMessageData>.from(await getMessages())
      ..add(ChatMessageData(isUser: true, text: prompt));
    try {
      final res = await _api.post(
        '/ai/consult',
        body: {'question': prompt},
      ) as Map<String, dynamic>;
      final rawAnswer = (res['answer'] as String?)?.trim() ?? '';
      final rawRefusal = (res['refusal_reason'] as String?)?.trim() ?? '';
      final answer = rawAnswer.isNotEmpty
          ? rawAnswer
          : (rawRefusal.isNotEmpty ? rawRefusal : 'Tidak ada respons.');
      current.add(ChatMessageData(isUser: false, text: answer));
    } on ApiException catch (e) {
      current.add(ChatMessageData(isUser: false, text: e.message));
    }
    _localStore.chatMessages = current;
    await _localStore.persist();
    return current;
  }

  @override
  Future<void> clearMessages() async {
    if (await _api.hasToken()) {
      await _api.delete('/ai/consult/history');
    }
    _localStore.chatMessages = const [];
    await _localStore.persist();
  }
}
