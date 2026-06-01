import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

const String appTitle = 'Controle de Água';

const pollingInterval = 180; // 30 segundos

// Nome do banco SQLite - lê do .env para facilitar reset
// Para resetar o banco local, basta mudar o nome no assets/.env
String get appDabaseName =>
    dotenv.get('SQLITE_DB_NAME', fallback: 'database001x.db');

const String dashboardRoute = '/dashboard';
const String mainWindowRoute = '/mainWindow'; // [NEW] Root Window Page
const String dashboardCompactRoute =
    '/dashboard-compact'; // [NEW] Layout Opção 3

const String chamadosRoute = '/chamados';
const String selectCondominioRoute = '/selectCondominio';
//administração
const String configAdmRoute = '/config/adm';
const String cadAdminRoute = '/cad/adm'; // [NEW]

const String configProfileRoute = '/config/profile';
const String cadUsuarioRoute = '/cad/usuario';
const String toggleAdminRoute = '/toggle_admin'; // [NEW] Route for toggle proxy
const String configTaxasRoute = '/config/taxas'; // [NEW] Route for taxas
const String financialResetRoute = '/admin/financial_reset';
const String planejamentoOrcamentarioRoute = '/admin/planejamento_orcamentario';
const String cadTaxaRoute = '/cad/taxa'; // [NEW] Route for taxas

//cadasrto
const String cadCondominioRoute = '/cad/condominio';
const String cadLoteRoute = '/cad/lote';
const String cadPessoaRoute = '/cad/pessoa';
//cadastroEdit

const String cadCondominioInsertRoute = '/cad/condominio/insert';
const String cadPessoaInsertRoute = '/cad/pessoa/insert';
const String cadLoteInsertRoute = '/cad/lote/insert';
const String cadLotePessoaRoute = '/cad/lote_pessoa';
const String cadRotaRoute = '/cad/rota';
const String cadCotacaoRoute = '/cad/cotacao';
const String cotacaoFornecedorRoute = '/cotacao/resposta';

//consulta
const String conCondominioRoute = '/con/condominio';
const String conLoteRoute = '/con/lote';
const String conLotePessoaRoute = '/con/lote_pessoa';
const String conPessoaRoute = '/con/pessoa';
const String cadLeituraRoute = '/leitura/add';
const String conLeituraRoute = '/con/leitura';
const String conPrestadorRoute = '/con/prestador';
const String conFornecedorRoute = '/con/fornecedor';
const String conFuncionarioRoute = '/con/funcionario';
const String cadFuncionarioRoute = '/cad/funcionario';

const String conRotaRoute = '/con/rota';
const String rotasManagementRoute = '/rotas/management';
const String rotasRecorderRoute = '/rotas/recorder';
const String utilsReorderLotsRoute = '/utils/reorder_lots';

const String relPrestadorRoute = '/rel/prestador';
const String cadPrestadorRoute = '/cad/prestador';

const String relFornecedorRoute = '/rel/fornecedor';
const String cadFornecedorRoute = '/cad/fornecedor';

const String relCondominioRoute = '/rel/condominio';
const String relLoteRoute = '/rel/lote';
const String relPessoaRoute = '/rel/pessoa';
const String relLeituraRoute = '/rel/leitura';

//Movimentações
const String movimentacoesAtivosRoute = '/mov/ativos';
const String movimentacoesMateriaisRoute = '/mov/materiais';
const String movimentacoesPedidosRoute = '/mov/pedidos';
const String movimentacoesFluxoCaixaRoute = '/mov/fluxo_caixa';

// Manutenção
const String cadAtivoRoute = '/cad/ativo';

const String cadPlanoManutencaoRoute = '/cad/plano_manutencao';
const String cadChamadoRoute = '/cad/chamado';

// Financeiro
const String taxasRoute = '/financial/taxas';
const String faturasMensaisRoute = '/financial/faturas_mensais';
const String cadFaturaMensalRoute = '/financial/faturas_mensais/add';
const String acordosRoute = '/financial/acordos';
const String cadAcordoRoute = '/financial/acordos/add';
const String conFaturaGeracaoRoute = '/financial/faturas_geracao';
const String cadFaturaGeracaoRoute = '/financial/faturas_geracao/add';

