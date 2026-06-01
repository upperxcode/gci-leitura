import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:gci_common/services/profile_service.dart';
import 'app_feature.dart';
import 'permission_model.dart';

class PermissionController extends ChangeNotifier {
  final SupabaseClient _client = Supabase.instance.client;
  final ProfileService _profile = GetIt.instance.get<ProfileService>();

  // Mapa em memória para busca instantânea O(1)
  final Map<String, PermissionModel> _permissions = {};

  PermissionController() {
    // Escuta mudanças no perfil (como mudar para Modo Admin)
    // para notificar quem ouve as permissões.
    _profile.addListener(notifyListeners);
  }

  @override
  void dispose() {
    _profile.removeListener(notifyListeners);
    super.dispose();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Chama isso logo após o usuário fazer login
  Future<void> loadUserPermissions(String profileId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _client
          .from('profiles_perm')
          .select()
          .eq('profile_id', profileId);

      _permissions.clear();

      for (var item in response) {
        final perm = PermissionModel.fromMap(item);
        // Normaliza para lowercase para evitar problemas de case-sensitivity
        _permissions[perm.funcionalidade.toLowerCase()] = perm;
      }
    } catch (e) {
      debugPrint("Erro ao carregar permissões: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Limpa ao fazer logout
  void clear() {
    _permissions.clear();
    notifyListeners();
  }

  // --- MÉTODOS DE CHECAGEM ---

  bool canView(AppFeature feature) {
    if (_profile.isAdminMode) return true;
    final key = feature.dbName.toLowerCase();
    return _permissions[key]?.ver ?? false;
  }

  bool canEdit(AppFeature feature) {
    if (_profile.isAdminMode) return true;
    final key = feature.dbName.toLowerCase();
    return _permissions[key]?.editar ?? false;
  }

  bool canDelete(AppFeature feature) {
    if (_profile.isAdminMode) return true;
    final key = feature.dbName.toLowerCase();
    return _permissions[key]?.deletar ?? false;
  }
}
