import 'package:jxrdata/jxrdata.dart';

class NotificationTemplateModel extends JxModel {
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('administradora_id', FtString()),
    JxField.of('slug', FtString()),
    JxField.of('title_template', FtString()),
    JxField.of('body_template', FtString()),
    JxField.of('description', FtString()),
  ];

  @override
  final tableName = "notification_templates";
}

class NotificationGroupModel extends JxModel {
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('administradora_id', FtString()),
    JxField.of('condominio_id', FtInteger()),
    JxField.of('name', FtString()),
    JxField.of('slug', FtString()),
    JxField.of('whatsapp_group_id', FtString(), notNull: false),
  ];

  @override
  final tableName = "notification_groups";
}

class NotificationGroupMemberModel extends JxModel {
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('administradora_id', FtString()),
    JxField.of('group_id', FtString()),
    JxField.of('pessoa_id', FtInteger()),
    // Campo virtual para exibir o nome da pessoa
    JxField.of('nome_pessoa', FtString(), readOnly: true),
  ];

  @override
  final tableName = "notification_group_members";
}

class NotificationEventRuleModel extends JxModel {
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('administradora_id', FtString()),
    JxField.of('event_name', FtString()),
    JxField.of('status_target', FtString()),
    JxField.of('template_id', FtString()),
    JxField.of('target_roles', FtList()),
    JxField.of('target_groups', FtList()),
    JxField.of('target_people_ids', FtList()),
    JxField.of('preferred_channels', FtList()),
    JxField.of('is_active', FtBool()),
  ];

  @override
  final tableName = "notification_event_rules";
}

class NotificationCampaignModel extends JxModel {
  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()),
    JxField.of('administradora_id', FtString()),
    JxField.of('condominio_id', FtInteger()),
    JxField.of('title', FtString()),
    JxField.of('body', FtString()),
    JxField.of('template_id', FtString()),
    JxField.of('grupos', FtList()),
    JxField.of('pessoas_ids', FtList()),
    JxField.of('slug_evento', FtString()),
    JxField.of('created_by', FtString()),
    JxField.of('scheduled_start', FtDateTime()),
    JxField.of('scheduled_end', FtDateTime()),
    JxField.of('frequency', FtString()),
    JxField.of('preferred_channels', FtList()),
    JxField.of('preferred_channel', FtList(), notNull: false),
    JxField.of('status', FtString()),
    JxField.of('verification_timestamp', FtDateTime(), notNull: false),
    JxField.of('created_at', FtDateTime()),
  ];

  @override
  final tableName = "notification_campaigns";
}
