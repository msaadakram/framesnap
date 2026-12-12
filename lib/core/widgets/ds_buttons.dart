import 'package:material_ui/material_ui.dart';

import '../design/app_tokens.dart';

/// Primary action button: gradient fill, 48dp+ height, loading state.
/// The gradient is used here (and on progress) only — per brief §6.
class DsPrimaryButton extends StatelessWidget {
  const DsPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final button = DecoratedBox(
      decoration: BoxDecoration(
        gradient: palette.primaryGradient,
        borderRadius: AppRadii.medium,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary
                .withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size(kMinTouchTarget, 54),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: palette.onPrimary,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: palette.onPrimary),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: palette.onPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Secondary (outline) button.
class DsSecondaryButton extends StatelessWidget {
  const DsSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final button = OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 19),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(kMinTouchTarget, 48),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Capture button: large amber shutter in a ring, with a press pulse.
class DsCaptureButton extends StatefulWidget {
  const DsCaptureButton({
    super.key,
    required this.onPressed,
    this.semanticLabel,
  });

  final VoidCallback onPressed;
  final String? semanticLabel;

  @override
  State<DsCaptureButton> createState() => _DsCaptureButtonState();
}

class _DsCaptureButtonState extends State<DsCaptureButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    reverseDuration: const Duration(milliseconds: 140),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!reduceMotion) _pulse.forward().then((_) => _pulse.reverse());
          widget.onPressed();
        },
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final scale = 1 + (_pulse.value * 0.12);
            return Transform.scale(scale: scale, child: child);
          },
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: palette.captureAccent, width: 4),
            ),
            padding: const EdgeInsets.all(6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.captureAccent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
