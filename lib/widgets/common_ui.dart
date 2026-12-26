import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/formatters.dart';

class AppSnackbar {
  AppSnackbar._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context,
    String message, {
    IconData icon = Symbols.check_circle_rounded,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _dismissTimer?.cancel();
    _activeEntry?.remove();
    _activeEntry = null;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (BuildContext ctx) => _TopSnackbarWidget(
        message: message,
        icon: icon,
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);

    _dismissTimer = Timer(const Duration(milliseconds: 3200), () {
      if (_activeEntry == entry) {
        entry.remove();
        _activeEntry = null;
      }
    });
  }
}

class _TopSnackbarWidget extends StatefulWidget {
  const _TopSnackbarWidget({
    required this.message,
    required this.icon,
  });

  final String message;
  final IconData icon;

  @override
  State<_TopSnackbarWidget> createState() => _TopSnackbarWidgetState();
}

class _TopSnackbarWidgetState extends State<_TopSnackbarWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -1.2),
    end: Offset.zero,
  ).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top + 14;
    return Positioned(
      top: topPadding,
      left: 16,
      right: 16,
      child: IgnorePointer(
        child: SlideTransition(
          position: _slide,
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 460),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.darkCapsule,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      widget.icon,
                      size: 20,
                      color: AppColors.darkCapsuleText,
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        widget.message,
                        style: AppTextStyles.ar(
                          size: 13.5,
                          weight: FontWeight.w700,
                          color: AppColors.darkCapsuleText,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class M3Card extends StatelessWidget {
  const M3Card({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 20,
    this.color,
    this.border,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? color;
  final BoxBorder? border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final bg = color ?? AppColors.secondaryContainer;

    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    if (onTap == null) {
      return Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: border,
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: border,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}

class M3ListDivider extends StatelessWidget {
  const M3ListDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: AppColors.outlineVariant.withValues(alpha: 0.38),
    );
  }
}

class M3PillButton extends StatelessWidget {
  const M3PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
    this.border,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
    this.fontSize = 14,
    this.iconSize = 18,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;
  final BorderSide? border;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final double iconSize;
  final bool expanded;

  factory M3PillButton.primary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    double fontSize = 14.5,
    double iconSize = 19,
    bool expanded = false,
  }) =>
      M3PillButton(
        key: key,
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        padding: padding,
        fontSize: fontSize,
        iconSize: iconSize,
        expanded: expanded,
      );

  factory M3PillButton.tonal({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
    double fontSize = 14,
    double iconSize = 18,
    bool expanded = false,
  }) =>
      M3PillButton(
        key: key,
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: AppColors.onPrimaryContainer,
        padding: padding,
        fontSize: fontSize,
        iconSize: iconSize,
        expanded: expanded,
      );

  factory M3PillButton.outlined({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    double fontSize = 13.5,
    double iconSize = 18,
    bool expanded = false,
  }) =>
      M3PillButton(
        key: key,
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.onSurface,
        border: const BorderSide(color: AppColors.outlineVariant, width: 1),
        padding: padding,
        fontSize: fontSize,
        iconSize: iconSize,
        expanded: expanded,
      );

  factory M3PillButton.error({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    double fontSize = 13.5,
    double iconSize = 18,
    bool expanded = false,
  }) =>
      M3PillButton(
        key: key,
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: AppColors.errorContainer,
        foregroundColor: AppColors.error,
        padding: padding,
        fontSize: fontSize,
        iconSize: iconSize,
        expanded: expanded,
      );

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final row = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: iconSize, color: foregroundColor),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.ar(
              size: fontSize,
              weight: FontWeight.w700,
              color: foregroundColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Opacity(
      opacity: disabled ? 0.5 : 1.0,
      child: Material(
        color: backgroundColor,
        shape: StadiumBorder(side: border ?? BorderSide.none),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: padding,
            child: row,
          ),
        ),
      ),
    );
  }
}

