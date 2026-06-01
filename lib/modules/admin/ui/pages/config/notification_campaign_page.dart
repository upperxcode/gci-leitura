import 'package:flutter/material.dart';
import 'package:gci/modules/admin/ui/pages/config/tabs/notification_campaign_tab.dart';
import 'package:gci/modules/admin/ui/pages/config/tabs/notification_groups_tab.dart';
import 'package:gci/modules/admin/ui/pages/config/tabs/notification_rules_tab.dart';
import 'package:gci/modules/admin/ui/pages/config/tabs/notification_templates_tab.dart';

class NotificationCampaignPage extends StatelessWidget {
  const NotificationCampaignPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Central de Notificações'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.send), text: 'Comunicados'),
              Tab(icon: Icon(Icons.group_outlined), text: 'Grupos'),
              Tab(icon: Icon(Icons.auto_fix_high), text: 'Automação (Regras)'),
              Tab(
                icon: Icon(Icons.description_outlined),
                text: 'Modelos (Templates)',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            NotificationCampaignTab(),
            NotificationGroupsTab(),
            NotificationRulesTab(),
            NotificationTemplatesTab(),
          ],
        ),
      ),
    );
  }
}
