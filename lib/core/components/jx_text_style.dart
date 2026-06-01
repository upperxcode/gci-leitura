import 'package:flutter/material.dart';

class JxTextStyle {
  /// Retorna um TextStyle base que herda do tema, mas permite overrides.
  static TextStyle get(
    BuildContext context, {
    double? size,
    Color? color,
    FontWeight? weight,
    bool isBold = false,
    bool isPrimary = false, // Substitui o Colors.blue hardcoded
    bool isSecondary = false, // Texto de apoio (cinza)
    bool isError = false,
    TextDecoration? decoration,
    double? height, // Espaçamento entre linhas (line-height)
    double? letterSpacing,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 1. Lógica de Resolução de Cores (Hierarquia de Prioridade)
    Color finalColor;

    if (color != null) {
      // Se passou uma cor manual, ela manda em tudo
      finalColor = color;
    } else if (isError) {
      finalColor = colorScheme.error;
    } else if (isPrimary) {
      // Pega a cor principal do tema ativo (Blue Whale, Red Wine, etc)
      finalColor = colorScheme.primary;
    } else if (isSecondary) {
      // Cor de texto secundário (geralmente cinza / opaco)
      finalColor =
          theme.textTheme.bodySmall?.color ?? theme.unselectedWidgetColor;
    } else {
      // Padrão: Cor do corpo do texto (Preto no Light / Branco no Dark)
      finalColor = theme.textTheme.bodyMedium?.color ?? colorScheme.onSurface;
    }

    // 2. Lógica de Peso da Fonte
    final FontWeight finalWeight = isBold
        ? FontWeight.bold
        : (weight ?? FontWeight.normal);

    // 3. Retorna o estilo base modificado
    // Usamos 'bodyMedium' como base para manter a fonte padrão do App (ex: Roboto)
    return theme.textTheme.bodyMedium!.copyWith(
      fontSize: size, // Se null, mantém o padrão (geralmente 14)
      color: finalColor,
      fontWeight: finalWeight,
      decoration: decoration,
      decorationColor: finalColor, // A linha do sublinhado acompanha a cor
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  // --- ATALHOS OPCIONAIS (Factory Methods) ---

  /// Atalho rápido para Títulos
  static TextStyle title(BuildContext context, {Color? color}) {
    return get(context, size: 18, isBold: true, color: color);
  }

  /// Atalho rápido para Legendas/Subtextos
  static TextStyle caption(BuildContext context) {
    return get(context, size: 12, isSecondary: true);
  }
}
