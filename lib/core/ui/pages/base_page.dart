import 'package:gci_common/services/profile_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:stack_trace/stack_trace.dart';
import 'package:get_it/get_it.dart';
import 'package:jxwidgets/jxwidgets.dart';
import 'package:jxrdata/jxrdata.dart';

class BasePage extends StatefulWidget {
  final String title;
  final Widget body;
  final bool showDrawer;
  final PreferredSizeWidget? bottom;
  final Widget? floatingActionButton;
  final String? debugLabel;
  final JxModelController? controller;
  final String? _callerFile;

  BasePage({
    super.key,
    required this.title,
    required this.body,
    this.showDrawer = true,
    this.bottom,
    this.floatingActionButton,
    this.debugLabel,
    this.controller,
  }) : _callerFile = _detectCallerFile();

  static String? _detectCallerFile() {
    try {
      final frames = Trace.current().frames;
      for (final frame in frames) {
        final path = frame.uri.toString();
        if (path.contains('base_page.dart')) continue;
        if (path.contains('flutter/')) continue;
        if (path.contains('dart:')) continue;
        if (path.contains('jxwidgets/')) continue;
        if (path.contains('package:get/')) continue;

        return path.split('/').last;
      }
    } catch (_) {}
    return null;
  }

  @override
  State<BasePage> createState() => _BasePageState();
}

class _BasePageState extends State<BasePage> with RouteAware, RefreshNotifierMixin {
  @override
  JxModelController? get refreshController => widget.controller;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String _getDebugLabel() {
    if (widget.debugLabel != null) return widget.debugLabel!;
    if (widget._callerFile != null) return widget._callerFile!;

    final typeName = widget.body.runtimeType.toString();
    final exp = RegExp(r'(?<=[a-z])[A-Z]');
    String snakeCase = typeName
        .replaceAllMapped(exp, (m) => '_${m.group(0)}')
        .toLowerCase();
    return '$snakeCase.dart';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              if (widget.controller != null)
                JxRefreshBanner(controller: widget.controller!),
              Expanded(child: widget.body),
            ],
          ),
          if (!kReleaseMode)
            Positioned(
              bottom: 4,
              right: 8,
              child: IgnorePointer(
                child: Text(
                  _getDebugLabel(),
                  style: TextStyle(
                    color: Colors.grey.withValues(alpha: 0.35),
                    fontSize: 10,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: widget.bottom,
    );
  }
}
