import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';

class SliverGlassAppBar extends StatelessWidget {
  const SliverGlassAppBar({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SliverGlassAppBarDelegate(
        title: title,
        trailing: trailing,
        topPadding: topPadding,
      ),
    );
  }
}

class _SliverGlassAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverGlassAppBarDelegate({
    required this.title,
    required this.topPadding,
    this.trailing,
  });

  final String title;
  final double topPadding;
  final Widget? trailing;

  static const double _expandedBody = 84.0;
  static const double _collapsedBody = 54.0;

  @override
  double get maxExtent => topPadding + _expandedBody;

  @override
  double get minExtent => topPadding + _collapsedBody;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final double range = _expandedBody - _collapsedBody;
    final double t = (shrinkOffset / range).clamp(0.0, 1.0);
    final bool isCollapsed = shrinkOffset > 24.0;
    final double titleSize = 28.0 - (8.0 * t);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.fromLTRB(20, topPadding, 20, 0),
          decoration: BoxDecoration(
            color: AppColors.navBg,
            border: Border(
              bottom: BorderSide(
                color: isCollapsed
                    ? AppColors.outlineVariant
                    : Colors.transparent,
                width: 1,
              ),
            ),
          ),
          child: Align(
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    title,
                    style: AppTextStyles.ar(
                      size: titleSize,
                      weight: FontWeight.w800,
                      color: AppColors.onSurface,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (trailing != null) ...<Widget>[
                  const SizedBox(width: 10),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _SliverGlassAppBarDelegate oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.topPadding != topPadding ||
        oldDelegate.trailing != trailing;
  }
}

class FloatingGlassNavBar extends StatelessWidget {
  const FloatingGlassNavBar({
    super.key,
    required this.activeIndex,
    required this.onSelect,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;

  static const List<IconData> _tabIcons = <IconData>[
    Symbols.point_of_sale_rounded,
    Symbols.inventory_2_rounded,
    Symbols.contacts_rounded,
    Symbols.receipt_long_rounded,
    Symbols.settings_rounded,
  ];

  static const List<String> _semanticsLabels = <String>[
    'الكاشير',
    'الأصناف',
    'العملاء',
    'الفواتير',
    'الإعدادات',
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final radius = BorderRadius.circular(40);

    return Positioned(
      left: 10,
      right: 10,
      bottom: bottomInset + 14,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppColors.navBg,
                    borderRadius: radius,
                    border: Border.all(
                      color: AppColors.outlineVariant,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: List<Widget>.generate(_tabIcons.length, (int i) {
                      final selected = i == activeIndex;
                      final pillRadius = BorderRadius.circular(32);
                      return Expanded(
                        child: Semantics(
                          label: _semanticsLabels[i],
                          button: true,
                          selected: selected,
                          child: Material(
                            color: selected
                                ? AppColors.primaryContainer
                                : Colors.transparent,
                            borderRadius: pillRadius,
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              borderRadius: pillRadius,
                              onTap: () => onSelect(i),
                              child: SizedBox(
                                height: 44,
                                child: Center(
                                  child: Icon(
                                    _tabIcons[i],
                                    size: 24,
                                    fill: selected ? 1.0 : 0.0,
                                    weight: 500,
                                    opticalSize: 24,
                                    color: selected
                                        ? AppColors.onPrimaryContainer
                                        : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FloatingCartBar extends StatelessWidget {
  const FloatingCartBar({
    super.key,
    required this.visible,
    required this.itemCount,
    required this.subtotal,
    required this.onTap,
  });

  final bool visible;
  final int itemCount;
  final double subtotal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final radius = BorderRadius.circular(24);

    return Positioned(
      left: 12,
      right: 12,
      bottom: bottomInset + 82,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          offset: visible ? Offset.zero : const Offset(0, 0.35),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: visible ? 1.0 : 0.0,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: radius,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.20),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: radius,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: radius,
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.20),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$itemCount',
                                      style: AppTextStyles.num(
                                        size: 14,
                                        weight: FontWeight.w800,
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Text(
                                          'سلة الطلب الحالي',
                                          style: AppTextStyles.ar(
                                            size: 11,
                                            weight: FontWeight.w600,
                                            color: AppColors.onPrimary
                                                .withValues(alpha: 0.85),
                                            height: 1.2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'مراجعة وإتمام الطلب',
                                          style: AppTextStyles.ar(
                                            size: 12.5,
                                            weight: FontWeight.w700,
                                            color: AppColors.onPrimary,
                                            height: 1.2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  AppFormatters.formatMoney(subtotal),
                                  style: AppTextStyles.num(
                                    size: 18,
                                    weight: FontWeight.w800,
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'ج.م',
                                  style: AppTextStyles.ar(
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: AppColors.onPrimary
                                        .withValues(alpha: 0.90),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Symbols.chevron_left_rounded,
                                  size: 20,
                                  color: AppColors.onPrimary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HeaderVoiceMicButton extends StatefulWidget {
  const HeaderVoiceMicButton({
    super.key,
    required this.recording,
    required this.onTap,
  });

  final bool recording;
  final VoidCallback onTap;

  @override
  State<HeaderVoiceMicButton> createState() => _HeaderVoiceMicButtonState();
}

class _HeaderVoiceMicButtonState extends State<HeaderVoiceMicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );

  @override
  void initState() {
    super.initState();
    if (widget.recording) _pulse.repeat();
  }

  @override
  void didUpdateWidget(covariant HeaderVoiceMicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.recording && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!widget.recording && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..reset();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (widget.recording)
            AnimatedBuilder(
              animation: _pulse,
              builder: (BuildContext _, Widget? __) {
                final v = _pulse.value;
                final scale = 0.9 + (0.45 * v);
                final opacity = (1.0 - v) * 0.45;
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: opacity),
                        width: 2,
                      ),
                    ),
                  ),
                );
              },
            ),
          Material(
            color: widget.recording
                ? AppColors.darkCapsule
                : AppColors.secondaryContainerSolid.withValues(alpha: 0.72),
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            elevation: widget.recording ? 3 : 0,
            child: InkWell(
              onTap: widget.onTap,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  widget.recording
                      ? Symbols.graphic_eq_rounded
                      : Symbols.mic_rounded,
                  size: 22,
                  color: widget.recording
                      ? AppColors.darkCapsuleText
                      : AppColors.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VoiceRecordingCapsule extends StatefulWidget {
  const VoiceRecordingCapsule({
    super.key,
    required this.visible,
    required this.headerCollapsed,
    required this.transcript,
    required this.soundLevel,
    required this.onCancel,
    required this.onConfirm,
  });

  final bool visible;
  final bool headerCollapsed;
  final String transcript;
  final double soundLevel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  State<VoiceRecordingCapsule> createState() => _VoiceRecordingCapsuleState();
}

class _VoiceRecordingCapsuleState extends State<VoiceRecordingCapsule>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    if (widget.visible) _wave.repeat();
  }

  @override
  void didUpdateWidget(covariant VoiceRecordingCapsule oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !_wave.isAnimating) {
      _wave.repeat();
    } else if (!widget.visible && _wave.isAnimating) {
      _wave.stop();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topBase = MediaQuery.of(context).padding.top;
    final topOffset = topBase + (widget.headerCollapsed ? 62.0 : 88.0);
    final displayText = widget.transcript.trim().isEmpty
        ? 'جاري الاستماع...'
        : widget.transcript.trim();

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      top: topOffset,
      left: 16,
      right: 16,
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          offset: widget.visible ? Offset.zero : const Offset(0, -0.3),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: widget.visible ? 1.0 : 0.0,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.darkCapsule,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                      width: 1,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.darkCapsule.withValues(alpha: 0.24),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        height: 22,
                        child: AnimatedBuilder(
                          animation: _wave,
                          builder: (BuildContext _, Widget? __) {
                            const phases = <double>[0.0, 0.22, 0.45, 0.18, 0.36];
                            final boost = (widget.soundLevel.clamp(0.0, 10.0) / 10.0) * 4.0;
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List<Widget>.generate(5, (int i) {
                                final angle = (_wave.value + phases[i]) * 2 * math.pi;
                                final norm = (math.sin(angle) + 1.0) / 2.0;
                                final barH = 6.0 + norm * (12.0 + boost);
                                return Container(
                                  width: 3,
                                  height: barH.clamp(5.0, 22.0),
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(9999),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: <Color>[
                                        AppColors.darkCapsuleText,
                                        AppColors.outlineVariant.withValues(
                                          alpha: 0.72 + norm * 0.28,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          displayText,
                          style: AppTextStyles.ar(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: AppColors.darkCapsuleText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      _CapsuleActionButton(
                        background: Colors.white.withValues(alpha: 0.14),
                        foreground: AppColors.darkCapsuleText,
                        icon: Symbols.close_rounded,
                        onTap: widget.onCancel,
                      ),
                      const SizedBox(width: 8),
                      _CapsuleActionButton(
                        background: AppColors.darkCapsuleText,
                        foreground: AppColors.darkCapsule,
                        icon: Symbols.check_rounded,
                        onTap: widget.onConfirm,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleActionButton extends StatelessWidget {
  const _CapsuleActionButton({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.onTap,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, size: 18, color: foreground),
        ),
      ),
    );
  }
}
