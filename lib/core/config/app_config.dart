/// Configurações globais da aplicação GCI
class AppConfig {
  /// Limite máximo de abas abertas simultaneamente
  ///
  /// Quando este limite é atingido, a aba em segundo plano há mais tempo
  /// (política LRU - Least Recently Used) será fechada automaticamente
  /// para liberar recursos.
  static const int maxOpenTabs = 10;

  /// Habilita logs de debug para gerenciamento de abas
  static const bool enableTabDebugLogs = true;

  /// Habilita feedback visual (SnackBar) ao usuário quando uma aba é fechada automaticamente
  static const bool showTabClosureNotification = true;
}
