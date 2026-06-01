import 'package:flutter/material.dart';

/// Um InheritedWidget que fornece o ID da aba atual para seus descendentes.
/// Isso permite que widgets dentro de uma aba (como BasePage) saibam a qual aba pertencem.
class TabContext extends InheritedWidget {
  final String tabId;
  final RouteObserver<PageRoute>? routeObserver;

  const TabContext({
    super.key,
    required this.tabId,
    this.routeObserver,
    required super.child,
  });

  static TabContext? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<TabContext>();
  }

  @override
  bool updateShouldNotify(TabContext oldWidget) {
    return tabId != oldWidget.tabId;
  }
}
