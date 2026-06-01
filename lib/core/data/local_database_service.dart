import 'dart:async';
import 'package:gci/core/components/jx_table.dart';
import 'package:gci_common/models/condominio_model.dart';
import 'package:gci/modules/cadastros/data/pessoas/pessoa_model.dart';
import 'package:gci_common/models/leitura_model.dart';
import 'package:gci_common/models/lote_model.dart';
import 'package:gci/modules/cadastros/data/condominios/condominio_config_model.dart';
import 'package:gci_common/models/tipo_leitura_model.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:jxlog/log.dart';
import 'package:gci/core/utils/app_constants.dart';

/// Engenheiro Sênior: LocalDatabaseService
/// Centraliza a gestão do SQLite, garantindo Singleton e migrações robustas para o GCI.
class LocalDatabaseService {
  static final LocalDatabaseService _instance =
      LocalDatabaseService._internal();
  factory LocalDatabaseService() => _instance;
  LocalDatabaseService._internal();

  static Database? _database;

  // Versão 7: Adição da tabela 'chamados' e view 'chamados_view'
  static const int _dbVersion = 7;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final String dbPath = await getDatabasesPath();
    final String path = join(
      dbPath,
      appDabaseName,
    ); // Usa nome dinâmico do .env

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Lista de modelos que definem o schema do banco
  List<JxModel> get _models => [
    CondominioModel(),
    LeituraModel(),
    LoteModel(),
    PessoaModel(),
    TipoLeituraModel(),
    CondominioConfigModel(),
  ];

