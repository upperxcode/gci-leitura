enum AppFeature {
  chamados('chamados'),
  campanhas('campanhas'),
  rotas('rotas'),
  pessoas('pessoas'),
  cadastro('cadastro'),
  financeiro('financeiro'),
  movimentacoes('movimentacoes'),
  leituras('leituras'),
  relatorios('relatorios'),
  admin('admin'),
  utils('utils');

  final String dbName;
  const AppFeature(this.dbName);
}
