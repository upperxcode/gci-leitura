import 'package:flutter/material.dart';
import 'package:jxlog/jx_log.dart';

class NavigationEntry {
  final RouteSettings settings;
  String? title;

  NavigationEntry({required this.settings, this.title});
}

class NavigationStackService extends NavigatorObserver {
  // Singleton pattern not strictly necessary if using GetIt, but good for safety
  // in case we need direct access.
  // static final NavigationStackService instance = NavigationStackService._();
  // NavigationStackService._();
  // Factory constructor? No, let's stick to simple class and let GetIt manage singleton.

  final ValueNotifier<List<NavigationEntry>> stackNotifier = ValueNotifier([]);

  // Helper to get formatted title if possible, otherwise use route name
  // We can't easily get the title from RouteSettings alone without a lookup map or context
  // So we'll store the RouteSettings and let the UI component handle title resolution.

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _updateStack(route, isPush: true);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _updateStack(route, isPush: false);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _updateStack(route, isPush: false);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (oldRoute != null) {
      _updateStack(oldRoute, isPush: false);
    }
    if (newRoute != null) {
      _updateStack(newRoute, isPush: true);
    }
  }

  void _updateStack(Route<dynamic> route, {required bool isPush}) {
    // We only care about PageRoutes (screens), not Dialogs or Popups usually
    // But sometimes dialogs *are* important. Let's filter to PageRoute for now to avoid clutter.
    // Also ignore specific internal routes if necessary.

    if (route is! PageRoute) return;

    final settings = route.settings;
    if (settings.name == null) return; // Ignore unnamed routes

    final currentStack = List<NavigationEntry>.from(stackNotifier.value);

    JxLog.debug(
      '[NavigationStackService] ${isPush ? "PUSH" : "POP"} ${settings.name}',
    );

    if (isPush) {
      // If pushing, add to end (top)
      currentStack.add(NavigationEntry(settings: settings));
    } else {
      // If popping, remove LAST instance of this route?
      // Or just remove the specific instance?
      // NavigatorObserver doesn't give us the updated list, we have to maintain it.
      // But we can't be 100% sure which instance corresponds to 'route' object in our list of settings
      // unless we store the Route object itself using WeakReference?

      // Simpler approach for now:
      // If popping, remove the last item.
      // CAUTION: 'route' passed in didPop is the popped route.
      // We should check if it matches the top of our stack.
      if (currentStack.isNotEmpty) {
        final last = currentStack.last;
        if (last.settings.name == settings.name) {
          currentStack.removeLast();
        } else {
          // Mismatch? Could happen with remove/replace.
          // Safe fallback: try to find the route from the end
          final index = currentStack.lastIndexWhere(
            (s) => s.settings.name == settings.name,
          );
          if (index != -1) {
            currentStack.removeAt(index);
          }
        }
      }
    }

    stackNotifier.value = currentStack;

    // Debug print stack
    // JxLog.debug('[NavigationStackService] Stack: ${currentStack.map((e) => e.settings.name).join(' -> ')}');
  }

  void updateCurrentRouteTitle(String title) {
    final currentStack = List<NavigationEntry>.from(stackNotifier.value);
    if (currentStack.isNotEmpty) {
      currentStack.last.title = title;
      stackNotifier.value = currentStack;
      JxLog.debug(
        '[NavigationStackService] Updated title for ${currentStack.last.settings.name} to "$title"',
      );
    }
  }
}
