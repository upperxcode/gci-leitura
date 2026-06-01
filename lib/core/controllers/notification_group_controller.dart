import 'package:gci/core/controllers/supabase_controller.dart';
import 'package:gci/core/models/notification_models.dart';

class NotificationGroupController
    extends SupabaseController<NotificationGroupModel> {
  NotificationGroupController()
    : super(
        NotificationGroupModel(),
        (_) => NotificationGroupModel(),
        orderBy: 'name',
      );
}

class NotificationGroupMemberController
    extends SupabaseController<NotificationGroupMemberModel> {
  NotificationGroupMemberController()
    : super(
        NotificationGroupMemberModel(),
        (_) => NotificationGroupMemberModel(),
      );

  Future<void> fetchByGroup(String groupId) async {
    // 1. Busca os membros do grupo
    final membersRes = await client
        .from('notification_group_members')
        .select('*')
        .eq('group_id', groupId);

    final List members = membersRes as List;
    if (members.isEmpty) {
      data = [];
      return;
    }

    // 2. Extrai os IDs das pessoas únicas
    final pessoaIds = members.map((e) => e['pessoa_id']).toSet().toList();

    // 3. Busca os nomes na tabela pessoas
    final namesRes = await client
        .from('pessoas')
        .select('id, nome')
        .inFilter('id', pessoaIds);

    final Map<int, String> namesMap = {
      for (var item in (namesRes as List))
        item['id'] as int: item['nome'] as String,
    };

    // 4. Mescla os dados em memória
    data = members.map((e) {
      final map = Map<String, dynamic>.from(e);
      map['nome_pessoa'] = namesMap[e['pessoa_id']];
      return map;
    }).toList();
  }
}

class NotificationEventRuleController
    extends SupabaseController<NotificationEventRuleModel> {
  NotificationEventRuleController()
    : super(
        NotificationEventRuleModel(),
        (_) => NotificationEventRuleModel(),
        orderBy: 'event_name',
      );
}

class NotificationTemplateController
    extends SupabaseController<NotificationTemplateModel> {
  NotificationTemplateController()
    : super(
        NotificationTemplateModel(),
        (_) => NotificationTemplateModel(),
        orderBy: 'slug',
      );
}

class NotificationCampaignController
    extends SupabaseController<NotificationCampaignModel> {
  NotificationCampaignController()
    : super(
        NotificationCampaignModel(),
        (_) => NotificationCampaignModel(),
        orderBy: 'created_at desc',
      );
}
