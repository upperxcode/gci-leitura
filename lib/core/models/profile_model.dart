import 'package:gci/core/models/lookup.dart';
import 'package:gci/modules/cadastros/data/pessoas/pessoa_model.dart';
import 'package:jxrdata/jxrdata.dart';

class ProfileModel extends JxModel {
  @override
  String get tableName => 'profiles_view';

  @override
  final List<JxField> defineFields = [
    JxField.of('id', FtString()), // UUID do Auth
    JxField.of('nome', FtString()),
    JxField.of('email', FtString()),
    JxField.of('avatar_url', FtString()),
    JxField.of('role', FtString()),
    JxField.of(
      'pessoa_id',
      FtInteger(),
      lookupTable: MapLookup(PessoaOptionModel()),
    ),
    JxField.of('vinculo_status', FtString()),
    JxField.of('is_admin', FtBool(), visible: false),
    JxField.of('ultimo_acesso', FtDateTime(), visible: false),
    JxField.of('telefone', FtTelefone()),
  ];

  ProfileModel();
}
