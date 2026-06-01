import 'package:flutter/material.dart';
import 'package:jxlog/log.dart';

/// Classe base para formulários que carregam dados via Controller
abstract class JxFormPage<T extends StatefulWidget> extends State<T> {
  // --- Contratos que o filho deve implementar ---
  dynamic get controller; // O GenericController
  String? get entityId; // O ID recebido na rota (widget.id)

  // --- Estado compartilhado ---
  bool isLoading = true;
  final formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  /// Lógica padrão de carga
  Future<void> _initLoad() async {
    try {
      if (entityId != null) {
        // Modo Edição: Carrega do banco
        await controller.load(entityId!);
      } else {
        // Modo Inclusão: Limpa e prepara defaults
        prepareNewRecord();
      }
    } catch (e) {
      JxLog.error('Erro ao carregar dados: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  /// Limpa os campos. O filho pode sobrescrever para setar valores default.
  void prepareNewRecord() {
    controller.fields?.forEach((f) => f.value = null);
  }

  /// Lógica padrão de salvamento
  Future<void> saveAndClose() async {
    // 1. Validação do Form
    JxLog.info("Validando formulário");
    if (!formKey.currentState!.validate()) {
      JxLog.info("Formulário inválido");
      return;
    }

    bool success;
    // 2. Salva no banco
    if (entityId == null) {
      JxLog.info("Salvando novo registro");
      success = await controller.saveRecord();
    } else {
      JxLog.info("Salvando registro existente");
      success = await controller.saveRecord(id: entityId);
    }

    // 3. Feedback e Fechamento
    if (success == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Salvo com sucesso!")));
      Navigator.of(context).pop(true);
    } else if (mounted && controller.errorMessage != null) {
      // Opcional: Mostrar erro se houver
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.errorMessage!),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
