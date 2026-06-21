import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central palette + text styles for Tower Siege. The look mirrors the painted
/// reference: a warm sky behind the playfield, a dark hazard-striped top bar,
/// glossy blue action buttons and the signature yellow/black hazard BUILD bar.
class AppColors {
  AppColors._();

  // Sky / world
  static const sky = Color(0xFF7FB5D6);
  static const skyTop = Color(0xFF8FC6E4);
  static const skyBottom = Color(0xFFBFE0EE);

  // Chrome
  static const barDark = Color(0xFF2B2B2D);
  static const barDark2 = Color(0xFF1E1E20);
  static const panel = Color(0xF21F2230);
  static const panelLight = Color(0xFFFFF6E2);

  // Actions
  static const blue = Color(0xFF2F7BE0);
  static const blueDark = Color(0xFF1B58AC);
  static const blueLight = Color(0xFF63A4F2);

  static const hazard = Color(0xFFF4B41A);
  static const hazardDark = Color(0xFFC8890A);

  static const green = Color(0xFF49B265);
  static const greenDark = Color(0xFF2E8247);

  static const danger = Color(0xFFE0533D);
  static const gold = Color(0xFFFFD23F);

  static const text = Color(0xFFFFF6E2);
  static const textDim = Color(0xFFC9CAD6);
  static const textDark = Color(0xFF2A2233);
}

class AppText {
  AppText._();

  static TextStyle display({double size = 40, Color color = AppColors.text}) =>
      GoogleFonts.luckiestGuy(
        fontSize: size,
        color: color,
        letterSpacing: 1.0,
        height: 1.05,
        shadows: const [
          Shadow(blurRadius: 6, color: Colors.black54, offset: Offset(2, 3)),
        ],
      );

  static TextStyle heading({double size = 22, Color color = AppColors.text}) =>
      GoogleFonts.fredoka(
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      );

  static TextStyle body({double size = 15, Color color = AppColors.text}) =>
      GoogleFonts.fredoka(
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w500,
      );

  static TextStyle number({double size = 22, Color color = AppColors.text}) =>
      GoogleFonts.fredoka(
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      );
}
