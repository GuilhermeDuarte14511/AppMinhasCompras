import 'package:flutter/material.dart';

/// Theme-backed tokens for the onboarding flow.
class OnboardingStyles {
  OnboardingStyles(BuildContext context)
    : dark = Theme.of(context).brightness == Brightness.dark,
      colors = Theme.of(context).colorScheme;

  final bool dark;
  final ColorScheme colors;

  Color get background => colors.surface;
  Color get foreground => colors.onSurface;
  Color get secondary => colors.onSurfaceVariant;
  Color get outline => colors.outlineVariant;
  Color get primary => colors.primary;
  Color get onPrimary => colors.onPrimary;
  Color get surface => colors.surfaceContainerLowest;
  Color get muted => colors.surfaceContainerHighest;

  TextStyle body(double size) => TextStyle(
    fontFamily: 'MercadoPublicSans',
    fontSize: size,
    height: 1.5,
    letterSpacing: 0,
    color: secondary,
  );
  TextStyle headline(double size) => TextStyle(
    fontFamily: 'MercadoNewsreader',
    fontSize: size,
    height: 1.375,
    letterSpacing: -.025 * size,
    color: foreground,
  );

  ButtonStyle button({bool filled = false, double height = 48}) =>
      (filled
              ? FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                )
              : OutlinedButton.styleFrom(
                  foregroundColor: foreground,
                  side: BorderSide(color: outline),
                ))
          .copyWith(
            minimumSize: WidgetStatePropertyAll(Size(double.infinity, height)),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 12),
            ),
            textStyle: WidgetStatePropertyAll(
              body(14).copyWith(fontWeight: FontWeight.w500),
            ),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          );
}

class OnboardingThemeOption extends StatelessWidget {
  const OnboardingThemeOption({
    super.key,
    required this.label,
    required this.selected,
    required this.icon,
    required this.onPressed,
    required this.styles,
  });

  final String label;
  final bool selected;
  final IconData icon;
  final VoidCallback? onPressed;
  final OnboardingStyles styles;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: true,
    child: OutlinedButton(
      onPressed: onPressed,
      style: styles
          .button(height: 56)
          .copyWith(
            backgroundColor: WidgetStatePropertyAll(styles.surface),
            side: WidgetStatePropertyAll(
              BorderSide(
                color: selected ? styles.primary : styles.outline,
                width: selected ? 2 : 1,
              ),
            ),
          ),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? styles.primary : styles.outline,
                width: selected ? 2 : 1,
              ),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: styles.primary,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: styles
                  .body(14)
                  .copyWith(
                    color: selected ? styles.foreground : styles.secondary,
                  ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            icon,
            size: 18,
            color: selected ? styles.primary : styles.secondary,
          ),
        ],
      ),
    ),
  );
}
