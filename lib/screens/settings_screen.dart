import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/pos_provider.dart';
import '../sheets/settings_sheets.dart';
import '../widgets/chrome_widgets.dart';
import '../widgets/common_ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pos = context.watch<PosProvider>();
    final bottomPad = MediaQuery.of(context).padding.bottom + 170.0;

    final printerSubtitle = pos.isPrinterConnected &&
            (pos.connectedPrinterName ?? '').trim().isNotEmpty
        ? '${pos.connectedPrinterName} • ${pos.settings.paperWidth}mm'
        : 'غير متصلة • ${pos.settings.paperWidth}mm';

    final shopParts = <String>[
      if (pos.settings.shopName.trim().isNotEmpty) pos.settings.shopName.trim(),
      if (pos.settings.shopPhone.trim().isNotEmpty)
        pos.settings.shopPhone.trim(),
    ];
    final shopSubtitle = shopParts.isEmpty
        ? 'اضغط لإدخال بيانات المحل'
        : shopParts.join(' • ');

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: <Widget>[
        const SliverGlassAppBar(title: 'الإعدادات'),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const _SettingsSectionHeader(
                      icon: Symbols.print_rounded,
                      title: 'الطابعة الحرارية',
                    ),
                    const SizedBox(height: 10),
                    _SettingsCompactCard(
                      icon: Symbols.print_rounded,
                      title: 'إعدادات الطابعة الحرارية',
                      subtitle: printerSubtitle,
                      isNumericSubtitle: true,
                      onTap: () => showPrinterSettingsSheet(context),
                    ),
                    const SizedBox(height: 24),
                    const _SettingsSectionHeader(
                      icon: Symbols.storefront_rounded,
                      title: 'بيانات المحل',
                    ),
                    const SizedBox(height: 10),
                    _SettingsCompactCard(
                      icon: Symbols.edit_rounded,
                      title: 'بيانات المحل',
                      subtitle: shopSubtitle,
                      isNumericSubtitle: false,
                      onTap: () => showShopSettingsSheet(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: <Widget>[
          Icon(
            icon,
            size: 18,
            color: AppColors.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(
            title,
            style: AppTextStyles.ar(
              size: 12.5,
              weight: FontWeight.w700,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCompactCard extends StatelessWidget {
  const _SettingsCompactCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isNumericSubtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isNumericSubtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return M3Card(
      borderRadius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.045),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 22,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTextStyles.ar(
                    size: 15.5,
                    weight: FontWeight.w800,
                    color: AppColors.onSurface,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: isNumericSubtitle
                      ? AppTextStyles.num(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        )
                      : AppTextStyles.ar(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const Icon(
            Symbols.chevron_left_rounded,
            size: 22,
            color: AppColors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
