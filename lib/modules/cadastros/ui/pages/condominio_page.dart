import 'package:flutter/material.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci_common/models/condominio_model.dart';
import 'package:jxwidgets/jxwidgets.dart';

class CondominioPage extends StatefulWidget {
  const CondominioPage({super.key}) : super();

  @override
  State<CondominioPage> createState() => _CondominioPageState();
}

class _CondominioPageState extends State<CondominioPage> {
  final store = getController<CondominioModel>();

  late final JxTableGridController _gridController;

  @override
  void initState() {
    super.initState();
    _gridController = JxTableGridController(initialData: _data);

    // Adiciona um listener para reconstruir a página quando o controller notificar mudanças.
    _gridController.addListener(() {
      // setState não é mais necessário aqui, pois o controller não reconstrói a UI diretamente.
      // A UI reage às ações do controller (navegação, etc.) através do state do JxTableGrid.
    });
  }

  final List<JxRow> _data = [];

  @override
  void dispose() {
    _gridController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    store.refresh();

    return JxTableGridPage(columns: [], data: [], controller: _gridController);
  }
}
