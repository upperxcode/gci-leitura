import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:gci_common/gci_common.dart';
import 'package:gci/core/controllers/notification_group_controller.dart';
import 'package:jxlog/jx_log.dart';

class NotificationCampaignTab extends StatefulWidget {
  const NotificationCampaignTab({super.key});

  @override
  State<NotificationCampaignTab> createState() =>
      _NotificationCampaignTabState();
}

class _NotificationCampaignTabState extends State<NotificationCampaignTab> {
  final _campaignCtrl = GetIt.instance.get<NotificationCampaignController>();
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _idsController = TextEditingController();
  final _manualGroupsScrollController = ScrollController();
  dynamic _editingCampaignId;

  List<Map<String, dynamic>> _templates = [];
  String? _selectedTemplateId;
  String _groupSearchQuery = '';

  // Grupos Manuais
  List<Map<String, dynamic>> _manualGroups = [];
  final Map<String, bool> _selectedGroups = {};

  // Grupos
  bool _sendToMoradores = true;
  bool _sendToTitulares = false;
  bool _sendToFuncionarios = false;
  bool _sendToPrestadores = false;
  bool _sendToFornecedores = false;

  // Canais
  bool _channelPush = true;
  bool _channelWhatsApp = false;
  bool _channelEmail = false;

  DateTime? _scheduledDate;
  DateTime? _scheduledEndDate;
  String _frequency = 'once';

  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _idsController.dispose();
    _manualGroupsScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final service = GetIt.instance.get<NotificationService>();
    final templates = await service.fetchTemplates();

    // Carregar grupos manuais também
    final groupCtrl = NotificationGroupController();
    await groupCtrl.fetchData();

    setState(() {
      _templates = templates;
      _manualGroups = groupCtrl.data;
      for (var g in _manualGroups) {
        _selectedGroups[g['slug']] = false;
      }
    });

