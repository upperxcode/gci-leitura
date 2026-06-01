import 'dart:async';
import 'dart:convert'; // Json Decode
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gci/core/utils/app_constants.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:jxlog/jx_log.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:get_it/get_it.dart';
import 'package:gci/core/services/profile.dart';
import 'package:gci/core/components/database_manager.dart';

// Escopos necessários para o Supabase
const List<String> scopes = <String>[
  'email',
  'profile',
  'openid', // Necessário para obter idToken
];

class AuthService {
  final SupabaseClient _supabaseClient;
  GoogleSignIn? _googleSignInInstance;
  Future<Map<String, dynamic>?>? _userProfileFuture;
  static String? _manualLoginIntent;

  AuthService() : _supabaseClient = Supabase.instance.client;

  User? get user => _supabaseClient.auth.currentUser;

  void setManualLoginIntent(String mode) {
    _manualLoginIntent = mode;
    JxLog.info("Manual login intent set to: $mode (Static Global)");
  }

  // Configura a instância e listeners
  Future<void> init() async {
    _googleSignInInstance = GoogleSignIn(
      clientId: kIsWeb ? clientId : null,
      serverClientId: serverClientId,
      scopes: scopes,
    );

    // Escuta mudanças no usuário (Login/Logout)
    _googleSignInInstance!.onCurrentUserChanged.listen((
      GoogleSignInAccount? account,
    ) {
      if (account != null) {
        JxLog.info('Usuário logado: ${account.email}');
        authenticateWithSupabase(account);
      } else {
        JxLog.info('Usuário deslogado');
      }
    });

    // Tenta login silencioso na inicialização se apropriado
    // await _googleSignInInstance!.signInSilently();
  }

