import 'package:material_ui/material_ui.dart';

/// Bazaroo brand palette – fresh market green + warm marigold.
class AppColors {
  AppColors._();

  static const primary = Color(0xFF14975A);
  static const primaryDark = Color(0xFF0B6E40);
  static const primaryLight = Color(0xFFE3F5EB);
  static const secondary = Color(0xFFF59E0B);
  static const secondaryDark = Color(0xFFD97706);
  static const secondaryLight = Color(0xFFFFF4DE);

  static const background = Color(0xFFF6F7F5);
  static const surface = Colors.white;
  static const surfaceMuted = Color(0xFFEFF1EE);
  static const border = Color(0xFFE3E6E1);

  static const text = Color(0xFF1F2A2E);
  static const textMuted = Color(0xFF5F6B6D);
  static const textSubtle = Color(0xFF8C9799);

  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFEA8A0C);
  static const error = Color(0xFFDC2626);
  static const info = Color(0xFF2563EB);

  static const gradientPrimary = LinearGradient(
    colors: [Color(0xFF17A863), Color(0xFF0B6E40)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const gradientWarm = LinearGradient(
    colors: [Color(0xFFFBBF24), Color(0xFFF08A0C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Spacing scale (4pt grid).
class Gap {
  Gap._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double page = 16;
}

class Radii {
  Radii._();
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 22;
}

class AppShadows {
  AppShadows._();
  static List<BoxShadow> get soft => [
        BoxShadow(
          color: const Color(0xFF0B3D25).withValues(alpha: 0.06),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];
  static List<BoxShadow> get lifted => [
        BoxShadow(
          color: const Color(0xFF0B3D25).withValues(alpha: 0.12),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];
}