    await _campaignCtrl.fetchData();
  }

  void _onTemplateChanged(String? id) {
    JxLog.info('Template alterado para: $id');
    if (id == null) return;
    final template = _templates.firstWhere((t) => t['id'] == id);
    setState(() {
      _selectedTemplateId = id;
      _titleController.text = template['title_template'] ?? '';
      _bodyController.text = template['body_template'] ?? '';
    });
    JxLog.info(
      'Formulário populado com template. Título: ${_titleController.text}',
    );
  }

  Future<void> _clearForm() async {
    setState(() {
      _editingCampaignId = null;
      _titleController.clear();
      _bodyController.clear();
      _idsController.clear();
      _selectedTemplateId = null;
      _selectedGroups.updateAll((key, value) => false);
      _sendToMoradores = true;
      _sendToTitulares = false;
      _sendToFuncionarios = false;
      _sendToPrestadores = false;
      _sendToFornecedores = false;
      _channelPush = true;
      _channelWhatsApp = false;
      _channelEmail = false;
      _scheduledDate = null;
      _scheduledEndDate = null;
      _frequency = 'once';
    });
  }

  Future<void> _saveDraft() async {
    if (_titleController.text.isEmpty && _bodyController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha pelo menos o título ou a mensagem.'),
        ),
      );
      return;
    }
    await _save(status: 'draft');
  }

  Future<void> _save({required String status}) async {
    JxLog.info(
      'Salvando campanha com status: $status (Edição: $_editingCampaignId)',
    );
    setState(() => _isSending = true);
    try {
      final service = GetIt.instance.get<NotificationService>();
      final profileService = GetIt.instance.get<ProfileService>();
      final condominioId = profileService.condominioId;

      if (condominioId == null) {
        throw Exception('Nenhum condomínio selecionado.');
      }

      final grupos = <String>[];
      if (_sendToMoradores) grupos.add('moradores');
      if (_sendToTitulares) grupos.add('titulares');
      if (_sendToFuncionarios) grupos.add('funcionarios');
      if (_sendToPrestadores) grupos.add('prestadores');
      if (_sendToFornecedores) grupos.add('fornecedores');

      _selectedGroups.forEach((slug, selected) {
        if (selected) grupos.add(slug);
      });

      final pessoasIds = <int>[];
      if (_idsController.text.isNotEmpty) {
        pessoasIds.addAll(
          _idsController.text
              .split(',')
              .map((e) => int.tryParse(e.trim()))
              .whereType<int>(),
        );
      }

      final channels = <String>[];
      if (_channelPush) channels.add('push');
      if (_channelWhatsApp) channels.add('whatsapp');
      if (_channelEmail) channels.add('email');

      // Se for disparar agora e estiver vazio, avisar
      if (status != 'draft' && channels.isEmpty) {
        throw Exception('Selecione pelo menos um canal para disparar.');
      }

      JxLog.info('Chamando broadcastCampaign... Canais: $channels');
      await service.broadcastCampaign(
        id: _editingCampaignId, // Passar o ID se estiver editando
        condominioId: condominioId,
        title: _titleController.text,
        body: _bodyController.text,
        templateId: _selectedTemplateId,
        grupos: grupos,
        pessoasIds: pessoasIds,
        channels: channels,
        scheduledStart: _scheduledDate,
        scheduledEnd: _scheduledEndDate,
        frequency: _frequency,
        status: status,
      );
      JxLog.info('broadcastCampaign concluído com sucesso.');

      await _campaignCtrl.fetchData();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'draft' ? 'Rascunho salvo!' : 'Campanha processada!',
          ),
        ),
      );

      if (status != 'draft' && _scheduledDate == null) {
        _clearForm();
      }
    } catch (e) {
      JxLog.error('Erro ao salvar: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro: $e')));
      }
    } finally {
      setState(() => _isSending = false);
    }
  }

  Future<void> _sendNow() async {
    JxLog.info('Iniciando _sendNow (Disparar Agora)');
    if (!_formKey.currentState!.validate()) {
      JxLog.warning('Validação do formulário falhou no _sendNow');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha todos os campos obrigatórios.'),
        ),
      );
      return;
    }
    setState(() {
      _scheduledDate = DateTime.now();
    });
    await _save(status: 'scheduled');
  }

  Future<void> _scheduleSend() async {
    JxLog.info('Iniciando _scheduleSend (Agendar)');
    if (!_formKey.currentState!.validate()) {
      JxLog.warning('Validação do formulário falhou no _scheduleSend');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha todos os campos obrigatórios.'),
        ),
      );
      return;
    }
    if (_scheduledDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione uma data para o agendamento.')),
      );
      return;
    }
    await _save(status: 'scheduled');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // FIXED HEADER
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            border: Border(
              bottom: BorderSide(color: Colors.grey.withOpacity(0.2)),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: 4.0,
                  ), // Ajuste fino para alinhar com os ícones
                  child: Text(
                    _editingCampaignId == null
                        ? 'Novo Comunicado'
                        : 'Editando Comunicado',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _editingCampaignId == null
                          ? Colors.blue.shade900
                          : Colors.blue.shade700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildChannelToggle(
                    Icons.notifications_active_outlined,
                    'Push',
                    _channelPush,
                    (v) => setState(() => _channelPush = v),
                  ),
                  const SizedBox(width: 4),
                  _buildChannelToggle(
                    Icons.chat_outlined,
                    'WhatsApp',
                    _channelWhatsApp,
                    (v) => setState(() => _channelWhatsApp = v),
                  ),
                  const SizedBox(width: 4),
                  _buildChannelToggle(
                    Icons.email_outlined,
                    'E-mail',
                    _channelEmail,
                    (v) => setState(() => _channelEmail = v),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: VerticalDivider(
                      color: Colors.grey.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (_editingCampaignId != null)
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      tooltip: 'Novo (Limpar)',
                      onPressed: _clearForm,
                    ),
                  IconButton(
                    icon: const Icon(Icons.save_outlined),
                    tooltip: 'Salvar Rascunho',
                    onPressed: _isSending ? null : _saveDraft,
                  ),
                  IconButton(
                    icon: const Icon(Icons.event_available),
                    tooltip: 'AGENDAR ENVIO',
                    color: _scheduledDate == null ? Colors.grey : Colors.blue,
                    onPressed: (_isSending || _scheduledDate == null)
                        ? null
                        : _scheduleSend,
                  ),
                  IconButton(
                    icon: const Icon(Icons.send_rounded),
                    tooltip: 'DISPARAR AGORA',
                    color: Colors.green,
                    onPressed: _isSending ? null : _sendNow,
                  ),
                ],
              ),
            ],
          ),
        ),
        // SCROLLABLE FORM
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 1,
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedTemplateId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Template (Opcional)',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(
                              Icons.description_outlined,
                              size: 20,
                            ),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 12,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Manual'),
                            ),
                            ..._templates.map(
                              (t) => DropdownMenuItem(
                                value: t['id'],
                                child: Text(t['slug']),
                              ),
                            ),
                          ],
                          onChanged: _onTemplateChanged,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Título',
                            border: OutlineInputBorder(),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 12,
                            ),
                          ),
                          validator: (v) =>
                              v?.isEmpty ?? true ? 'Obrigatório' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bodyController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Mensagem',
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 12,
                      ),
                    ),
                    validator: (v) => v?.isEmpty ?? true ? 'Obrigatório' : null,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Card(
                          margin: EdgeInsets.zero,
                          elevation: 0,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.05),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: Colors.grey.withOpacity(0.2),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Destinatários',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withOpacity(0.6),
                                          ),
                                    ),
                                    if (_manualGroups.length > 5)
                                      SizedBox(
                                        width: 150,
                                        height: 30,
                                        child: TextField(
                                          onChanged: (v) => setState(
                                            () => _groupSearchQuery = v,
                                          ),
                                          decoration: InputDecoration(
                                            isDense: true,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                            hintText: 'Buscar grupos...',
                                            hintStyle: const TextStyle(
                                              fontSize: 12,
                                            ),
                                            prefixIcon: const Icon(
                                              Icons.search,
                                              size: 16,
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Grupos do Sistema',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Wrap(
                                  spacing: 0,
                                  runSpacing: -12,
                                  children: [
                                    _buildCheck(
                                      'Moradores',
                                      _sendToMoradores,
                                      (v) =>
                                          setState(() => _sendToMoradores = v),
                                    ),
                                    _buildCheck(
                                      'Titulares',
                                      _sendToTitulares,
                                      (v) =>
                                          setState(() => _sendToTitulares = v),
                                    ),
                                    _buildCheck(
                                      'Funcionários',
                                      _sendToFuncionarios,
                                      (v) => setState(
                                        () => _sendToFuncionarios = v,
                                      ),
                                    ),
                                    _buildCheck(
                                      'Prestadores',
                                      _sendToPrestadores,
                                      (v) => setState(
                                        () => _sendToPrestadores = v,
                                      ),
                                    ),
                                    _buildCheck(
                                      'Fornecedores',
                                      _sendToFornecedores,
                                      (v) => setState(
                                        () => _sendToFornecedores = v,
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 4.0),
                                  child: Divider(),
                                ),
                                Text(
                                  'Grupos Manuais',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 120,
                                  ),
                                  child: Scrollbar(
                                    controller: _manualGroupsScrollController,
                                    thumbVisibility: true,
                                    child: SingleChildScrollView(
                                      controller: _manualGroupsScrollController,
                                      child: Wrap(
                                        spacing: 0,
                                        runSpacing: -12,
                                        children: [
                                          ..._manualGroups
                                              .where(
                                                (g) => g['name']
                                                    .toString()
                                                    .toLowerCase()
                                                    .contains(
                                                      _groupSearchQuery
                                                          .toLowerCase(),
                                                    ),
                                              )
                                              .map(
                                                (g) => _buildCheck(
                                                  g['name'],
                                                  _selectedGroups[g['slug']] ??
                                                      false,
                                                  (v) => setState(
                                                    () =>
                                                        _selectedGroups[g['slug']] =
                                                            v,
                                                  ),
                                                ),
                                              ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Agendamento',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Container(
                          height: 48, // Fixa altura para alinhar com o dropdown
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade400),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_month,
                                size: 20,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _pickDateTime(true),
                                  child: Text(
                                    _scheduledDate == null
                                        ? 'Data Início'
                                        : 'De: ${_scheduledDate!.day}/${_scheduledDate!.month} ${_scheduledDate!.hour}:${_scheduledDate!.minute}',
                                    style: TextStyle(
                                      color: _scheduledDate == null
                                          ? Colors.grey.shade600
                                          : Colors.black,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.0,
                                ),
                                child: VerticalDivider(
                                  color: Colors.grey.shade300,
                                  width: 24,
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _pickDateTime(false),
                                  child: Text(
                                    _scheduledEndDate == null
                                        ? 'Até (opcional)'
                                        : 'Até: ${_scheduledEndDate!.day}/${_scheduledEndDate!.month} ${_scheduledEndDate!.hour}:${_scheduledEndDate!.minute}',
                                    style: TextStyle(
                                      color: _scheduledEndDate == null
                                          ? Colors.grey.shade600
                                          : Colors.black,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              if (_scheduledDate != null)
                                IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => setState(() {
                                    _scheduledDate = null;
                                    _scheduledEndDate = null;
                                    _frequency = 'once';
                                  }),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: DropdownButtonFormField<String>(
                          initialValue: _frequency,
                          decoration: const InputDecoration(
                            labelText: 'Repetir',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.repeat, size: 20),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 12,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'once', child: Text('Não')),
                            DropdownMenuItem(
                              value: 'daily',
                              child: Text('Diário'),
                            ),
                            DropdownMenuItem(
                              value: 'weekly',
                              child: Text('Semanal'),
                            ),
                            DropdownMenuItem(
                              value: 'monthly',
                              child: Text('Mensal'),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _frequency = v ?? 'once'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_isSending)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  const Divider(height: 48),
                  Text(
                    'Histórico de Campanhas',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  _buildCampaignList(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCampaignList() {
    return ListenableBuilder(
      listenable: _campaignCtrl,
      builder: (context, _) {
        if (_campaignCtrl.data.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text('Nenhuma campanha disparada ainda.'),
            ),
          );
        }

        return Column(
          children: _campaignCtrl.data.map((c) {
            final status = c['status'] ?? 'sent';
            final frequency = c['frequency'] ?? 'once';
            final isRecurrent = frequency != 'once';
            final isScheduled = status == 'scheduled';
            final isDraft = status == 'draft';
            final scheduledDate = c['scheduled_start'] != null
                ? DateTime.tryParse(c['scheduled_start'])
                : null;
            final lastSent = c['last_sent_at'] != null
                ? DateTime.tryParse(c['last_sent_at'])?.toLocal()
                : null;
            final createdAt = c['created_at'] != null
                ? DateTime.tryParse(c['created_at'])?.toLocal()
                : null;

            Color statusColor = Colors.green;
            IconData statusIcon = Icons.check_circle_outline;
            String statusLabel = '';

            // Prioridade total para o timestamp no badge
            final displayDate = lastSent ?? createdAt;
            if (displayDate != null) {
              statusLabel =
                  '${displayDate.day.toString().padLeft(2, '0')}/${displayDate.month.toString().padLeft(2, '0')} ${displayDate.hour.toString().padLeft(2, '0')}:${displayDate.minute.toString().padLeft(2, '0')}';
            }

            if (isScheduled) {
              statusColor = isRecurrent ? Colors.blue : Colors.orange;
              statusIcon = isRecurrent ? Icons.autorenew : Icons.timer_outlined;
              if (lastSent == null) {
                statusLabel = isRecurrent ? 'Recorrente' : 'Agendado';
              }
            } else if (isDraft) {
              statusColor = Colors.grey;
              statusIcon = Icons.edit_note;
              statusLabel = 'Rascunho';
            }

            if (statusLabel.isEmpty) statusLabel = 'Enviado';

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: _editingCampaignId == c['id'] ? 4 : 1,
              shape: _editingCampaignId == c['id']
                  ? RoundedRectangleBorder(
                      side: const BorderSide(color: Colors.blue, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    )
                  : null,
              child: ListTile(
                leading: Icon(statusIcon, color: statusColor),
                title: Row(
                  children: [
                    Expanded(child: Text(c['title'] ?? 'Sem título')),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor.withOpacity(0.5)),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c['body'] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (isScheduled && scheduledDate != null)
                      Text(
                        'Próximo envio: ${scheduledDate.day.toString().padLeft(2, '0')}/${scheduledDate.month.toString().padLeft(2, '0')}/${scheduledDate.year} ${scheduledDate.hour.toString().padLeft(2, '0')}:${scheduledDate.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                          fontSize: 11,
                        ),
                      ),
                    if (c['last_sent_at'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Text(
                          'Último envio: ${DateTime.tryParse(c['last_sent_at'])?.toLocal().toString().substring(0, 16)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.green.shade700,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    if (!isScheduled && !isDraft && c['last_sent_at'] == null)
                      Text(
                        'Criado em: ${c['created_at'] != null ? DateTime.tryParse(c['created_at'])?.toLocal().toString().substring(0, 16) : '-'}',
                        style: const TextStyle(fontSize: 10),
                      ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isDraft || isScheduled)
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () => _loadCampaignForEdit(c),
                      ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                        size: 20,
                      ),
                      onPressed: () => _deleteCampaign(c),
                    ),
                  ],
                ),
                onTap: () => _loadCampaignForEdit(c),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  void _loadCampaignForEdit(Map<String, dynamic> c) {
    setState(() {
      _editingCampaignId = c['id'];
      _titleController.text = c['title'] ?? '';
      _bodyController.text = c['body'] ?? '';
      _selectedTemplateId = c['template_id'];
      _frequency = c['frequency'] ?? 'once';
      _scheduledDate = c['scheduled_start'] != null
          ? DateTime.tryParse(c['scheduled_start'])
          : null;
      _scheduledEndDate = c['scheduled_end'] != null
          ? DateTime.tryParse(c['scheduled_end'])
          : null;

      final preferredChannels = (c['preferred_channels'] as List?)
          ?.cast<String>();
      if (preferredChannels == null || preferredChannels.isEmpty) {
        _channelPush = true;
        _channelWhatsApp = false;
        _channelEmail = false;
      } else {
        _channelPush = preferredChannels.contains('push');
        _channelWhatsApp = preferredChannels.contains('whatsapp');
        _channelEmail = preferredChannels.contains('email');
      }

      // Grupos
      final grupos = List<String>.from(c['grupos'] ?? []);
      _sendToMoradores = grupos.contains('moradores');
      _sendToTitulares = grupos.contains('titulares');
      _sendToFuncionarios = grupos.contains('funcionarios');
      _sendToPrestadores = grupos.contains('prestadores');
      _sendToFornecedores = grupos.contains('fornecedores');

      // Grupos Manuais
      for (var g in _manualGroups) {
        _selectedGroups[g['slug']] = grupos.contains(g['slug']);
      }

      // Pessoas IDs
      _idsController.text = (c['pessoas_ids'] as List?)?.join(', ') ?? '';
    });

    // Scroll para o topo
    Scrollable.ensureVisible(_formKey.currentContext!);
  }

  Future<void> _deleteCampaign(Map<String, dynamic> c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir Agendamento?'),
        content: const Text(
          'Esta ação cancelará o envio futuro desta campanha.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Não'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sim, Excluir'),
          ),
        ],
      ),
    );

    if (ok == true) {
      for (var key in c.keys) {
        _campaignCtrl[key] = c[key];
      }
      await _campaignCtrl.deleteRecord();
      _campaignCtrl.fetchData();
    }
  }

  Widget _buildChannelToggle(
    IconData icon,
    String tooltip,
    bool active,
    Function(bool) onChanged,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: active ? Colors.blue.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: active ? Colors.blue.withOpacity(0.5) : Colors.transparent,
          width: 1,
        ),
      ),
      child: IconButton(
        icon: Icon(icon, size: 20),
        color: active ? Colors.blue : Colors.grey,
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
        onPressed: () => onChanged(!active),
      ),
    );
  }

  Widget _buildCheck(String label, bool value, Function(bool) onChanged) {
    return SizedBox(
      width: 140, // Largura fixa para manter colunas alinhadas em Wrap
      child: CheckboxListTile(
        title: Text(label, style: const TextStyle(fontSize: 12)),
        value: value,
        onChanged: (v) => onChanged(v ?? false),
        contentPadding: EdgeInsets.zero,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  Future<void> _pickDateTime(bool isStart) async {
    final initialDate = isStart
        ? (DateTime.now())
        : (_scheduledDate ?? DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialDate),
      );
      if (time != null) {
        setState(() {
          final newDate = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
          if (isStart) {
            _scheduledDate = newDate;
          } else {
            _scheduledEndDate = newDate;
          }
        });
      }
    }
  }
}
