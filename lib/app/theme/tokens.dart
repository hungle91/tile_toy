// Typed by hand from docs/design/tokens.json. There is no generator: when a
// value changes there, change it here too.
import 'package:flutter/widgets.dart';

/// Interface color roles (`role.*`).
abstract final class AppColors {
  static const page = Color(0xFFF4EBD6);
  static const pageVeil = Color(0x99F4EBD6);
  static const card = Color(0xFFFFF9EA);
  static const text = Color(0xFF4A3626);
  static const textMuted = Color(0xFF6F5B47);
  static const outline = Color(0xFFE8DBC0);
  static const primary = Color(0xFFF6C445);
  static const primaryEdge = Color(0xFFD99E1B);
  static const onPrimary = Color(0xFF4A3626);
  static const secondary = Color(0xFFFFF9EA);
  static const secondaryEdge = Color(0xFFD9CBAA);
  static const onSecondary = Color(0xFF4A3626);
  static const disabled = Color(0xFFEADFC6);
  static const disabledEdge = Color(0xFFD9CBAA);
  static const onDisabled = Color(0xFFB5A58C);
  static const progress = Color(0xFF7CC46A);
  static const track = Color(0xFFEADFC6);
  static const chip = Color(0xFFEADFC6);
  static const onChip = Color(0xFF6F5B47);
  static const selected = Color(0xFFFCEBB0);
  static const selectedEdge = Color(0xFFF6C445);
  static const danger = Color(0xFFC0392B);
  static const dangerEdge = Color(0xFF962B20);
  static const onDanger = Color(0xFFFFF9EA);
  static const star = Color(0xFFF6C445);
  static const starEdge = Color(0xFFD99E1B);
  static const starEmpty = Color(0xFFEADFC6);
  static const scrim = Color(0x664A3626);
  static const shadow = Color(0x1F4A3626);
}

/// Tile and preview tokens (`toy.tile`, `toy.preview`, `toy.shellRule`).
/// Shells live in features/shell/shell_style.dart.
abstract final class ToyTokens {
  static const tileFace = Color(0xFFFFFDF6);
  static const tileEdgeLight = Color(0xB3FFFFFF);
  static const tileEdgeDark = Color(0x404A3626);
  static const tileEdgeWidth = 1.0;
  static const tileCornerRadiusRatio = 0.08;
  static const tileGap = 3.0;
  static const tileJitter = 1.0;
  static const tileBump = 4.0;
  static const tilePressDepth = 0.06;
  static const hintBlink = Color(0xFFF6C445);
  static const hintOutlineWidth = 3.0;
  static const levelLockedOpacity = 0.4;
  static const levelFrame = AppColors.card;
  static const levelFrameWidth = 3.0;
  static const previewFrame = Color(0xFFE5533D);
  static const previewFrameWidth = 3.0;
  static const previewCornerRadius = 6.0;
  static const previewEnlargedScrim = Color(0xCC4A3626);
  static const previewEnlargedFrameWidth = 6.0;
  static const shellRimDarken = 0.18;
  static const shellWellDarken = 0.32;
  static const shellHighlightLighten = 0.45;
  static const shellPatternLighten = 0.25;
  static const shellCornerRadiusRatio = 0.1;
  static const shellScratchOpacity = 0.35;
}

abstract final class AppFont {
  static const family = 'Baloo 2';
}

/// The six text styles (`type.*`).
abstract final class AppText {
  static const display = TextStyle(
    fontFamily: AppFont.family,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const title = TextStyle(
    fontFamily: AppFont.family,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const heading = TextStyle(
    fontFamily: AppFont.family,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontFamily: AppFont.family,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
    color: AppColors.text,
  );
  static const label = TextStyle(
    fontFamily: AppFont.family,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textMuted,
  );
  static const caption = TextStyle(
    fontFamily: AppFont.family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );
}

/// Spacing on the 4 px grid (`space.*`).
abstract final class AppSpace {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
  static const s10 = 40.0;
  static const s12 = 48.0;
}

abstract final class AppRadius {
  static const thumb = 16.0;
  static const tab = 20.0;
  static const card = 24.0;
  static const sheet = 28.0;
  static const pill = 999.0;
}

abstract final class AppSize {
  static const touchMin = 48.0;
  static const button = 48.0;
  static const buttonSmall = 40.0;
  static const icon = 24.0;
  static const iconArt = 40.0;
  static const iconArtSmall = 28.0;
  static const star = 32.0;
  static const starSmall = 20.0;
  static const tabBar = 72.0;
  static const progress = 12.0;
  static const chip = 24.0;
  static const chipIcon = 16.0;
}

abstract final class AppBorder {
  static const hairline = 1.0;
  static const selected = 2.0;
  static const edge = 4.0;
}

abstract final class AppShadow {
  static const card = [
    BoxShadow(color: AppColors.shadow, offset: Offset(0, 4), blurRadius: 12),
  ];
  static const thumb = [
    BoxShadow(color: AppColors.shadow, offset: Offset(0, 3), blurRadius: 8),
  ];
  static const star = BoxShadow(
    color: Color(0x594A3626),
    offset: Offset(0, 2),
    blurRadius: 2,
  );
}

abstract final class AppMotion {
  static const press = Duration(milliseconds: 80);
  static const slide = Duration(milliseconds: 120);
  static const fade = Duration(milliseconds: 150);
  static const snapBack = Duration(milliseconds: 160);
  static const tilePressIn = Duration(milliseconds: 60);
  static const tilePressOut = Duration(milliseconds: 140);
  static const pop = Duration(milliseconds: 250);
  static const winClose = Duration(milliseconds: 300);
  static const starStagger = Duration(milliseconds: 120);
  static const hintBlink = Duration(milliseconds: 600);
  static const pointerTap = Duration(milliseconds: 1000);
  static const wiggle = Duration(milliseconds: 600);

  static const pressCurve = Curves.easeOut;
  static const slideCurve = Curves.easeOutCubic;
  static const popCurve = Curves.easeOutBack;
  static const fadeCurve = Curves.easeOut;
  static const pointerTapCurve = Curves.easeInOut;
  static const wiggleCurve = Curves.easeInOut;
}

abstract final class AppLayout {
  static const tabletMinShortestSide = 600.0;
  static const railMinWidth = 840.0;
  static const contentMaxWidth = 560.0;
  static const tipMaxWidth = 280.0;
  static const calendarMaxWidth = 420.0;
  static const twoColumnMinWidth = 640.0;
  static const textScaleMax = 1.3;
}