  Future<void> _onCreate(Database db, int version) async {
    JxLog.info('Criando banco de dados local na versão $version');
    // Batch para eficiência na criação inicial
    for (final model in _models) {
      final jxTable = JxTable(model, db);
      await jxTable.createTable();
    }

    // Criar tabela local 'chamados'
    await db.execute('''
      CREATE TABLE IF NOT EXISTS chamados (
        id TEXT PRIMARY KEY,
        titulo TEXT,
        descricao TEXT,
        status TEXT DEFAULT 'ABERTO',
        prioridade TEXT DEFAULT 'NORMAL',
        categoria TEXT,
        solicitante_id TEXT,
        responsavel_id TEXT,
        ativo_id TEXT,
        plano_origem_id TEXT,
        data_abertura TEXT,
        data_fechamento TEXT,
        condominio_id TEXT,
        administradora_id TEXT,
        created_at TEXT,
        updated_at TEXT,
        local_updated_at INTEGER,
        ativo INTEGER DEFAULT 1,
        sync INTEGER DEFAULT 0
      )
    ''');

    // Criar view local de chamados
    await db.execute('DROP VIEW IF EXISTS chamados_view');
    await db.execute('''
      CREATE VIEW chamados_view AS
      SELECT 
        c.*,
        p.nome AS solicitante_nome,
        p.email AS solicitante_email,
        (SELECT nome FROM pessoas WHERE id = c.responsavel_id) AS responsavel_nome
      FROM chamados c
      LEFT JOIN pessoas p ON p.id = c.solicitante_id
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    JxLog.info('Migrando banco de v$oldVersion para v$newVersion');

    // 1. Garantir que todas as tabelas básicas existam (idempotente)
    for (final model in _models) {
      final jxTable = JxTable(model, db);
      await jxTable.createTable();
    }

    final batch = db.batch();

    // 2. Migrações de Coluna Específicas
    if (oldVersion < 3) {
      try {
        final columns = await db.rawQuery('PRAGMA table_info(leituras)');
        final hasAtivo = columns.any((column) => column['name'] == 'ativo');
        if (!hasAtivo) {
          batch.execute(
            'ALTER TABLE leituras ADD COLUMN ativo INTEGER DEFAULT 1',
          );
          JxLog.info(
            'Migration v3: Agendada adição da coluna "ativo" na tabela "leituras"',
          );
        }
      } catch (e) {
        JxLog.warn('Aviso em migration v3: $e');
      }
    }

    // Migration v4: Adiciona coluna 'sincronizado'
    if (oldVersion < 4) {
      try {
        final columns = await db.rawQuery('PRAGMA table_info(leituras)');
        final hasSync = columns.any(
          (column) => column['name'] == 'sincronizado',
        );
        if (!hasSync) {
          batch.execute(
            'ALTER TABLE leituras ADD COLUMN sincronizado INTEGER DEFAULT 0',
          );
          JxLog.info(
            'Migration v4: Agendada adição da coluna "sincronizado" na tabela "leituras"',
          );
        }
      } catch (e) {
        JxLog.warn('Aviso em migration v4: $e');
      }
    }

    // Migration v6: Padronização definitiva 'sync' e PK
    if (oldVersion < 6) {
      try {
        JxLog.info(
          'Migration v6: Reconstruindo para padronizar coluna "sync"...',
        );

        // 1. Tenta ver se a tabela antiga existe
        final tables = await db.rawQuery(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='leituras'",
        );
        if (tables.isNotEmpty) {
          await db.execute('ALTER TABLE leituras RENAME TO leituras_old_v6');
        }

        // 2. Cria nova com estrutura FINAL (sync col)
        await db.execute('''
          CREATE TABLE leituras (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            ano INTEGER,
            mes INTEGER,
            tipo_leitura_id INTEGER,
            condominio_id INTEGER,
            lote_id INTEGER,
            anterior INTEGER,
            atual INTEGER,
            foto TEXT,
            ocr TEXT,
            editado INTEGER DEFAULT 0,
            administradora_id TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            local_updated_at INTEGER,
            ativo INTEGER DEFAULT 1,
            sync INTEGER DEFAULT 0
          )
        ''');

        // 3. Migra dados tentando mapear sincronizado -> sync ou assumindo 0
        if (tables.isNotEmpty) {
          // Verifica se existia coluna 'sync' ou 'sincronizado' na antiga
          final columns = await db.rawQuery(
            'PRAGMA table_info(leituras_old_v6)',
          );
          final hasSincronizado = columns.any(
            (c) => c['name'] == 'sincronizado',
          );
          final hasSync = columns.any((c) => c['name'] == 'sync');

          String syncSource = hasSync
              ? 'sync'
              : (hasSincronizado ? 'sincronizado' : '0');

          await db.execute('''
            INSERT INTO leituras (
              ano, mes, tipo_leitura_id, condominio_id, lote_id, 
              anterior, atual, foto, ocr, editado, administradora_id, 
              local_updated_at, ativo, sync
            )
            SELECT 
              ano, mes, tipo_leitura_id, condominio_id, lote_id, 
              anterior, atual, foto, ocr, editado, administradora_id, 
              local_updated_at, 
              COALESCE(ativo, 1), 
              COALESCE($syncSource, 0)
            FROM leituras_old_v6
          ''');

          await db.execute('DROP TABLE leituras_old_v6');
        }
        JxLog.info('Tabela "leituras" normalizada para v6 (sync).');
      } catch (e) {
        JxLog.error('ERRO na migração v6: $e');
      }
    }

    // Migration v7: Criação da tabela de chamados e view local
    if (oldVersion < 7) {
      try {
        JxLog.info(
          'Migration v7: Criando tabela local "chamados" e view "chamados_view"...',
        );
        await db.execute('''
          CREATE TABLE IF NOT EXISTS chamados (
            id TEXT PRIMARY KEY,
            titulo TEXT,
            descricao TEXT,
            status TEXT DEFAULT 'ABERTO',
            prioridade TEXT DEFAULT 'NORMAL',
            categoria TEXT,
            solicitante_id TEXT,
            responsavel_id TEXT,
            ativo_id TEXT,
            plano_origem_id TEXT,
            data_abertura TEXT,
            data_fechamento TEXT,
            condominio_id TEXT,
            administradora_id TEXT,
            created_at TEXT,
            updated_at TEXT,
            local_updated_at INTEGER,
            ativo INTEGER DEFAULT 1,
            sync INTEGER DEFAULT 0
          )
        ''');

        await db.execute('DROP VIEW IF EXISTS chamados_view');
        await db.execute('''
          CREATE VIEW chamados_view AS
          SELECT 
            c.*,
            p.nome AS solicitante_nome,
            p.email AS solicitante_email,
            (SELECT nome FROM pessoas WHERE id = c.responsavel_id) AS responsavel_nome
          FROM chamados c
          LEFT JOIN pessoas p ON p.id = c.solicitante_id
        ''');
        JxLog.info(
          'Tabela "chamados" e view "chamados_view" criadas com sucesso.',
        );
      } catch (e) {
        JxLog.error('ERRO na migração v7: $e');
      }
    }

    await batch.commit();
  }
}
