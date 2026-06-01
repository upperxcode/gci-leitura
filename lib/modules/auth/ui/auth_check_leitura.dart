import 'package:flutter/material.dart';
import 'package:gci_common/gci_common.dart';
import 'package:gci/modules/auth/ui/pages/login_page.dart';
import 'package:gci/modules/leitura/ui/leitura_page.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// AuthCheckLeitura: Versão isolada do verificador de autenticação para o App de Leitura.
///
/// DIFERENÇA DO ORIGINAL:
/// - Não importa BasePage (evita trazer menu_items e Admin/Financeiro).
/// - Não redireciona para Admin/Dashboard.
/// - Redireciona APENAS para LeituraPage.
class AuthCheckLeitura extends StatefulWidget {
  const AuthCheckLeitura({super.key});

  @override
  State<AuthCheckLeitura> createState() => _AuthCheckLeituraState();
}

class _AuthCheckLeituraState extends State<AuthCheckLeitura> {
  final _authService = GetIt.instance.get<AuthService>();
  final _supabaseClient = Supabase.instance.client;
  final _profileService = GetIt.instance.get<ProfileService>();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _supabaseClient.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoading();
        }

        final session =
            snapshot.data?.session ?? _supabaseClient.auth.currentSession;

        if (session != null) {
          // Usuário autenticado, agora buscamos o perfil
          return FutureBuilder<Map<String, dynamic>?>(
            future: _authService.fetchUserProfileAndValidate(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return _buildLoading("Validando perfil...");
              }

              if (profileSnapshot.hasData && profileSnapshot.data != null) {
                // Perfil carregado com sucesso, popula o serviço e libera o acesso
                _profileService.setProfileData(profileSnapshot.data!);

                // Leitura não exige seleção de perfil complexa no login
                _profileService.requiresSelection = false;

                // Retorna LeituraPage DIRETAMENTE (Sem BasePage)
                return const LeituraPage();
              } else {
                if (profileSnapshot.hasError) {
                  // Tratamento de erro se necessário
                }
                // Se falhar ou voltar nulo (sem permissão/erro), volta pro login
                return const LoginPage();
              }
            },
          );
        } else {
          return const LoginPage();
        }
      },
    );
  }

  Widget _buildLoading([String msg = 'Carregando...']) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(msg),
          ],
        ),
      ),
    );
  }
}
