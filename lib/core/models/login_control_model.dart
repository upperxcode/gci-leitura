import 'package:jxrdata/jxrdata.dart';

class LoginControlModel extends JxModel {
  @override
  String get tableName => 'login_control'; // Tabela de logs de login ou controle

  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtInteger()),
    JxField.of('data_login', FtDateTime()),
    JxField.of('ip_address', FtString()),
    JxField.of('device_info', FtString()),
  ];

  LoginControlModel();
}
