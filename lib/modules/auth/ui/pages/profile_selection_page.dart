import 'package:flutter/material.dart';
import 'package:gci_common/gci_common.dart';
import 'package:get_it/get_it.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:gci/core/components/jx_text_style.dart';

class ProfileSelectionPage extends StatelessWidget {
  const ProfileSelectionPage({super.key});

  bool get _canShowAdmin {
    if (kIsWeb) return true;
    return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  }

  bool get _canShowLeitor {
    if (kIsWeb) return false; // Leitor never on web
    return Platform.isAndroid || Platform.isIOS;
  }

  @override
  Widget build(BuildContext context) {
    final profileService = GetIt.instance.get<ProfileService>();
    final roles = profileService.role;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Selecione seu Perfil'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final authService = GetIt.instance.get<AuthService>();
              await authService.handleSignOut();
            },
          ),
        ],
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "Como deseja acessar?",
                textAlign: TextAlign.center,
                style: JxTextStyle.get(context, size: 22, isBold: true),
              ),
              const SizedBox(height: 32),
              if (roles.contains('admin') && _canShowAdmin)
                _buildOption(
                  context,
                  'Administrador',
                  'admin',
                  Icons.admin_panel_settings,
                  Colors.red,
                ),
              if (roles.contains('editor'))
                _buildOption(
                  context,
                  'Editor',
                  'editor',
                  Icons.edit_note,
                  Colors.blue,
                ),
              if (roles.contains('leitor') && _canShowLeitor)
                _buildOption(
                  context,
                  'Leiturista',
                  'leiturista',
                  Icons.water_drop,
                  Colors.teal,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(
    BuildContext context,
    String label,
    String mode,
    IconData icon,
    MaterialColor color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.all(20),
          // backgroundColor: Colors.white, // Removed to use Theme
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          foregroundColor: color.shade800,
          elevation: 2,
          side: BorderSide(color: color.shade200),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: () => _selectMode(context, mode),
        child: Row(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(width: 16),
            Text(
              label,
              style: JxTextStyle.get(context, size: 18, isBold: true),
            ),
            const Spacer(),
            const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Future<void> _selectMode(BuildContext context, String mode) async {
    final profileService = GetIt.instance.get<ProfileService>();
    final authService = GetIt.instance.get<AuthService>();

    profileService.loginMode = mode;
    profileService.requiresSelection = false; // Process complete

    await authService.saveLoginControl(mode);

    // Force AuthCheck to rebuild/redirect by updating state or effectively just relying on the Stream?
    // Since 'requiresSelection' is now false, AuthCheck (if it rebuilds) will pass.
    // But changing a GetIt service variable doesn't trigger rebuilds automatically using StreamBuilder of Supabase.
    // However, we can just navigate or let a ValueNotifier listener handle it.
    // simpler: Modify AuthCheck to listen to a ValueNotifier or just Navigator replacement?

    // Ideally AuthCheck should be listening to ProfileService if we want it reactive.
    // But assuming AuthCheck is the parent, we can't easily force it to rebuild from here without a global state manager like MobX/Provider.
    // Wait, we can just force a rebuild via setState if accessible? No.

    // Workaround: We are at the 'top' level navigation-wise if AuthCheck returned this.
    // Actually, AuthCheck returns a Widget. If we are In that widget tree...
    // We can simply Navigate to '/' which is AuthCheck?
    // No, we need to signal AuthCheck to re-evaluate.

    // Since GCI uses GetIt, do we have a store? 'jx_data' was mentioned.
    // Let's check ProfileService again.

    // For now, let's use a callback or just Navigator.pushReplacementNamed(context, '/');
    // If '/' maps to AuthCheck, it will run build again, see requiresSelection = false, and go to Dashboard.

    if (context.mounted) {
      Navigator.of(context).pushReplacementNamed('/');
    }
  }
}
