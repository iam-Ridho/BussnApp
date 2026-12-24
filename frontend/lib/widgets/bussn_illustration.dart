import 'package:material_ui/material_ui.dart';
import '../theme/tokens.dart';

/// Daftar seluruh 24 aset ilustrasi BussnApp (20 3D clay + 4 flat aspek bertinta).
enum BussnArt {
  store('store.png', Icons.storefront_rounded),
  shoppingBag('shopping_bag.png', Icons.shopping_bag_rounded),
  briefcase('briefcase.png', Icons.work_rounded),
  homeStore('home_store.png', Icons.home_work_rounded),
  coin('coin.png', Icons.monetization_on_rounded),
  calendar('calendar.png', Icons.calendar_month_rounded),
  ledgerBook('ledger_book.png', Icons.menu_book_rounded),
  notepadPen('notepad_pen.png', Icons.edit_note_rounded),
  receipt('receipt.png', Icons.receipt_long_rounded),
  cashRegister('cash_register.png', Icons.point_of_sale_rounded),
  wallet('wallet.png', Icons.account_balance_wallet_rounded),
  spreadsheet('spreadsheet.png', Icons.table_chart_rounded),
  boxes('boxes.png', Icons.inventory_2_rounded),
  chartUp('chart_up.png', Icons.trending_up_rounded),
  target('target.png', Icons.track_changes_rounded),
  clipboardCheck('clipboard_check.png', Icons.assignment_turned_in_rounded),
  padlock('padlock.png', Icons.lock_rounded),
  robot('robot.png', Icons.smart_toy_rounded),
  avatarSaid('avatar_said.png', Icons.person_rounded),
  documentPdf('document_pdf.png', Icons.picture_as_pdf_rounded),
  aspectKeuangan('aspect_keuangan.png', Icons.account_balance_wallet_rounded),
  aspectAdministrasi('aspect_administrasi.png', Icons.assignment_rounded),
  aspectPemisahan('aspect_pemisahan.png', Icons.pie_chart_rounded),
  aspectPertumbuhan('aspect_pertumbuhan.png', Icons.trending_up_rounded);

  const BussnArt(this.fileName, this.fallbackIcon);

  final String fileName;
  final IconData fallbackIcon;

  String get assetPath => 'assets/illustrations/$fileName';
}

/// Menampilkan ilustrasi BussnApp dengan cacheWidth hemat memori,
/// opsi contactShadow elips lembut, dan cadangan tile pastel + ikon bertinta.
class BussnIllustration extends StatelessWidget {
  const BussnIllustration({
    super.key,
    required this.art,
    this.size = 64,
    this.contactShadow = false,
    this.fit = BoxFit.contain,
  });

  final BussnArt art;
  final double size;
  final bool contactShadow;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cachePx = (size * dpr).round().clamp(48, 960);

    final image = Image.asset(
      art.assetPath,
      width: size,
      height: size,
      fit: fit,
      cacheWidth: cachePx,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: BussnColors.primarySoft,
            borderRadius: BorderRadius.circular((size * 0.24).clamp(8, 24)),
            boxShadow: BussnShadows.keycap(BussnColors.pastelLip, pressed: true),
          ),
          child: Center(
            child: Icon(
              art.fallbackIcon,
              size: size * 0.52,
              color: BussnColors.textPrimary,
            ),
          ),
        );
      },
    );

    if (!contactShadow) return image;

    return SizedBox(
      width: size,
      height: size + (size * 0.10),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            bottom: 0,
            child: Container(
              width: size * 0.66,
              height: (size * 0.13).clamp(6.0, 18.0),
              decoration: BoxDecoration(
                borderRadius: BussnRadius.pillAll,
                gradient: RadialGradient(
                  colors: [
                    BussnColors.textPrimary.withValues(alpha: 0.14),
                    BussnColors.textPrimary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          image,
        ],
      ),
    );
  }
}
