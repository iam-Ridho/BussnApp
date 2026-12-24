import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../domain/models/app_models.dart';
import '../state/app_providers.dart';
import '../theme/motion.dart';
import '../theme/tokens.dart';
import '../widgets/bussn_button.dart';
import '../widgets/bussn_chip.dart';
import '../widgets/empty_state.dart';

/// Layar Konsultasi / Chat AI terhubung ke AiChatRepository via Riverpod.
/// Jika Izin Analisis AI dimatikan di Profil, fitur chat AI disembunyikan dan tampil layar izin.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final duration = BussnMotion.duration(
        context,
        const Duration(milliseconds: 220),
      );
      if (duration == Duration.zero) {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      } else {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _sendMessage(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    BussnMotion.lightHaptic();
    _scrollToBottom();
    await ref.read(bussnAppProvider.notifier).sendChatMessage(text);
    if (!mounted) return;
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(bussnAppProvider);
    final aiEnabled = appState.preferences.aiConsentEnabled;
    final messages = appState.chatMessages;
    final isTyping = appState.isTypingChat;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konsultasi AI'),
        backgroundColor: BussnColors.primarySoft,
        elevation: 0,
        actions: [
          if (aiEnabled && messages.isNotEmpty)
            BussnPressable(
              onTap: () => ref.read(bussnAppProvider.notifier).clearChatHistory(),
              semanticLabel: 'Bersihkan riwayat chat',
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: BussnSpacing.md),
                child: Center(
                  child: Icon(
                    Icons.delete_sweep_outlined,
                    color: BussnColors.textPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              BussnColors.primarySoft,
              Color(0xFFFFF3D1),
              BussnColors.bg,
              BussnColors.bgWarm,
            ],
            stops: [0.0, 0.25, 0.60, 1.0],
          ),
        ),
        child: !aiEnabled
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(BussnSpacing.page),
                  child: EmptyState(
                    title: 'Fitur AI sedang nonaktif',
                    message:
                        'Kamu mematikan Izin Analisis AI di Profil. Laporan, skor kesiapan, dan Action Plan tetap berjalan normal tanpa AI.',
                    actionLabel: 'Aktifkan Izin AI di Profil',
                    onAction: () => context.go('/profil'),
                  ),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(
                        BussnSpacing.page,
                        BussnSpacing.md,
                        BussnSpacing.page,
                        BussnSpacing.lg,
                      ),
                      children: [
                        if (messages.isEmpty) ...[
                          const SizedBox(height: BussnSpacing.sm),
                          Center(
                            child: Container(
                              width: 108,
                              height: 108,
                              decoration: const BoxDecoration(
                                color: BussnColors.primaryPressed,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.smart_toy_rounded,
                                size: 56,
                                color: BussnColors.surface,
                              ),
                            ),
                          ),
                          const SizedBox(height: BussnSpacing.lg),
                          Text(
                            'Satu asisten AI untuk semua kebutuhan usahamu',
                            style: BussnTypography.h3_20,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: BussnSpacing.xs),
                          Text(
                            'Tanyakan kondisi skor, margin menu, atau rencana pertumbuhan. Mode demo menggunakan jawaban tiruan lokal.',
                            style: BussnTypography.body14.copyWith(
                              color: BussnColors.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: BussnSpacing.lg),
                          BussnButton(
                            label: 'Analisis Kondisi Usahaku',
                            leadingIcon: Icons.analytics_outlined,
                            onPressed: () =>
                                _sendMessage(BussnDummyData4C.quickPrompts.first),
                          ),
                          const SizedBox(height: BussnSpacing.lg),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Flexible(
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: BussnSpacing.sm,
                                  ),
                                  child: Text(
                                    'Atau tanya langsung',
                                    style: BussnTypography.caption12,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: BussnSpacing.md),
                          for (final prompt in BussnDummyData4C.quickPrompts) ...[
                            BussnPressable(
                              onTap: () => _sendMessage(prompt),
                              semanticLabel: prompt,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BussnSpacing.lg,
                                  vertical: BussnSpacing.md,
                                ),
                                decoration: BoxDecoration(
                                  color: BussnColors.surfaceCard,
                                  borderRadius: BussnRadius.inputAll,
                                  border: Border.all(
                                    color: BussnColors.borderStrong,
                                  ),
                                ),
                                child: Text(
                                  prompt,
                                  style: BussnTypography.body14Medium,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                            const SizedBox(height: BussnSpacing.sm),
                          ],
                        ] else ...[
                          for (int i = 0; i < messages.length; i++) ...[
                            _ChatBubble(
                              message: messages[i],
                              onActionTap: messages[i].actionRoute == null
                                  ? null
                                  : () => context.push(messages[i].actionRoute!),
                            ),
                            const SizedBox(height: BussnSpacing.md),
                          ],
                          if (isTyping) ...[
                            const _TypingIndicatorBubble(),
                            const SizedBox(height: BussnSpacing.md),
                          ],
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final prompt
                                    in BussnDummyData4C.quickPrompts) ...[
                                  BussnChip(
                                    label: prompt,
                                    onTap: () => _sendMessage(prompt),
                                  ),
                                  const SizedBox(width: BussnSpacing.xs + 2),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  Container(
                    padding: EdgeInsets.fromLTRB(
                      BussnSpacing.page,
                      BussnSpacing.sm,
                      BussnSpacing.page,
                      MediaQuery.paddingOf(context).bottom + BussnSpacing.md,
                    ),
                    decoration: const BoxDecoration(
                      color: BussnColors.bgWarm,
                      border: Border(top: BorderSide(color: BussnColors.border)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputCtrl,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _sendMessage,
                            decoration: InputDecoration(
                              hintText: 'Tulis pertanyaan...',
                              filled: true,
                              fillColor: BussnColors.surfaceSubtle,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  BussnRadius.chatInput,
                                ),
                                borderSide:
                                    const BorderSide(color: BussnColors.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  BussnRadius.chatInput,
                                ),
                                borderSide:
                                    const BorderSide(color: BussnColors.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  BussnRadius.chatInput,
                                ),
                                borderSide: const BorderSide(
                                  color: BussnColors.primaryPressed,
                                  width: 1.5,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: BussnSpacing.lg,
                                vertical: BussnSpacing.md,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: BussnSpacing.sm),
                        BussnPressable(
                          onTap: () => _sendMessage(_inputCtrl.text),
                          semanticLabel: 'Kirim pertanyaan',
                          child: Container(
                            width: BussnSpacing.touchMin,
                            height: BussnSpacing.touchMin,
                            decoration: const BoxDecoration(
                              color: BussnColors.primary,
                              shape: BoxShape.circle,
                              boxShadow: BussnShadows.button,
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              color: BussnColors.textPrimary,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    this.onActionTap,
  });

  final ChatMessageData message;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          padding: const EdgeInsets.all(BussnSpacing.md),
          decoration: BoxDecoration(
            color: isUser ? BussnColors.primary : BussnColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
            border: Border.all(
              color: isUser ? BussnColors.primaryPressed : BussnColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: BussnTypography.body14.copyWith(
                  color: BussnColors.textPrimary,
                ),
              ),
              if (message.actionLabel != null && onActionTap != null) ...[
                const SizedBox(height: BussnSpacing.sm),
                BussnButton(
                  label: message.actionLabel!,
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: onActionTap,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatefulWidget {
  const _TypingIndicatorBubble();

  @override
  State<_TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<_TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BussnMotion.isReduced(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: 'Asisten sedang mengetik',
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BussnSpacing.lg,
            vertical: BussnSpacing.md,
          ),
          decoration: BoxDecoration(
            color: BussnColors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
            ),
            border: Border.all(color: BussnColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Builder(
                          builder: (_) {
                            final phase =
                                ((_controller.value - (i * 0.2)) % 1.0 + 1.0) %
                                    1.0;
                            final active = phase < 0.5;
                            return Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active
                                    ? BussnColors.primaryPressed
                                    : BussnColors.borderStrong,
                                shape: BoxShape.circle,
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(width: BussnSpacing.sm),
              Text(
                'Mengetik...',
                style: BussnTypography.caption12,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
