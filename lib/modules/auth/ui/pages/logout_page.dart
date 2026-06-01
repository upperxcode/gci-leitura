import 'package:flutter/material.dart';
import 'package:gci_common/gci_common.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gci/core/ui/pages/base_page.dart';

/// A `LogoutPage` é uma tela simples com um botão para encerrar a sessão do usuário.
class LogoutPage extends StatelessWidget {
  const LogoutPage({super.key});

  /// Função para realizar o logout do Supabase de forma segura.
  Future<void> _signOut(BuildContext context) async {
    try {
      // Usa AuthService para garantir desconexão do Google e limpeza local
      await GetIt.instance.get<AuthService>().handleSignOut();

      // O AuthGate detecta a mudança de estado e cuida da navegação.
      // Mas como esta página está no topo da pilha, precisamos navegar manualmente para limpar a pilha.
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    } on AuthException catch (e) {
      // Lida com erros específicos de autenticação, se necessário.
      // Exibe um SnackBar para informar o usuário sobre o erro.
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao fazer logout: ${e.message}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      // Lida com erros genéricos.
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Um erro inesperado ocorreu: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      showDrawer: false,
      title: 'Logout',
      body: Center(
        child: ElevatedButton.icon(
          onPressed: () => _signOut(context),
          icon: const Icon(Icons.logout),
          label: const Text('Sair'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
        ),
      ),
    );
  }
}
