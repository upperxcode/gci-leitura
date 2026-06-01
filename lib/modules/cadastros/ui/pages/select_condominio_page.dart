import 'package:flutter/material.dart';
import 'package:gci_common/gci_common.dart';

import 'package:gci/core/utils/app_constants.dart';
import 'package:get_it/get_it.dart';
import 'package:gci/modules/admin/controllers/sys/usuario_controller.dart';
import 'package:jxwidgets/jxwidgets.dart';

import 'package:gci/core/components/jx_text_style.dart';
import 'package:gci/core/ui/pages/base_page.dart';

class SelectCondominioPage extends StatefulWidget {
  final VoidCallback? onSelectionComplete;
  const SelectCondominioPage({super.key, this.onSelectionComplete});

  @override
  State<SelectCondominioPage> createState() => _SelectCondominioPageState();
}

class _SelectCondominioPageState extends State<SelectCondominioPage> {
  final _authService = GetIt.instance.get<AuthService>();
  final _profileService = GetIt.instance.get<ProfileService>();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  Map<String, dynamic>? _selectedCondo;

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: "Selecionar Condomínio",
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            elevation: 4,
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Bem-vindo, Selecione o Condomínio",
                      style: JxTextStyle.get(context, size: 18, isBold: true),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    JxDbComboBox<Map<String, dynamic>>(
                      asyncItems: (filter) async {
                        // 1. Get Logged User ID
                        final userId = _authService.user?.id;
                        if (userId == null) return [];

                        // 2. Fetch Authorized Condominiums via RPC (Secure & Fast)
                        final usuarioController =
                            GetIt.I.isRegistered<UsuarioController>()
                            ? GetIt.I.get<UsuarioController>()
                            : UsuarioController();

                        // Busca direto da RPC que já filtra por segurança
                        final acessos = await usuarioController
                            .fetchMyAccesses();

                        // 3. Map to format expected by Dropdown (id, nome)
                        return acessos.map((e) {
                          return {
                            'id': e['condominio_id'] ?? e['id'],
                            'nome':
                                e['nome_condominio'] ??
                                e['nome'] ??
                                e['condominio_nome'] ??
                                'Sem Nome',
                            'role': e['role'] ?? e['user_role'],
                          };
                        }).toList();
                      },
                      itemAsString: (item) => item['nome'] ?? '',
                      onChanged: (value) {
                        setState(() {
                          _selectedCondo = value;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Condomínio',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        JxTextButton(
                          onPressed: () {
                            _authService.handleSignOut();
                          },
                          child: const Text("Sair"),
                        ),
                        JxElevatedButton(
                          onPressed: _selectedCondo == null
                              ? null
                              : () {
                                  _profileService.setCondominio(
                                    _selectedCondo!,
                                  );
                                  if (widget.onSelectionComplete != null) {
                                    widget.onSelectionComplete!();
                                  } else {
                                    Navigator.of(
                                      context,
                                    ).pushReplacementNamed(dashboardRoute);
                                  }
                                },
                          child: const Text("Acessar"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
