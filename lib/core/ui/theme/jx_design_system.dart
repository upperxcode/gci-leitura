import 'package:flutter/material.dart';
import 'package:jxwidgets/jxwidgets.dart';

/// Crystal Tech Brutalism Design System
///
/// FOCO: Precisão técnica, profundidade cristalina e acentos neon-esmeralda.
class JxDesignSystem {
  // --- PALETA CRYSTAL TECH ---
  static const Color midnightSlate = Color(0xFF0F172A); // Background profundo
  static const Color crystalEmerald = Color(0xFF10B981); // Emerald 500
  static const Color neonEmerald = Color(0xFF34D399); // Emerald 400
  static const Color slateLight = Color(0xFF1E293B); // Cards / Superfícies
  static const Color silverMist = Color(0xFF94A3B8); // Texto secundário

  // --- GEOMETRIA (SHARP) ---
  static const double borderRadiusSharp = 2.0;
  static const double borderRadiusHigh =
      32.0; // Usado para botões ultra-arredondados se necessário

  // --- GLASSMORPHISM ---
  static BoxDecoration glassDecoration({
    required BuildContext context,
    double opacity = 0.1,
    double blur = 10.0,
    BorderRadius? borderRadius,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: (isDark ? Colors.white : Colors.black).withValues(alpha: opacity),
      borderRadius: borderRadius ?? BorderRadius.circular(borderRadiusSharp),
      border: Border.all(
        color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1),
        width: 0.5,
      ),
    );
  }

  // --- OVERRIDES DE TEMA ---
  static JxAppStyle get crystalStyle => JxAppStyle(
    dataTableStyle: JxDataTableStyle(
      headingRowColor: midnightSlate.withValues(alpha: 0.5),
      activeRowColor: crystalEmerald.withValues(alpha: 0.1),
      dataRowHeight: 44,
      dividerThickness: 0.5,
    ),
    comboBoxStyle: const JxComboBoxStyle(
      contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(borderRadiusSharp)),
      ),
    ),
    elevatedButtonStyle: JxElevatedButtonStyle(
      elevation: 0,
      borderRadius: BorderRadius.circular(borderRadiusSharp),
    ),
    outlineButtonStyle: JxOutlineButtonStyle(
      borderRadius: BorderRadius.circular(borderRadiusSharp),
    ),
    floatingActionButtonStyle: const JxFloatingActionButtonStyle(elevation: 4),
    textButtonStyle: const JxTextButtonStyle(),
    textFieldStyle: const JxTextFieldStyle(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(borderRadiusSharp)),
      ),
    ),
  );

  // --- GRADIENTES ---
  static const LinearGradient emeraldCrystalGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF065F46), // Emerald 800
      Color(0xFF059669), // Emerald 600
    ],
  );

  static const LinearGradient darkCrystalGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      midnightSlate,
      Color(0xFF020617), // Quase preto
    ],
  );
}
