import 'dart:ui_web' as ui_web;

void registerViewFactory(
  String viewId,
  dynamic Function(int viewId) viewFactory,
) {
  ui_web.platformViewRegistry.registerViewFactory(viewId, viewFactory);
}