const String conFaturaGeracaoItemRoute = '/financial/faturas_geracao_itens';
const String cadFaturaGeracaoItemRoute = '/financial/faturas_geracao_itens/add';
const String configThemeRoute = '/configThemes'; // [NEW]
const String catalogoRoute = '/cotacoes/catalogo';
const String cadCatalogoMaterialRoute = '/cotacoes/catalogo/add';
const String relFaturaRoute = '/financial/faturas';
const String cadFaturaRoute = '/financial/faturas/add';

const String leituraRoute = '/financial/leitura';

const String relCentroCustoRoute = '/financial/centro_custo';
const String cadCentroCustoRoute = '/financial/centro_custo/add';

const String relContaPagarRoute = '/financial/contas_pagar';
const String cadContaPagarRoute = '/financial/contas_pagar/add';

const String conModeloRateioRoute = '/financial/rateio_modelos';
const String cadModeloRateioRoute = '/financial/rateio_modelos/add';

const String relPedidoCompraRoute = '/compras/pedidos';
const String cadPedidoCompraRoute = '/compras/pedidos/add';

const String relPedidoServicoRoute = '/compras/pedidos_servico';
const String cadPedidoServicoRoute = '/compras/pedidos_servico/add';

const String conInventarioRoute = '/con/inventario';
const String cadInventarioRoute = '/cad/inventario';
const String conInventarioItemRoute = '/con/inventario_item';
const String cadInventarioItemRoute = '/cad/inventario_item';

const String buttonPageRoute = '/buttonPage';
const String loginRoute = '/login';
const String logoutRoute = '/logout';
const String databaseView = "/databaseView";
const String syncronize = "/syncronize";
const String perfilImage =
    'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSfIPFwQgaGGCj37FXKA6qkmXL7z8N7aYPLkw&s';
const String backgroundImage =
    'https://img.freepik.com/fotos-premium/papeis-de-parede-do-logotipo-do-batman-papel-de-parede-da-caverna-generativa-ai_958108-12217.jpg';
String get supabaseServiceKey =>
    dotenv.get('SUPABASE_SERVICE_KEY', fallback: '');
String get supabaseAnonKey => dotenv.get('SUPABASE_ANON_KEY', fallback: '');
String get supabaseUrl => dotenv.get('SUPABASE_URL', fallback: '');
// Constantes de configuração
// Para Web - substitua pelo seu client ID
String get clientId => kIsWeb
    ? dotenv.get('GOOGLE_CLIENT_ID_WEB', fallback: '')
    : dotenv.get('GOOGLE_CLIENT_ID_MOBILE', fallback: '');

// Para configuração do servidor (ambas as plataformas)
String? get serverClientId =>
    !kIsWeb ? dotenv.get('GOOGLE_CLIENT_ID_WEB', fallback: '') : null;

String get whatsappWebhookUrl => dotenv.get(
  'WHATSAPP_WEBHOOK_URL',
  fallback: 'http://localhost:5678/webhook/gci-whatsapp',
);

const textStyle = TextStyle(
  fontSize: 14,
  color: Colors.black,
  fontWeight: FontWeight.bold,
);
const titleStyle = TextStyle(
  fontSize: 22,
  color: Colors.black,
  fontWeight: FontWeight.bold,
);

// Tabelas que NÃO pertencem a uma administradora específica (Públicas ou do Sistema)
const globalTables = [
  'administradoras',
  'bancos',
  'roles',
  'user_roles',
  'tipo_leitura',
  'login_control',
  'rateio_modelo_itens',
];

// [REF] Inverted Logic: Tables that DO NOT have 'condominio_id'
// These tables will NOT be filtered by condominio_id.
// All other tables will require condominio_id filter by default.
// Use 'writeTable' names (without _view suffix) here.
const tablesWithoutCondominioId = [
  'administradoras', // Added for safety as it's global
  'audit_logs',
  'bancos',
  'catalogo_materiais',
  'categorias_operacionais',
  'centros_custo',
  'condominios',
  'contas_pagar_rateio',
  'fornecedor_categorias',
  'inventario_itens',
  'login_control',
  'pessoas',
  'pessoas_view',
  'profiles',
  'profiles_view',
  'marcas',
  'marcas_view',
  'notification_templates',
  'notification_event_rules',
  'notification_group_members',
  'profiles_perm',
  'catalogo_materiais_view',
  'medidores',
  'medidores_view',
  'rateio_modelo_itens',
  'contas_pagar_rateio',
  // 'prestadores_view', // Shared
];

/// Retention days for photos in the remote storage bucket.
int get storageRetentionDays =>
    int.tryParse(dotenv.get('STORAGE_RETENTION_DAYS', fallback: '30')) ?? 30;