class M3FilterChip extends StatelessWidget {
  const M3FilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.isNumeric = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.fontSize = 13.5,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isNumeric;
  final EdgeInsetsGeometry padding;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Material(
      color: selected ? AppColors.primaryContainer : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? Colors.transparent : AppColors.outlineVariant,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Text(
            label,
            style: isNumeric
                ? AppTextStyles.num(
                    size: fontSize,
                    weight: FontWeight.w700,
                    color: selected
                        ? AppColors.onPrimaryContainer
                        : AppColors.onSurfaceVariant,
                  )
                : AppTextStyles.ar(
                    size: fontSize,
                    weight: FontWeight.w700,
                    color: selected
                        ? AppColors.onPrimaryContainer
                        : AppColors.onSurfaceVariant,
                  ),
          ),
        ),
      ),
    );
  }
}

class M3SegmentItem<T> {
  const M3SegmentItem({
    required this.value,
    required this.label,
    this.icon,
    this.isNumeric = false,
  });

  final T value;
  final String label;
  final IconData? icon;
  final bool isNumeric;
}

class M3SegmentedButton<T> extends StatelessWidget {
  const M3SegmentedButton({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<M3SegmentItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(9999);
    return Container(
      decoration: BoxDecoration(borderRadius: radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: AppColors.outline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            for (int i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0)
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.outline,
                ),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  color: items[i].value == selected
                      ? AppColors.primaryContainer
                      : Colors.transparent,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onChanged(items[i].value),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              if (items[i].icon != null) ...<Widget>[
                                Icon(
                                  items[i].icon,
                                  size: 19,
                                  weight: 500,
                                  opticalSize: 24,
                                  fill: 0,
                                  color: items[i].value == selected
                                      ? AppColors.onPrimaryContainer
                                      : AppColors.onSurface,
                                ),
                                const SizedBox(width: 7),
                              ],
                              Flexible(
                                child: Text(
                                  items[i].label,
                                  style: items[i].isNumeric
                                      ? AppTextStyles.num(
                                          size: 13.5,
                                          weight: FontWeight.w700,
                                          color: items[i].value == selected
                                              ? AppColors.onPrimaryContainer
                                              : AppColors.onSurface,
                                        )
                                      : AppTextStyles.ar(
                                          size: 13.5,
                                          weight: FontWeight.w700,
                                          color: items[i].value == selected
                                              ? AppColors.onPrimaryContainer
                                              : AppColors.onSurface,
                                        ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.fontSize = 17,
  });

  final String name;
  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.avatarPaletteForName(name);
    final letter = AppFormatters.getInitialLetter(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.background,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: AppTextStyles.ar(
          size: fontSize,
          weight: FontWeight.w800,
          color: palette.foreground,
        ),
      ),
    );
  }
}

class M3EmptyState extends StatelessWidget {
  const M3EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return M3Card(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 40,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.45),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: AppTextStyles.ar(
                size: 15,
                weight: FontWeight.w700,
                color: AppColors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 16),
              M3PillButton.tonal(
                label: actionLabel!,
                icon: actionIcon,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class M3FieldLabel extends StatelessWidget {
  const M3FieldLabel({
    super.key,
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: AppTextStyles.ar(
          size: 12,
          weight: FontWeight.w700,
          color: AppColors.onSurfaceVariant,
        ),
      ),
    );
  }
}

Future<T?> showM3ModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: builder,
  );
}

class M3SheetShell extends StatelessWidget {
  const M3SheetShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final maxH = media.size.height * 0.92;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: maxH,
          ),
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 40,
                  offset: Offset(0, -10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outlineVariant,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      24 + media.padding.bottom,
                    ),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class M3CloseCircleButton extends StatelessWidget {
  const M3CloseCircleButton({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.secondaryContainer,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            Symbols.close_rounded,
            size: 20,
            color: AppColors.onSurface,
          ),
        ),
      ),
    );
  }
}
