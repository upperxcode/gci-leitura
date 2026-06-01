import 'package:flutter/widgets.dart';

class TabInstance {
  final String id;
  final String title;
  final Widget? icon;
  final Widget rootWidget;
  final GlobalKey<NavigatorState> navKey;

  /// Indica se a aba está fixada e não deve ser fechada automaticamente
  final bool isPinned;

  /// Timestamp do último acesso à aba (usado para política LRU)
  DateTime lastAccessTime;

  /// Cor associada à aba (vinda do menu) para branding visual
  final Color? color;

  /// Termo de busca digitado pelo usuário nesta aba
  String searchQuery = '';

  /// Atributos para navegação inicial opcional
  final String? initialRoute;
  final dynamic initialArguments;

  TabInstance({
    required this.id,
    required this.title,
    this.icon,
    this.color,
    required this.rootWidget,
    this.isPinned = false,
    this.initialRoute,
    this.initialArguments,
  }) : navKey = GlobalKey<NavigatorState>(debugLabel: 'TabNavigator_$id'),
       routeObserver = RouteObserver<PageRoute>(),
       lastAccessTime = DateTime.now();

  final RouteObserver<PageRoute> routeObserver;

  /// Atualiza o timestamp de último acesso
  void markAsAccessed() {
    lastAccessTime = DateTime.now();
  }
}
