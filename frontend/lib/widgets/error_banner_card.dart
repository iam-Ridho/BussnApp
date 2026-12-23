import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';
import 'bussn_button.dart';

/// Kotak keadaan galat / peringatan bergaya alert login terkunci (195143.png).
class ErrorBannerCard extends StatelessWidget {
  const ErrorBannerCard({
    super.key,
    required this.title,
    required this.message,
    this.emphasisText,
    this.retryLabel,
    this.onRetry,
  });

  final String title;
  final String message;
  final String? emphasisText;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BussnSpacing.lg),
      decoration: BoxDecoration(
        color: BussnColors.surfaceInput,
        borderRadius: BussnRadius.inputAll,
        border: Border.all(color: BussnColors.primaryPressed, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: BussnColors.textPrimary,
                    width: 1.6,
                  ),
                ),
                child: const Icon(
                  Icons.priority_high_rounded,
                  size: 16,
                  color: BussnColors.textPrimary,
                ),
              ),
              const SizedBox(width: BussnSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: BussnTypography.title16,
                ),
              ),
            ],
          ),
          const SizedBox(height: BussnSpacing.sm),
          Text(
            message,
            style: BussnTypography.body14.copyWith(
              color: BussnColors.textMuted,
            ),
          ),
          if (emphasisText != null) ...[
            const SizedBox(height: BussnSpacing.xs),
            Text(
              emphasisText!,
              style: BussnTypography.body14Medium,
            ),
          ],
          if (retryLabel != null && onRetry != null) ...[
            const SizedBox(height: BussnSpacing.md),
            BussnButton(
              label: retryLabel!,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}
