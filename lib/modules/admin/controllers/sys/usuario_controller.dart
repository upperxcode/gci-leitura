import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci/core/security/permission_controller.dart';
import 'package:gci_common/models/profile_model.dart';
import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:jxlog/jx_log.dart';
import 'package:gci/core/components/database_manager.dart';

// MUDANÇA 1: Estende GenericController em vez de SupabaseController
class UsuarioController extends GenericController<ProfileModel> {
  UsuarioController({super.dataSource})
      : super(ProfileModel(), (fields) => ProfileModel());

  // --- MÉTODOS CUSTOMIZADOS (Mantidos idênticos) ---

  /// Recupera a lista de condomínios que o usuário tem acesso via RPC.
  /// Retorna uma lista de maps contendo detalhes do condomínio e a role do usuário.
  Future<List<Map<String, dynamic>>> fetchMyAccesses() async {
    try {
      final List<dynamic> response = await client.rpc('get_meus_acessos');
      // [DEBUG] Log response to fix Sem Nome
      if (response.isNotEmpty) {
        JxLog.info('get_meus_acessos response [0]: ${response.first}');
      }
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      JxLog.error('Erro ao buscar acessos via RPC get_meus_acessos: $e');
      return [];
    }
  }

  /// Fetch all condominiums that a specific user has access to.
  Future<List<int>> fetchUserCondominioIds(String userId) async {
    try {
      // 1. TENTA ONLINE (PULL DIRETO)
      final response = await client
          .from('usuario_condominio')
          .select('condominio_id')
          .eq('usuario_id', userId)
          .timeout(const Duration(seconds: 5));

      final List<int> ids = (response as List)
          .map((e) => int.tryParse(e['condominio_id'].toString()) ?? 0)
          .where((id) => id > 0)
          .toList();
      return ids;
    } catch (e) {
      JxLog.warn('Fallback offline: Recuperando acessos do banco local...');
      // 2. FALLBACK OFFLINE (QUERY LOCAL)
      try {
        final localData = await DatabaseManager().query('usuario_condominio');
        return localData
            .map((e) => int.tryParse(e['condominio_id'].toString()) ?? 0)
            .where((id) => id > 0)
            .toList();
      } catch (localErr) {
        JxLog.error('Erro total ao buscar acessos (Online/Offline): $localErr');
        return [];
      }
    }
  }

  /// Grant or Revoke access to a condominium for a user.
  Future<void> toggleAccess(String userId, int condominioId, bool grant) async {
    try {
      if (grant) {
        // Create link
        await client.from('usuario_condominio').insert({
          'usuario_id': userId,
          'condominio_id': condominioId,
          'role': 'operator',
        });
      } else {
        // Remove link
        await client
            .from('usuario_condominio')
            .delete()
            .eq('usuario_id', userId)
            .eq('condominio_id', condominioId);
      }
      notifyListeners();
    } catch (e) {
      JxLog.error(
        'Error toggling access ($grant) for user $userId to condo $condominioId: $e',
      );
      rethrow;
    }
  }

  /// Update the user's profile data (Pessoa linkage, Roles, Status)
  Future<void> updateProfile(
    String userId,
    Map<String, dynamic> updates,
  ) async {
    try {
      await client.from('profiles').update(updates).eq('id', userId);
      notifyListeners();
    } catch (e) {
      JxLog.error('Error updating profile for $userId: $e');
      rethrow;
    }
  }

  /// Fetch audit logs (login/logout history) for the user
  Future<List<Map<String, dynamic>>> fetchAuditLogs(String userId) async {
    try {
      final response = await client
          .from('login_control')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(50);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      JxLog.error('Error fetching audit logs for $userId: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchPermissions(String userId) async {
    try {
      final response = await client
          .from('profiles_perm')
          .select()
          .eq('profile_id', userId)
          .order('funcionalidade');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      JxLog.error('Error fetching permissions for $userId: $e');
      return [];
    }
  }

  /// Upsert a permission for a specific user and feature
  Future<void> updatePermission(
    String userId,
    String feature, {
    required String description,
    required bool canView,
    required bool canEdit,
    required bool canDelete,
  }) async {
    try {
      // Upsert based on (profile_id, funcionalidade) combination
      // Normalize to lowercase for consistency and RLS compatibility
      final normalizedFeature = feature.toLowerCase();

      await client.from('profiles_perm').upsert({
        'profile_id': userId,
        'funcionalidade': normalizedFeature,
        'descricao': description,
        'ver': canView,
        'editar': canEdit,
        'deletar': canDelete,
      }, onConflict: 'profile_id, funcionalidade');

      // Refresh current user permissions if they are the one being edited
      final currentUserId = client.auth.currentUser?.id;
      if (userId == currentUserId) {
        GetIt.I.get<PermissionController>().loadUserPermissions(userId);
      }

      notifyListeners();
    } catch (e) {
      JxLog.error('Error updating permission for $userId/$feature: $e');
      rethrow;
    }
  }
}
