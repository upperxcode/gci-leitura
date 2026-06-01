import 'package:flutter/material.dart';
import 'package:gci/core/components/ocr_camera_view.dart';
import 'package:gci/core/utils/app_constants.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci/modules/cadastros/data/lotes/lote_responsavel_model.dart';
import 'package:gci_common/models/lote_model.dart';
import 'package:gci_common/models/leitura_model.dart';
import 'package:gci_common/services/profile_service.dart';
import 'package:jxlog/jx_log.dart';
import 'package:jxwidgets/jxwidgets.dart';
import 'package:gci/core/components/jx_text_style.dart';
import 'package:get_it/get_it.dart';
import 'package:gci/core/controllers/theme_controller.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:gci/core/services/storage_service.dart';
import 'package:path_provider/path_provider.dart' as path_provider;

import 'package:gci/core/components/database_manager.dart';
import 'package:gci/core/models/sync_status_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class LeituraPage extends StatefulWidget {
  const LeituraPage({super.key});

  @override
  State<LeituraPage> createState() => _LeituraPageState();
}

class _LeituraPageState extends State<LeituraPage>
    with SingleTickerProviderStateMixin {
  // Main Controllers
  final GenericController<LeituraModel> _leituraController =
      GetIt.I<GenericController<LeituraModel>>();
  // Fallback Controller
  final GenericController<LoteModel> _lotesRawController =
      GetIt.I<GenericController<LoteModel>>();

  final profile = GetIt.instance.get<ProfileService>();

  // Navigation Controller & State
  final GenericController<LoteResponsavelModel> _lotesNavController =
      GenericController<LoteResponsavelModel>(
        LoteResponsavelModel(),
        (f) => LoteResponsavelModel(),
      );

  // Data
  List<Map<String, dynamic>> _lotesList = [];
  int _currentLoteIndex = 0;
  bool _isLoadingLotes = false;

  // Active Context
  Map<String, dynamic>? _activeCondominio;

  final _formKey = GlobalKey<FormState>();
  final _leituraAtualController = TextEditingController();

  final Set<String> _selectedTipo = {'agua'};
  String _statusMessage = '';

  // Map to store 'slug' -> id (e.g. 'agua' -> 1)
  Map<String, int> _tiposMap = {};
  Map<String, dynamic>? _condominioConfig;

  // Temporary file for upload
  File? _tempImageFile;

  // Sync status
  // _lastSyncTime and _isDataStale removed in favor of SyncStatusModel
  bool _isOnline = false;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  late AnimationController _menuController;
  final double _menuDragHeight = 300.0; // Altura estimada de arraste para abrir

  @override
  void initState() {
    super.initState();
    _fetchTipos();
    // Carrega status inicial do model
    SyncStatusModel().loadStatus();
    _initConnectivity();

    // Rebuild UI on text change to enable/disable Save button
    _leituraAtualController.addListener(() {
      setState(() {});
    });

    _menuController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: 0.0, // Começa fechado
    );
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _leituraAtualController.dispose();
    _menuController.dispose();
    super.dispose();
  }

  Future<void> _initConnectivity() async {
    // Check initial status
    final result = await Connectivity().checkConnectivity();
    _updateConnectionStatus(result);

    // Listen for changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      _updateConnectionStatus,
    );
  }

  void _updateConnectionStatus(List<ConnectivityResult> result) {
    // result é uma lista (nova API do connectivity_plus)
    // Se contains none, ou is empty -> offline
    // Se contém wifi, mobile, ethernet -> online
    final isConnected =
        result.isNotEmpty && !result.contains(ConnectivityResult.none);

    if (mounted && isConnected != _isOnline) {
      setState(() {
        _isOnline = isConnected;
      });
      JxLog.info(
        'Conectividade alterada: ${isConnected ? "ONLINE" : "OFFLINE"} ($result)',
      );
    }
  }

  // _loadSyncStatus removido (usando SyncStatusModel)

  // ... Logic Methods ...

  // ... (existing methods skipped for brevity in replacement if possible, but replace_block needs context)
  // I will target the initState area to insert the field, and _openCamera separately or together if close.
  // _openCamera is far down. I will do 2 chunks.

  // --- Logic Methods ---

  void _cycleColor() {
    final controller = GetIt.I<ThemeController>();
    final current = controller.scheme;
    final values = JxThemeScheme.values;
    final nextIndex = (values.indexOf(current) + 1) % values.length;
    controller.setScheme(values[nextIndex]);
  }

  Future<void> _fetchTipos() async {
    try {
      final response = await _leituraController.client
          .from('tipo_leitura')
          .select('id, nome');

      JxLog.info('Raw tipos response: $response');

      final Map<String, int> mapping = {};
      for (var row in response) {
        final id = row['id'] as int;
        String key = row['nome']?.toString().toLowerCase() ?? '';

        key = key
            .replaceAll(RegExp(r'[áàâã]'), 'a')
            .replaceAll(RegExp(r'[éèê]'), 'e')
            .replaceAll(RegExp(r'[íì]'), 'i')
            .replaceAll(RegExp(r'[óòôõ]'), 'o')
            .replaceAll(RegExp(r'[úù]'), 'u');

        if (key.isNotEmpty) {
          mapping[key] = id;
        }
      }

      // FALLBACK SEGURO
      if (!mapping.containsKey('agua')) mapping['agua'] = 1;
      if (!mapping.containsKey('gas')) mapping['gas'] = 2;
      if (!mapping.containsKey('energia')) mapping['energia'] = 3;

      if (mounted) {
        setState(() {
          _tiposMap = mapping;
        });
        JxLog.info('Tipos Final Map: $_tiposMap');
      }
    } catch (e) {
      JxLog.error('Erro ao buscar tipos de leitura: $e');
      if (mounted) {
        setState(() {
          _tiposMap = {'agua': 1, 'gas': 2, 'energia': 3};
        });
      }
    }
  }

  Future<void> _fetchConfig(int condominioId) async {
    try {
      final response = await _leituraController.client
          .from('condominio_configs')
          .select()
          .eq('condominio_id', condominioId)
          .maybeSingle();

      if (mounted) {
        setState(() {
          _condominioConfig = response;
        });
        JxLog.info('Config carregada: $_condominioConfig');
      }
    } catch (e) {
      JxLog.error('Erro ao buscar config condomínio: $e');
    }
  }

  Future<void> _fetchLotesForCondominio(int condominioId) async {
    JxLog.info(
      '🔍 [LOTES] Buscando lotes para condomínio ID: $condominioId (${condominioId.runtimeType})',
    );
    _fetchConfig(condominioId);

    setState(() => _isLoadingLotes = true);
    try {
      // 1. Try fetching from VIEW
      _lotesNavController.orderBy = 'quadra, numero_lote';
      _lotesNavController.setSqlFilter([
        FilterExpress(
          fieldName: 'condominio_id',
          operator: FilterOperator.equal,
          value: condominioId,
        ),
      ]);

      JxLog.info('🔍 [LOTES] Buscando na VIEW (lotes_nav_view)...');
      await _lotesNavController.fetchData();
      var fetchedData = _lotesNavController.data.map((lote) {
        return {
          'lote_id': lote['id'],
          'condominio_id': lote['condominio_id'],
          'quadra': lote['quadra'],
          'numero_lote': lote['numero_lote'],
          'nome_responsavel': lote['nome_responsavel'] ?? 'N/D',
          'display_text': lote['display_text'] ?? 'Q:${lote['quadra']} L:${lote['numero_lote']}',
        };
      }).toList();
      JxLog.info('🔍 [LOTES] View retornou ${fetchedData.length} lotes');

      // 2. Fallback to RAW TABLE if View is empty
      if (fetchedData.isEmpty) {
        JxLog.warn(
          "🔍 [LOTES] View retornou vazio. Tentando tabela 'lotes' direta...",
        );
        _lotesRawController.orderBy = 'quadra, numero_lote';
        _lotesRawController.setSqlFilter([
          FilterExpress(
            fieldName: 'condominio_id',
            operator: FilterOperator.equal,
            value: condominioId,
          ),
        ]);

        JxLog.info('🔍 [LOTES] Buscando na tabela raw "lotes"...');
        await _lotesRawController.fetchData();
        JxLog.info(
          '🔍 [LOTES] Tabela raw retornou ${_lotesRawController.data.length} lotes',
        );

        if (_lotesRawController.data.isNotEmpty) {
          fetchedData = _lotesRawController.data.map((lote) {
            final q = lote['quadra'];
            final n = lote['numero_lote'];
            return {
              'lote_id': lote['id'],
              'condominio_id': lote['condominio_id'],
              'quadra': q,
              'numero_lote': n,
              'nome_responsavel': 'N/D (Raw)',
              'display_text': 'Q:$q L:$n',
            };
          }).toList();
        }
      }

      // Busca quais lotes já possuem leitura este mês para iniciar no primeiro pendente
      int firstPendingIndex = 0;
      try {
        final now = DateTime.now();
        final tipoSlug = _selectedTipo.first;
        final tipoId = _tiposMap[tipoSlug] ?? 0;

        if (tipoId > 0 && fetchedData.isNotEmpty) {
          final res = await _leituraController.client
              .from('leituras')
              .select('lote_id')
              .eq('condominio_id', condominioId)
              .eq('tipo_leitura_id', tipoId)
              .eq('mes', now.month)
              .eq('ano', now.year)
              .not('atual', 'is', null);

          final readLoteIds = res.map((r) => r['lote_id']).toSet();

          for (int i = 0; i < fetchedData.length; i++) {
            if (!readLoteIds.contains(fetchedData[i]['lote_id'])) {
              firstPendingIndex = i;
              break;
            }
          }
        }
      } catch (e) {
        JxLog.error('Erro ao buscar lotes já lidos: $e');
      }

      setState(() {
        _lotesList = fetchedData;
        if (_lotesList.isNotEmpty) {
          _currentLoteIndex = firstPendingIndex;
          _updateLeituraTarget();
        } else {
          _currentLoteIndex = -1;
          _leituraController['lote_id'] = null;
        }
      });
    } catch (e) {
      JxLog.error('Erro ao buscar lotes: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao carregar lotes: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingLotes = false);
      }
    }
  }

  Future<void> _saveLeitura() async {
    if (_activeCondominio == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Selecione um condomínio.')));
      return;
    }
    if (_lotesList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não há lotes disponíveis.')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    // VALIDACAO DINAMICA DE FOTO
    final tipoSlug = _selectedTipo.first;
    bool isPhotoRequired = false;

    if (_condominioConfig != null) {
      final key = 'req_foto_leitura_$tipoSlug';
      if (_condominioConfig!.containsKey(key)) {
        isPhotoRequired = _condominioConfig![key] == true;
      }
    }

    if (isPhotoRequired) {
      final fotoVal = _leituraController['foto']?.toString();
      if (fotoVal == null || fotoVal.isEmpty) {
        setState(() {
          _statusMessage = 'Foto é obrigatória para leituras de $tipoSlug.';
        });
        return;
      }
    }

    setState(() {
      _statusMessage = 'Processando...';
    });

    try {
      final now = DateTime.now();
      final tipoId = _tiposMap[tipoSlug];

      if (tipoId == null) {
        setState(() => _statusMessage = 'Erro: Tipo $tipoSlug não encontrado');
        return;
      }

      // 1. Upload Foto (se houver nova)
      String? fotoUrl = _leituraController['foto']?.toString();

      if (_tempImageFile != null) {
        setState(() => _statusMessage = 'Enviando foto...');
        try {
          final storage = SupabaseStorageService();

          // Compress
          final tmpDir = await path_provider.getTemporaryDirectory();
          final targetPath =
              '${tmpDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';

          final compressedFile = await FlutterImageCompress.compressAndGetFile(
            _tempImageFile!.path,
            targetPath,
            quality: 60,
            minWidth: 1000,
            minHeight: 1000,
          );

          if (compressedFile != null) {
            // Salvar cópia local persistente de forma estruturada para o dataset de ML
            try {
              final appDir = await path_provider.getApplicationDocumentsDirectory();
              final loteMap = _lotesList[_currentLoteIndex];
              final quadra = loteMap['quadra']?.toString() ?? 'unknown_quadra';
              final numeroLote = loteMap['numero_lote']?.toString() ?? 'unknown_lote';
              final sanitizedQuadra = _sanitizePathSegment(quadra);
              final sanitizedLote = _sanitizePathSegment(numeroLote);
              final mesStr = now.month.toString().padLeft(2, '0');

              final localPath =
                  '${appDir.path}/leituras/${now.year}/${_activeCondominio!["id"]}/$sanitizedQuadra/$sanitizedLote/${mesStr}_foto.jpg';
              final localFile = File(localPath);
              await localFile.parent.create(recursive: true);
              await File(compressedFile.path).copy(localPath);
              JxLog.info('Foto salva localmente em: $localPath');
            } catch (e) {
              JxLog.error('Erro ao salvar cópia local da foto: $e');
            }

            final fileName =
                '${_activeCondominio!["id"]}/${now.year}/${now.month}/${_leituraController["lote_id"]}_${now.millisecondsSinceEpoch}.jpg';
            final uploadedUrl = await storage.uploadFile(
              File(compressedFile.path),
              fileName,
            );
            if (uploadedUrl != null) {
              fotoUrl = uploadedUrl;
            }
          }
        } catch (e) {
          JxLog.error('Erro no upload: $e');
          setState(() => _statusMessage = 'Erro ao enviar foto: $e');
          return; // Aborta salvar se falhar upload (opcional, mas seguro)
        }
      }


      _leituraController['foto'] = fotoUrl; // Save URL
      _leituraController['atual'] = int.tryParse(_leituraAtualController.text);
      _leituraController['mes'] = now.month;
      _leituraController['ano'] = now.year;
      _leituraController['tipo_leitura_id'] = tipoId;
      final ocrValue = _leituraController['ocr']?.toString();
      final atualText = _leituraAtualController.text.trim();
      _leituraController['editado'] = (ocrValue == null || ocrValue.isEmpty || ocrValue != atualText);

      if (_leituraController['lote_id'] == null) {
        setState(() => _statusMessage = 'Erro: Lote invalido');
        return;
      }

      setState(() => _statusMessage = 'Salvando dados...');
      final success = await _leituraController.saveRecord();
      if (!mounted) return;

      if (success == true) {
        setState(() {
          _statusMessage = 'Leitura Salva com Sucesso!';
        });

        // AUTO-NAV: Delay para feedback visual antes de trocar
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _navNext();
        });
      } else {
        setState(() {
          _statusMessage = 'Erro ao salvar leitura. Verifique os avisos.';
        });
      }
    } catch (e) {
      JxLog.error("Erro interno ao salvar: $e");
      setState(() {
        _statusMessage = 'Erro: $e';
      });
    }
  }

  void _updateLeituraTarget() {
    if (_lotesList.isNotEmpty &&
        _currentLoteIndex >= 0 &&
        _currentLoteIndex < _lotesList.length) {
      final loteMap = _lotesList[_currentLoteIndex];
      // Update controller data for saving
      final dynamic idVal = loteMap['lote_id'];

      _leituraController['lote_id'] = idVal;
      _leituraController['condominio_id'] = loteMap['condominio_id'];

      // Clear previous reading value for new lote
      _leituraAtualController.clear();
      _leituraController['id'] = null; // Garante que seja insert se não achar nada
      _leituraController['ocr'] = null; // Limpa OCR anterior
      _leituraController['atual'] = null; // Limpa o valor de leitura atual
      _leituraController['foto'] = null; // Limpa a foto anterior
      _leituraController['anterior'] = null; // Limpa a leitura anterior
      setState(() {
        _statusMessage = '';
      });

      // Fetch readings (current and previous)
      _fetchReadingsData(idVal);
    }
  }

  Future<void> _fetchReadingsData(dynamic loteId) async {
    if (loteId == null) return;
    _leituraController['anterior'] = null;

    try {
      final tipoSlug = _selectedTipo.first;
      final tipoId = _tiposMap[tipoSlug] ?? 0;

      if (tipoId == 0) {
        JxLog.warn('Tipo de leitura não mapeado: $tipoSlug');
        _leituraController['anterior'] = 0;
        return;
      }

      final now = DateTime.now();

      // 1. Tenta buscar LEITURA ATUAL (deste mês/ano)
      final currentResp = await _leituraController.client
          .from('leituras')
          .select()
          .eq('lote_id', loteId)
          .eq('tipo_leitura_id', tipoId)
          .eq('mes', now.month)
          .eq('ano', now.year)
          .maybeSingle();

      if (currentResp != null) {
        // Encontrou leitura ja feita -> Carrega para edição/visualização
        if (mounted) {
          currentResp.forEach((k, v) => _leituraController[k] = v);
          _leituraAtualController.text = currentResp['atual']?.toString() ?? '';

          // Garante datas e ID setados para UPDATE
          _leituraController['mes'] = now.month;
          _leituraController['ano'] = now.year;

          setState(() {
            _statusMessage = 'Atenção: Esta unidade já possui leitura para este período. Ao salvar, a anterior será sobrescrita.';
          });
          JxLog.info('Leitura existente carregada (ID: ${currentResp['id']})');
        }
      }

      // 2. Busca LEITURA ANTERIOR (para exibição)
      // Buscamos a última criada antes da "atual" (ou antes de agora)
      final prevResp = await _leituraController.client
          .from('leituras')
          .select('atual, created_at')
          .eq('lote_id', loteId)
          .eq('tipo_leitura_id', tipoId)
          .lt(
            'created_at',
            currentResp != null
                ? currentResp['created_at']
                : now.toIso8601String(),
          )
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      int anterior = 0;
      if (prevResp != null && prevResp['atual'] != null) {
        anterior = prevResp['atual'] as int;
      } else if (currentResp != null && currentResp['anterior'] != null) {
        // Fallback: se não achou no banco, tenta usar o valor salvo no registro atual
        anterior = currentResp['anterior'] as int;
      }

      if (mounted) {
        _leituraController['anterior'] = anterior;
        // Se for novo registro (currentResp null), força editado = false
        if (currentResp == null) {
          _leituraController['editado'] = false;
        }
      }
    } catch (e) {
      JxLog.error('Erro ao buscar leituras: $e');
      if (mounted) {
        _leituraController['anterior'] = 0;
      }
    }
  }

  void _navNext() {
    if (_lotesList.isEmpty) return;
    if (_currentLoteIndex < _lotesList.length - 1) {
      setState(() {
        _currentLoteIndex++;
        _updateLeituraTarget();
      });
    }
  }

  void _navFirst() {
    if (_lotesList.isEmpty) return;
    if (_currentLoteIndex > 0) {
      setState(() {
        _currentLoteIndex = 0;
        _updateLeituraTarget();
      });
    }
  }

  void _navPrev() {
    if (_lotesList.isEmpty) return;
    if (_currentLoteIndex > 0) {
      setState(() {
        _currentLoteIndex--;
        _updateLeituraTarget();
      });
    }
  }

  Future<void> _navNextPending() async {
    if (_lotesList.isEmpty) return;

    setState(() => _statusMessage = 'Busca: Procurando pendente...');

    try {
      final now = DateTime.now();
      final tipoSlug = _selectedTipo.first;
      final tipoId = _tiposMap[tipoSlug] ?? 0;

      // 1. Coleta IDs dos próximos lotes para verificar
      // Limitamos a busca para não travar se tiver milhares, mas buscamos próx 50 por exemplo
      // Ou buscamos todos se a lista não for gigante (geralmente condomínio < 500 lotes)
      final candidateLotes = _lotesList.sublist(_currentLoteIndex + 1);

      if (candidateLotes.isEmpty) {
        setState(() => _statusMessage = 'Você está no último lote.');
        return;
      }

      final candidateIds = candidateLotes.map((l) => l['lote_id']).toList();

      // 2. Busca QUAIS destes já têm leitura este mês
      // Usamos .filter() para buscar em lote
      // Formata a lista para o padrão do filtro 'in' do Supabase: (val1,val2,val3)
      final idsFilters = '(${candidateIds.join(',')})';

      final res = await _leituraController.client
          .from('leituras')
          .select('lote_id, atual')
          .filter('lote_id', 'in', idsFilters)
          .eq('tipo_leitura_id', tipoId)
          .eq('mes', now.month)
          .eq('ano', now.year);

      // Cria um mapa/set dos lotes que JÁ TÊM leitura (e atual > 0)
      final lotesComLeitura = <dynamic>{};
      for (var r in res) {
        final val = r['atual'] as int?;
        if (val != null && val > 0) {
          lotesComLeitura.add(r['lote_id']);
        }
      }

      // 3. Encontra o PRIMEIRO candidato que NÃO está no set de leiturados
      int? foundIndex;
      for (int i = 0; i < candidateLotes.length; i++) {
        final id = candidateLotes[i]['lote_id'];
        if (!lotesComLeitura.contains(id)) {
          // Bingo! Este não tem leitura registrada > 0
          // O índice real é: _currentLoteIndex + 1 + i
          foundIndex = _currentLoteIndex + 1 + i;
          break;
        }
      }

      if (foundIndex != null) {
        if (mounted) {
          setState(() {
            _currentLoteIndex = foundIndex!;
            _updateLeituraTarget();
            _statusMessage = ''; // Limpa msg de busca
          });
        }
      } else {
        if (mounted) {
          setState(
            () =>
                _statusMessage = 'Nenhuma leitura pendente encontrada adiante.',
          );
        }
      }
    } catch (e) {
      JxLog.error('Erro na busca de pendentes: $e');
      if (mounted) {
        setState(() => _statusMessage = 'Erro ao buscar pendentes.');
      }
    }
  }

  Future<List<Map<String, dynamic>>> _fetchCondominios(
    FilterExpress filter,
  ) async {
    final userId = profile.id;
    try {
      // 1. Buscar IDs de condomínios autorizados (100% LOCAL - filtragem manual)
      final dbManager = DatabaseManager();
      final allUserAccess = await dbManager.query('usuario_condominio');

      // Filtrar pelo userId manualmente
      final userAccessList = allUserAccess.where((row) {
        return row['usuario_id']?.toString() == userId?.toString();
      }).toList();

      if (userAccessList.isEmpty) {
        JxLog.warn(
          '⚠️ [DROPDOWN] Nenhum acesso encontrado em usuario_condominio',
        );
        return [];
      }

      // Extrair IDs dos condomínios autorizados (como strings UUID)
      final allowedIds = userAccessList
          .map((e) => e['condominio_id']?.toString())
          .where((id) => id != null)
          .cast<String>()
          .toList();

      // 2. Buscar TODOS os condomínios do banco local
      final allCondominios = await dbManager.query('condominios');

      // 3. Filtrar por IDs autorizados
      var filteredCondos = allCondominios.where((condo) {
        final condoId = condo['id']?.toString();
        return allowedIds.contains(condoId);
      }).toList();

      // 4. Aplicar filtro de texto (se houver)
      final filterValue = filter.value?.toString().trim() ?? '';
      if (filterValue.isNotEmpty) {
        final lowerFilter = filterValue.toLowerCase();
        filteredCondos = filteredCondos.where((condo) {
          final nome = (condo['nome'] ?? '').toString().toLowerCase();
          return nome.contains(lowerFilter);
        }).toList();
      }

      return filteredCondos;
    } catch (e, stack) {
      JxLog.error('❌ [DROPDOWN] Erro ao buscar condomínios: $e\n$stack');
      return [];
    }
  }

  Future<void> _openCamera() async {
    final result = await showModalBottomSheet<dynamic>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.9,
        child: const OcrCameraView(),
      ),
    );

    if (result != null && result is Map) {
      final text = result['text'] as String?;
      final path = result['imagePath'] as String?;

      if (text != null) {
        setState(() {
          _leituraAtualController.text = text;
          _leituraController['ocr'] = text;
          if (path != null) {
            _tempImageFile = File(path);
          }
        });
        JxLog.info("Leitura OCR recebida: $text | Imagem: $path");
      }
    }
  }

  String _sanitizePathSegment(String input) {
    return input
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]'), '_')
        .trim();
  }



  // --- UI ---

  // _showProfileMenu REMOVIDO EM FAVOR DO STACK INTERATIVO

  Widget _buildStatusIndicator() {
    final model = SyncStatusModel();
    // Define cor com base no status (exemplo simples, pode refinar com _isOnline real)
    final isOnline = _isOnline; // Já existe no state
    // Se _isDataStale for true, indica que precisa sincronizar (pode ser vermelho ou laranja)
    final isStale = model.isDataStale;

    Color statusColor;
    if (!isOnline) {
      statusColor = Colors.red; // Offline
    } else if (isStale) {
      statusColor = Colors.orange; // Online mas desatualizado
    } else {
      statusColor = Colors.green; // Tudo ok
    }

    String timeText = '--:--';
    if (model.lastSyncTime != null) {
      timeText =
          '${model.lastSyncTime!.hour.toString().padLeft(2, '0')}:${model.lastSyncTime!.minute.toString().padLeft(2, '0')}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 10, color: statusColor),
          const SizedBox(width: 6),
          Text(
            timeText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    // Delta positivo = descendo (abrindo) | Delta negativo = subindo (fechando)
    // Normaliza pelo menuDragHeight
    double delta = details.primaryDelta! / _menuDragHeight;
    _menuController.value += delta;
  }

  void _handleDragEnd(DragEndDetails details) {
    // Se velocidade rápida, decide baseado nela
    if (details.primaryVelocity! > 300) {
      _menuController.forward(); // Abre
    } else if (details.primaryVelocity! < -300) {
      _menuController.reverse(); // Fecha
    } else {
      // Se parou, snap para o mais próximo (> 0.5 abre)
      if (_menuController.value > 0.5) {
        _menuController.forward();
      } else {
        _menuController.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Validação para habilitar o botão Salvar
    final currentText = _leituraAtualController.text.trim();
    final currentVal = int.tryParse(currentText);
    final existingVal = _leituraController['atual'] as int?;
    final canSave =
        currentVal != null &&
        (existingVal == null || currentVal != existingVal);

    final scaffoldBody = Scaffold(
      appBar: AppBar(
        // AppBar standard code...
        title: const Text('Leitura'),
        centerTitle: false,
        actions: [
          ListenableBuilder(
            listenable: SyncStatusModel(),
            builder: (context, child) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(child: _buildStatusIndicator()),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () async {
                      final success = await DatabaseManager().fullSync();
                      if (success) {
                        // Não precisa recarregar manual, o model notifica
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Sincronização completa!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                    },
                    icon: Icon(
                      Icons.sync,
                      color: SyncStatusModel().isDataStale
                          ? Colors.orange
                          : null,
                    ),
                    tooltip: 'Sincronizar',
                  ),
                ],
              );
            },
          ),
          IconButton(
            onPressed: _cycleColor,
            icon: const Icon(Icons.palette_outlined),
            tooltip: 'Trocar Cor',
          ),
          IconButton(
            onPressed: () {
              GetIt.I<ThemeController>().toggleThemeMode();
            },
            icon: const Icon(Icons.brightness_medium_outlined),
            tooltip: 'Trocar Tema',
          ),
          const SizedBox(width: 8),
        ],
      ),
      // Drawer removido propositalmente para simplificar UI
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Segmented Button
              Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: 'agua',
                        label: Text('Água'),
                        icon: Icon(Icons.water_drop),
                      ),
                      ButtonSegment<String>(
                        value: 'gas',
                        label: Text('Gás'),
                        icon: Icon(Icons.gas_meter),
                        enabled: false,
                      ),
                      ButtonSegment<String>(
                        value: 'energia',
                        label: Text('Energia'),
                        icon: Icon(Icons.electric_bolt),
                        enabled: false,
                      ),
                    ],
                    selected: _selectedTipo,
                    onSelectionChanged: (Set<String> newSelection) {
                      setState(() {
                        _selectedTipo.clear();
                        _selectedTipo.addAll(newSelection);
                      });
                      _updateLeituraTarget();
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Header & Navigation
              _buildCondominioHeader(),
              const SizedBox(height: 16),
              _buildUnitNavigation(),
              const SizedBox(height: 24),

              // Form
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Display Previous Reading
                      ListenableBuilder(
                        listenable: _leituraController,
                        builder: (ctx, _) {
                          final ant =
                              _leituraController['anterior']?.toString() ??
                              '...';
                          return Text(
                            'Leitura Anterior: $ant',
                            style: JxTextStyle.get(
                              context,
                              size: 14,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Leitura Atual',
                        style: JxTextStyle.get(context, size: 18, isBold: true),
                      ),
                      const SizedBox(height: 8),
                      JxTextFormField(
                        label: 'Leitura Atual',
                        controller: _leituraAtualController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        hint: '0000',
                        textAlign: TextAlign.center,
                        validator: (value) =>
                            value?.isEmpty ?? true ? 'Informe a leitura' : null,
                      ),
                      const SizedBox(height: 16),
                      JxElevatedButton.icon(
                        onPressed: _activeCondominio != null
                            ? _openCamera
                            : null,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Ler com Câmera (OCR)'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_statusMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Text(
                    _statusMessage,
                    style: JxTextStyle.get(
                      context,
                      color: _statusMessage.contains('Sucesso')
                          ? Colors.green
                          : Colors.red,
                      isBold: true,
                    ),

                    textAlign: TextAlign.center,
                  ),
                ),
              JxElevatedButton(
                onPressed: canSave ? _saveLeitura : null,
                buttonType: canSave
                    ? JxButtonType.primary
                    : JxButtonType.secondary,
                child: Text(
                  'SALVAR LEITURA',
                  style: JxTextStyle.get(context, size: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Stack(
      children: [
        // CAMADA INFERIOR (App / Scaffold)
        GestureDetector(
          onVerticalDragUpdate: _handleDragUpdate,
          onVerticalDragEnd: _handleDragEnd,
          child: scaffoldBody,
        ),

        // CAMADA SUPERIOR (Menu Deslizante)
        AnimatedBuilder(
          animation: _menuController,
          builder: (context, child) {
            return IgnorePointer(
              ignoring: _menuController.value == 0,
              child: Stack(
                children: [
                  // SCRIM
                  if (_menuController.value > 0)
                    GestureDetector(
                      onTap: () => _menuController.reverse(),
                      onVerticalDragUpdate: _handleDragUpdate,
                      onVerticalDragEnd: _handleDragEnd,
                      child: Container(
                        color: Colors.black54.withValues(
                          alpha: 0.5 * _menuController.value,
                        ),
                      ),
                    ),
                  // MENU
                  SlideTransition(
                    position:
                        Tween<Offset>(
                          begin: const Offset(0, -1),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: _menuController,
                            curve: Curves.easeOut,
                          ),
                        ),
                    child: _buildInteractiveMenuContent(),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCondominioHeader() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CONDOMÍNIO',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(
              height: 48,
              child: JxDbComboBox<Map<String, dynamic>>(
                selectedItem: _activeCondominio,
                searchField: 'nome',
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
                style: JxComboBoxStyle(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                itemAsString: (item) => item['nome']?.toString() ?? '',
                asyncItems: _fetchCondominios,
                onChanged: (selected) {
                  if (selected != null && selected.isNotEmpty) {
                    setState(() {
                      _activeCondominio = selected;
                      _leituraController['condominio_id'] = selected['id'];
                    });
                    if (selected['id'] != null) {
                      _fetchLotesForCondominio(selected['id'] as int);
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnitNavigation() {
    if (_activeCondominio == null) {
      return const SizedBox.shrink();
    }

    if (_isLoadingLotes) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_lotesList.isEmpty) {
      JxLog.error("Nenhum lote encontrado.");
      return const Center(child: Text('Nenhum lote encontrado.'));
    }

    final currentLoteMap = _lotesList[_currentLoteIndex];
    final displayText =
        currentLoteMap['display_text']?.toString() ?? 'Sem info';

    return Card(
      elevation: 4,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton.filledTonal(
              onPressed: _currentLoteIndex > 0 ? _navFirst : null,
              icon: const Icon(Icons.first_page),
              tooltip: 'Primeiro Lote',
            ),
            IconButton.filledTonal(
              onPressed: _currentLoteIndex > 0 ? _navPrev : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    displayText,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              onPressed: _currentLoteIndex < _lotesList.length - 1
                  ? _navNext
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton.filledTonal(
              onPressed: _currentLoteIndex < _lotesList.length - 1
                  ? _navNextPending
                  : null,
              icon: const Icon(Icons.skip_next),
              tooltip: 'Próxima Pendente',
            ),
          ],
        ),
      ),
    );
  }

  // Conteúdo do Menu (Refatorado de _showProfileMenu)
  Widget _buildInteractiveMenuContent() {
    return GestureDetector(
      onVerticalDragUpdate: _handleDragUpdate,
      onVerticalDragEnd: _handleDragEnd,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: 8,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
        child: SafeArea(
          bottom: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle visual
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).disabledColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Text(
                      profile.id?.substring(0, 1).toUpperCase() ?? 'U',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  title: const Text('Usuário Logado'),
                  subtitle: Text(profile.nome ?? 'Desconhecido'),
                ),

                // MAPA INTEGRADO
                Container(
                  height: 250,
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.withAlpha(50)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: FlutterMap(
                    options: const MapOptions(
                      initialCenter: LatLng(-23.5505, -46.6333), // SP Mock
                      initialZoom: 15.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.johnxcode.gci',
                      ),
                      const MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(-23.5505, -46.6333),
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: [
                              LatLng(-23.5505, -46.6333),
                              LatLng(-23.5515, -46.6343),
                              LatLng(-23.5525, -46.6323),
                              LatLng(-23.5535, -46.6353),
                            ],
                            strokeWidth: 4.0,
                            color: Colors.blueAccent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const Divider(),
                ListTile(
                  leading: Icon(
                    Icons.logout,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    'Sair',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  onTap: () async {
                    _menuController.reverse(); // Fecha
                    await Supabase.instance.client.auth.signOut();
                    if (mounted) {
                      Navigator.of(context).pushReplacementNamed('/login');
                    }
                  },
                ),

                // DISCRETE ROUTE MANAGEMENT (Admin/Gerente only)
                if (profile.hasRole('admin') || profile.hasRole('gerente'))
                  ListTile(
                    leading: const Icon(
                      Icons.settings_input_antenna,
                      color: Colors.grey,
                    ),
                    title: const Text(
                      'Gerenciar Rotas',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    dense: true,
                    onTap: () {
                      _menuController.reverse();
                      Navigator.of(context).pushNamed(rotasManagementRoute);
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
