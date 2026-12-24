import 'package:material_ui/material_ui.dart';
import '../data/dummy.dart';
import '../theme/tokens.dart';

/// Banner disclaimer wajib untuk layar skor, Growth, dan pratinjau PDF.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({
    super.key,
    this.text = BussnDummy.disclaimerText,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: BussnSpacing.lg,
        vertical: BussnSpacing.md,
      ),
      decoration: BoxDecoration(
        color: BussnColors.surfaceInput,
        borderRadius: BussnRadius.inputAll,
        border: Border.all(color: BussnColors.primaryPressed, width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              size: 20,
              color: BussnColors.yellowFieldText,
            ),
          ),
          const SizedBox(width: BussnSpacing.md),
          Expanded(
            child: Text(
              text,
              style: BussnTypography.caption12.copyWith(
                color: BussnColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
