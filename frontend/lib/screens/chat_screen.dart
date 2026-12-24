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
import '../widgets/bussn_illustration.dart';
import '../widgets/empty_state.dart';

/// Layar Konsultasi AI mengacu 201445.png:
/// latar `aiGlow`, maskot robot 3D 96 dp dalam lingkaran emas (pop 1 kali),
/// gelembung chat berekor radius 18/6, dan chip keycap krem.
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
    final reduced = BussnMotion.isReduced(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konsultasi AI'),
        backgroundColor: BussnColors.bg,
        elevation: 0,
        actions: [
          if (aiEnabled && messages.isNotEmpty)
            BussnPressable(
              onTap: () =>
                  ref.read(bussnAppProvider.notifier).clearChatHistory(),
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
          gradient: BussnGradients.aiGlow,
        ),
        child: !aiEnabled
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(BussnSpacing.page),
                  child: EmptyState(
                    art: BussnArt.robot,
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
                          // Maskot robot 3D 96 dp di dalam lingkaran emas (pop 1 kali)
                          Center(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: reduced ? 1.0 : 0.84,
                                end: 1.0,
                              ),
                              duration: BussnMotion.oneShot(context, 340),
                              curve: Curves.easeOutBack,
                              builder: (context, s, child) =>
                                  Transform.scale(scale: s, child: child),
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  gradient: BussnGradients.goldFace,
                                  shape: BoxShape.circle,
                                  boxShadow: BussnShadows.keycap(
                                    BussnColors.primaryLip,
                                  ),
                                ),
                                child: const Center(
                                  child: BussnIllustration(
                                    art: BussnArt.robot,
                                    size: 94,
                                  ),
                                ),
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
                            'Dari analisis kondisi, insight, rekomendasi, hingga rencana pertumbuhan usahamu.',
                            style: BussnTypography.body14.copyWith(
                              color: BussnColors.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: BussnSpacing.lg),
                          BussnButton(
                            label: 'Analisis Kondisi Usahaku',
                            leadingIcon: Icons.analytics_outlined,
                            onPressed: () => _sendMessage(
                              BussnDummyData4C.quickPrompts.first,
                            ),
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
                          for (final prompt
                              in BussnDummyData4C.quickPrompts) ...[
                            BussnPressable(
                              onTap: () => _sendMessage(prompt),
                              semanticLabel: prompt,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: BussnSpacing.lg,
                                    vertical: BussnSpacing.md,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BussnColors.surfaceCard,
                                    borderRadius: BussnRadius.tileAll,
                                    border: Border.all(
                                      color: BussnColors.border,
                                    ),
                                    boxShadow: BussnShadows.keycap(
                                      BussnColors.creamLip,
                                      pressed: true,
                                    ),
                                  ),
                                  child: Text(
                                    prompt,
                                    style: BussnTypography.body14Medium.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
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
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final prompt
                                  in BussnDummyData4C.quickPrompts)
                                BussnChip(
                                  label: prompt,
                                  onTap: () => _sendMessage(prompt),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Input kapsul lembut bergaya 201445.png
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      BussnSpacing.page,
                      BussnSpacing.sm,
                      BussnSpacing.page,
                      MediaQuery.paddingOf(context).bottom + BussnSpacing.md,
                    ),
                    decoration: BoxDecoration(
                      color: BussnColors.bgWarm.withValues(alpha: 0.92),
                      border: const Border(
                        top: BorderSide(color: BussnColors.hairline),
                      ),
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
                              fillColor: BussnColors.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  BussnRadius.chatInput,
                                ),
                                borderSide: const BorderSide(
                                  color: BussnColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  BussnRadius.chatInput,
                                ),
                                borderSide: const BorderSide(
                                  color: BussnColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  BussnRadius.chatInput,
                                ),
                                borderSide: const BorderSide(
                                  color: BussnColors.primaryPressed,
                                  width: 1.8,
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
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Container(
                              width: BussnSpacing.touchMin,
                              height: BussnSpacing.touchMin,
                              decoration: BoxDecoration(
                                gradient: BussnGradients.goldFace,
                                shape: BoxShape.circle,
                                boxShadow: BussnShadows.keycap(
                                  BussnColors.primaryLip,
                                  pressed: true,
                                ),
                              ),
                              child: const Icon(
                                Icons.send_rounded,
                                color: BussnColors.textPrimary,
                                size: 20,
                              ),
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
          padding: const EdgeInsets.all(BussnSpacing.md + 2),
          decoration: BoxDecoration(
            color: isUser ? null : BussnColors.surface,
            gradient: isUser ? BussnGradients.goldFace : null,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 6),
              bottomRight: Radius.circular(isUser ? 6 : 18),
            ),
            border: isUser ? null : Border.all(color: BussnColors.hairline),
            boxShadow: isUser
                ? BussnShadows.keycap(BussnColors.primaryLip, pressed: true)
                : BussnShadows.soft,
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
                const SizedBox(height: BussnSpacing.sm + 2),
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
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomRight: Radius.circular(18),
              bottomLeft: Radius.circular(6),
            ),
            border: Border.all(color: BussnColors.hairline),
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
              Text('Mengetik...', style: BussnTypography.caption12),
            ],
          ),
        ),
      ),
    );
  }
}
