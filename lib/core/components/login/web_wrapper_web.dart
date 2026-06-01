// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:google_sign_in_web/web_only.dart' as web;
export 'package:google_sign_in_web/web_only.dart';
import 'package:flutter/widgets.dart';

Widget renderButtonWithParams({VoidCallback? onPressed}) {
  return web.renderButton(
    configuration: web.GSIButtonConfiguration(
      type: web.GSIButtonType.standard,
      theme: web.GSIButtonTheme.outline,
      size: web.GSIButtonSize.large,
      text: web.GSIButtonText.signin,
      shape: web.GSIButtonShape.pill,
    ),
  );
}
