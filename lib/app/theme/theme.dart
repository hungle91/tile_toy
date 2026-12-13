import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The single app theme: Material 3 widgets themed from the design tokens.
ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    surface: AppColors.card,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textMuted,
    outline: AppColors.outline,
    error: AppColors.danger,
    onError: AppColors.onDanger,
    scrim: AppColors.scrim,
    shadow: AppColors.shadow,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppFont.family,
    scaffoldBackgroundColor: AppColors.page,
    textTheme: const TextTheme(
      displaySmall: AppText.display,
      headlineSmall: AppText.title,
      titleLarge: AppText.heading,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      labelLarge: AppText.label,
      bodySmall: AppText.caption,
    ),
    iconTheme: const IconThemeData(color: AppColors.text, size: AppSize.icon),
    dividerTheme: const DividerThemeData(
      color: AppColors.outline,
      thickness: AppBorder.hairline,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      barrierColor: AppColors.scrim,
      titleTextStyle: AppText.heading,
      contentTextStyle: AppText.body,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
      ),
    ),
  );
}
