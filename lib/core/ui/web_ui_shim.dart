import 'package:universal_html/html.dart' as html;
import 'view_factory_io.dart' if (dart.library.html) 'view_factory_web.dart';

// Shim to safely register view factories on Web without analyzer errors
void registerWebHtmlView(String viewId, String htmlContent) {
  registerViewFactory(viewId, (int viewId) {
    final iframe = html.IFrameElement()
      ..srcdoc = htmlContent
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%';
    return iframe;
  });
}
