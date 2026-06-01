import 'package:flutter/material.dart';

class JxRoute {
  static String? getId(BuildContext context) {
    return ModalRoute.of(context)?.settings.arguments as String?;
  }
}