  Future<void> saveLoginControl(String mode) async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) return;
    try {
      final data = {
        'user_id': user.id,
        'login_mode': mode,
        'tipo_evento': 'LOGIN',
      };
      await _supabaseClient.from('login_control').insert(data);
    } catch (e) {
      // Ignore login control errors (especially offline)
      JxLog.warn('Erro (ignorado) ao salvar controle de login: $e');
    }
  }

  Future<AuthResponse> signInWithPassword(String email, String password) async {
    return _supabaseClient.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<Map<String, dynamic>?> fetchUserProfileAndValidate() async {
    if (_userProfileFuture != null) return _userProfileFuture;
    _userProfileFuture = _fetchUserProfileInternal();
    return _userProfileFuture;
  }

  Future<Map<String, dynamic>?> _fetchUserProfileInternal() async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) return null;

    try {
      // Lógica de Retry para erros 502/500 temporários
      Map<String, dynamic>? profile;
      int retries = 0;
      while (retries < 2) {
        try {
          profile = await _supabaseClient
              .from('profiles')
              .select('*, pessoas:pessoa_id(nome)')
              .eq('id', user.id)
              .single();
          break; // Sucesso
        } catch (e) {
          retries++;
          if (retries >= 2) rethrow; // Falha real após retentativas
          JxLog.warn(
            'Tentativa $retries falhou (Provável erro server 502/500). Aguardando...',
          );
          await Future.delayed(const Duration(seconds: 3));
        }
      }

      if (profile == null) return null;

      if (profile['pessoas'] != null) {
        profile['nome'] = profile['pessoas']['nome'];
      }

      final profileService = GetIt.instance.get<ProfileService>();
      if (_manualLoginIntent != null) {
        profileService.loginMode = _manualLoginIntent!;
        await saveLoginControl(_manualLoginIntent!);
        _manualLoginIntent = null;
      } else {
        final Map<String, dynamic>? loginControl = await _supabaseClient
            .from('login_control')
            .select('login_mode, created_at')
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (loginControl != null) {
          profileService.loginMode = loginControl['login_mode'] as String;
        } else {
          await saveLoginControl(profileService.loginMode);
        }
      }

      if (profile['vinculo_status'] != 'ativo') return null;

      profile['email'] = user.email;
      profile['avatar_url'] ??= user.userMetadata?['avatar_url'];

      if (profile['administradora_id'] == null) {
        await _supabaseClient.auth.signOut();
        return null;
      }

      await _cacheProfile(user.id, profile);
      return profile;
    } catch (e) {
      JxLog.warn('Falha ao buscar profile online: $e');

      // OFFLINE FALLBACK
      JxLog.info('Tentando carregar profile do cache...');
      final cached = await _loadCachedProfile(user.id);
      if (cached != null) {
        JxLog.info('Profile carregado do cache OFFLINE.');
        return cached;
      }

      JxLog.error('Sem profile online ou offline.');
      return null;
    } finally {
      _userProfileFuture = null;
    }
  }

  // --- Caching Methods ---

  Future<void> _cacheProfile(
    String userId,
    Map<String, dynamic> profile,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'profile_cache_$userId';
      final jsonStr = jsonEncode(profile);
      await prefs.setString(key, jsonStr);
      JxLog.trace('Profile cacheado para $userId');
    } catch (e) {
      JxLog.error('Erro ao cachear profile: $e');
    }
  }

  Future<Map<String, dynamic>?> _loadCachedProfile(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'profile_cache_$userId';
      final jsonStr = prefs.getString(key);
      if (jsonStr != null) {
        return jsonDecode(jsonStr) as Map<String, dynamic>;
      }
    } catch (e) {
      JxLog.error('Erro ao ler cache profile: $e');
    }
    return null;
  }

  Future<AuthResponse> authenticateWithSupabase(
    GoogleSignInAccount user,
  ) async {
    try {
      final GoogleSignInAuthentication googleAuth = await user.authentication;
      final String? idToken = googleAuth.idToken;
      final String? accessToken = googleAuth.accessToken;

      if (idToken == null) throw Exception('IdToken não disponível.');

      AuthResponse response = await _supabaseClient.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      if (response.user != null) _registrarEvento('LOGIN');
      return response;
    } catch (e) {
      JxLog.error('Erro Auth Supabase: $e');
      rethrow;
    }
  }

  Future<bool> requestScopes(List<String> scopes) async {
    return await _googleSignInInstance!.requestScopes(scopes);
  }

  Future<GoogleSignInAccount?> handleSignIn() async {
    try {
      final GoogleSignIn signIn =
          _googleSignInInstance ??
          GoogleSignIn(
            clientId: kIsWeb ? clientId : null,
            serverClientId: serverClientId,
            scopes: scopes,
          );
      return await signIn.signIn();
    } catch (e) {
      JxLog.error('Erro no login: $e');
      rethrow;
    }
  }

  Future<void> handleSignOut() async {
    try {
      final GoogleSignIn signIn =
          _googleSignInInstance ??
          GoogleSignIn(
            clientId: kIsWeb ? clientId : null,
            serverClientId: serverClientId,
            scopes: scopes,
          );
      await signIn.disconnect();
    } catch (_) {}

    // Limpa dados locais para segurança multi-usuário
    try {
      if (!kIsWeb) await DatabaseManager().clearLocalDatabase();
      GetIt.instance.get<ProfileService>().clearProfileData();
    } catch (e) {
      JxLog.warn('Aviso ao limpar dados locais no logout: $e');
    }

    await _supabaseClient.auth.signOut();
  }

  String errorMessageFromSignInException(Object e) => 'Erro Google Sign-In: $e';

  Future<GoogleSignIn> getGoogleSignInInstance() async {
    _googleSignInInstance ??= GoogleSignIn(
      clientId: kIsWeb ? clientId : null,
      serverClientId: serverClientId,
      scopes: scopes,
    );
    return _googleSignInInstance!;
  }

  Future<void> _registrarEvento(String event) async {
    // implementation if needed...
  }
}
