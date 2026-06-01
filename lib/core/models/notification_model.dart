import 'package:jxrdata/jxrdata.dart';

class NotificationModel extends JxModel {
  @override
  String get tableName => 'notifications';

  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('user_id', FtString(), visible: false),
    JxField.of('title', FtString(), displayName: 'Título'),
    JxField.of('body', FtString(), displayName: 'Mensagem'),
    JxField.of('is_read', FtBool(), displayName: 'Lida'),
    JxField.of('created_at', FtDateTime(), displayName: 'Data'),
    JxField.of('route', FtString(), displayName: 'Rota'),
    JxField.of('type', FtString()),
  ];

  NotificationModel();
}
