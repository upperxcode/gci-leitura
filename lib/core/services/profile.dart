import 'package:jxlog/jx_log.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';

class ProfileService with ChangeNotifier {
  // Padrão Singleton para garantir uma única instância
  static final ProfileService _instance = ProfileService._internal();

  factory ProfileService() {
    return _instance;
  }

  ProfileService._internal();

  // Propriedades para armazenar os dados do perfil
  String? nome;
  String? email;
  List<String> role = [];
  String? id;

  bool lgpdActive = false;
  bool aiModeActive = false;

  void toggleLgpd() {
    lgpdActive = !lgpdActive;
    notifyListeners();
  }

  void toggleAiMode() {
    aiModeActive = !aiModeActive;
    notifyListeners();
  }

  // Retorna as roles válidas para a plataforma atual
  List<String> get effectiveRoles {
    final List<String> available = List.from(role);

    // Web: Não aceita Leiturista
    if (kIsWeb) {
      available.removeWhere((r) => r == 'leitor' || r == 'coletor');
    }
    // Android/iOS: Não aceita Admin
    else if (Platform.isAndroid || Platform.isIOS) {
      available.removeWhere((r) => r == 'admin');
    }

    return available;
  }

  String? avatarUrl;
  String? administradora;

  // Modo de acesso (admin, editor, leiturista)
  String loginMode = 'editor';

  // Controle de Seleção de Perfil (Manual Login)
  bool requiresSelection = false;

  // Getter de compatibilidade
  bool get isAdminMode => loginMode == 'admin';
  set isAdminMode(bool value) => loginMode = value ? 'admin' : 'editor';

  void toggleAdminMode() {
    if (loginMode == 'admin') {
      loginMode = 'editor';
      JxLog.info('Perfil desativado para admin');
    } else {
      // Verifica se realmente pode ser admin
      if (role.contains('admin')) {
        loginMode = 'admin';
        JxLog.info('Perfil tem permissão para admin');
      } else {
        JxLog.info('Perfil não tem permissão para admin');
      }
    }
    notifyListeners(); // Mixin needed or just use reactive state management elsewhere?
    // ProfileService is a Singleton, usually not a ChangeNotifier unless mixed in.
    // If not, we might need to trigger a global refresh or App rebuild.
    // For now, let's assume AuthCheck streams or we rebuild UI.
  }

  // Label do perfil ativo baseado no login
  String get currentProfileLabel {
    switch (loginMode) {
      case 'admin':
        return 'Administrador (Ativo)';
      case 'leiturista':
        return 'Leiturista';
      case 'editor':
        return 'Editor';
      default:
        // Fallback for logic
        return 'Usuário';
    }
  }

  // Método para popular os dados após um login bem-sucedido
  void setProfileData(Map<String, dynamic> userData) {
    nome = userData['nome'] as String?;
    email = userData['email'] as String?;
    role = (userData['role'] as List?)?.cast<String>() ?? [];
    avatarUrl = userData['avatar_url'] as String?;
    administradora = userData['administradora_id'] as String?;
    id = userData['id'] as String?;

    JxLog.info('ProfileService carregado com o usuário: $nome');
  }

  // Método para limpar os dados no logout
  void clearProfileData() {
    nome = null;
    email = null;
    role = [];
    avatarUrl = null;
    loginMode = 'editor'; // [FIX] Reset mode on logout
    JxLog.info('ProfileService limpo.');
  }

  bool granted(List<String> roles) {
    for (var role in roles) {
      if (this.role.contains(role)) {
        return true;
      }
    }
    return false;
  }

  bool isColetor() {
    return role.contains('leitor') ||
        role.contains('coletor'); // 'coletor' legacy support
  }

  bool isSindico() {
    return role.contains('sindico');
  }

  bool isEditor() {
    return role.contains('editor');
  }

  // Getter de conveniência para verificar a role de administrador
  bool get isAdmin => role.contains('admin');

  // Condomínio Selecionado contextualmente
  Map<String, dynamic>? _selectedCondominio;

  Map<String, dynamic>? get selectedCondominio => _selectedCondominio;

  void setCondominio(Map<String, dynamic> condo) {
    _selectedCondominio = condo;
    JxLog.info('Condomínio selecionado: ${condo['nome']}');
  }

  int? get condominioId => _selectedCondominio?['id'];
  String? get condominioNome => _selectedCondominio?['nome'];

  void clearCondominio() {
    _selectedCondominio = null;
  }
}
