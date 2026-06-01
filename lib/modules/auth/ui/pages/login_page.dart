import 'dart:async';
import 'package:gci/core/components/login/web_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:gci_common/gci_common.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gci/core/components/jx_text_style.dart';
import 'package:jxlog/jx_log.dart';
import 'package:gci/core/ui/theme/jx_design_system.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'signup_page.dart';
import 'forgot_password_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _authService = GetIt.instance.get<AuthService>();
  final _profileService = GetIt.instance.get<ProfileService>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String _errorMessage = '';
  bool _obscurePassword = true;

  StreamSubscription<GoogleSignInAccount?>? _googleSubscription;

  @override
  void initState() {
    super.initState();
    _authService.init();
    _profileService.loginMode = 'editor';
    _profileService.requiresSelection = true;

    // Listen to Google Sign-In events (Required for Web GSI)
    if (kIsWeb) {
      _googleSubscription = _authService.onGoogleCurrentUserChanged?.listen((
        user,
      ) {
        if (user != null) {
          _authenticateWithGoogleUser(user);
        }
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _googleSubscription?.cancel();
    super.dispose();
  }

  Future<void> _authenticateWithGoogleUser(GoogleSignInAccount user) async {
    // Avoid double processing if already loading
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      JxLog.info(
        "Login: Iniciando autenticação Google para usuário: ${user.email}",
      );
      _profileService.requiresSelection = true;
      await _authService.authenticateWithSupabase(user);
      JxLog.info("Login: Autenticação Supabase concluída com sucesso.");

      // Fallback: Se por algum motivo o AuthCheck não reagir, navegamos para a raiz.
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Erro de autenticação: ${e.message}';
          _profileService.requiresSelection = false;
        });
      }
    } catch (e) {
      _handleGenericError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    // On Web, the button handles the flow, and the listener _authenticateWithGoogleUser catches it.
    // However, if called manually, we should proceed.
    JxLog.info("Login: _handleGoogleSignIn acionado (Web: $kIsWeb)");

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      _profileService.requiresSelection = true;
      final dynamic result = await _authService.handleSignIn();

      if (result is GoogleSignInAccount) {
        JxLog.info(
          "Login: Google SignIn manual retornou usuário: ${result.email}",
        );
        await _authService.authenticateWithSupabase(result);
      } else if (result is bool && result == true) {
        JxLog.info("Login: Fluxo OAuth Desktop iniciado.");
        return;
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Erro de autenticação: ${e.message}';
          _profileService.requiresSelection = false;
        });
      }
    } catch (e) {
      _handleGenericError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleEmailSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _errorMessage = "Por favor, preencha e-mail e senha.");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      _profileService.requiresSelection = true;
      await _authService.signInWithPassword(email, password);
    } on AuthException catch (_) {
      setState(() {
        _errorMessage = "Email ou senha incorretos.";
        _profileService.requiresSelection = false;
      });
    } catch (e) {
      _handleGenericError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleGenericError(dynamic e) {
    final errorString = e.toString().toLowerCase();
    final isNetworkError =
        errorString.contains('network') ||
        errorString.contains('socket') ||
        errorString.contains('connection');

    setState(() {
      if (isNetworkError) {
        _errorMessage =
            '⚠️ CONEXÃO NECESSÁRIA\nO primeiro login precisa ser feito com internet.';
      } else {
        _errorMessage = 'Erro: $e';
      }
      _profileService.requiresSelection = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Technical Background
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    JxDesignSystem.midnightSlate,
                    JxDesignSystem.midnightSlate.withValues(alpha: 0.8),
                    Colors.black,
                  ],
                ),
              ),
            ),
          ),

          // Subtle Grid Pattern Overlay (Visual Brutalism)
          Positioned.fill(
            child: Opacity(
              opacity: 0.03,
              child: GridPaper(
                color: JxDesignSystem.crystalEmerald,
                divisions: 1,
                interval: 100,
                subdivisions: 1,
              ),
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: AnimationLimiter(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: AnimationConfiguration.toStaggeredList(
                    duration: const Duration(milliseconds: 600),
                    childAnimationBuilder: (widget) => SlideAnimation(
                      horizontalOffset: 50.0,
                      child: FadeInAnimation(child: widget),
                    ),
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 48),
                      Container(
                        constraints: const BoxConstraints(maxWidth: 400),
                        decoration: JxDesignSystem.glassDecoration(
                          context: context,
                          opacity: 0.08,
                          blur: 20,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            JxDesignSystem.borderRadiusSharp,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildLoginForm(),
                                const SizedBox(height: 32),
                                _buildActionButtons(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      _buildFooter(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: JxDesignSystem.crystalEmerald.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(
              JxDesignSystem.borderRadiusSharp,
            ),
            border: Border.all(
              color: JxDesignSystem.crystalEmerald.withValues(alpha: 0.3),
            ),
          ),
          child: Icon(
            Icons.qr_code_scanner, // More technical feel
            size: 48,
            color: JxDesignSystem.crystalEmerald,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          "GCI SYSTEM",
          style: JxTextStyle.get(
            context,
            size: 28,
            isBold: true,
            color: Colors.white,
            letterSpacing: 4.0,
          ),
        ),
        const SizedBox(height: 8),
        Container(height: 2, width: 40, color: JxDesignSystem.crystalEmerald),
        const SizedBox(height: 16),
        Text(
          "GESTÃO CONDOMINIAL INTELIGENTE".toUpperCase(),
          textAlign: TextAlign.center,
          style: JxTextStyle.get(
            context,
            size: 10,
            color: Colors.white70,
            letterSpacing: 2.0,
            weight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm() {
    return Column(
      children: [
        _buildTextField(
          controller: _emailController,
          label: "E-mail",
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _passwordController,
          label: "Senha",
          icon: Icons.lock_outline,
          obscureText: _obscurePassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 20,
            ),
            onPressed: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ForgotPasswordPage()),
            ),
            child: Text(
              "Esqueceu a senha?",
              style: JxTextStyle.get(context, isPrimary: true, size: 13),
            ),
          ),
        ),
        if (_errorMessage.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            _errorMessage,
            textAlign: TextAlign.center,
            style: JxTextStyle.get(context, isError: true, size: 13),
          ),
        ],
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: JxTextStyle.get(context, color: Colors.white),
      decoration: InputDecoration(
        labelText: label.toUpperCase(),
        labelStyle: JxTextStyle.get(
          context,
          size: 10,
          letterSpacing: 1.5,
          color: Colors.white60,
        ),
        prefixIcon: Icon(icon, size: 20, color: JxDesignSystem.crystalEmerald),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JxDesignSystem.borderRadiusSharp),
          borderSide: BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JxDesignSystem.borderRadiusSharp),
          borderSide: BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(JxDesignSystem.borderRadiusSharp),
          borderSide: BorderSide(
            color: JxDesignSystem.crystalEmerald,
            width: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleEmailSignIn,
            style: ElevatedButton.styleFrom(
              backgroundColor: JxDesignSystem.crystalEmerald,
              foregroundColor: Colors.black,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  JxDesignSystem.borderRadiusSharp,
                ),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.black,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    "AUTENTICAR",
                    style: JxTextStyle.get(
                      context,
                      isBold: true,
                      letterSpacing: 2,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Divider(color: Colors.white12)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "SSO",
                style: JxTextStyle.get(
                  context,
                  color: Colors.white38,
                  size: 10,
                  letterSpacing: 2,
                ),
              ),
            ),
            Expanded(child: Divider(color: Colors.white12)),
          ],
        ),
        const SizedBox(height: 24),
        if (kIsWeb)
          SizedBox(
            height: 44,
            child: renderButtonWithParams(onPressed: _handleGoogleSignIn),
          )
        else
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : _handleGoogleSignIn,
              icon: const Icon(Icons.g_mobiledata, size: 28),
              label: Text(
                "GOOGLE IDENTITY",
                style: JxTextStyle.get(context, size: 12, letterSpacing: 1),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    JxDesignSystem.borderRadiusSharp,
                  ),
                ),
                side: const BorderSide(color: Colors.white24),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Não tem uma conta?",
          style: JxTextStyle.get(context, isSecondary: true),
        ),
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SignupPage()),
          ),
          child: Text(
            "Cadastre-se",
            style: JxTextStyle.get(context, isPrimary: true, isBold: true),
          ),
        ),
      ],
    );
  }
}
