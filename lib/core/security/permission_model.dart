class PermissionModel {
  final String id;
  final String profileId;
  final String funcionalidade;
  final bool ver;
  final bool editar;
  final bool deletar;

  PermissionModel({
    required this.id,
    required this.profileId,
    required this.funcionalidade,
    this.ver = false,
    this.editar = false,
    this.deletar = false,
  });

  factory PermissionModel.fromMap(Map<String, dynamic> map) {
    return PermissionModel(
      id: map['id']?.toString() ?? '',
      profileId: map['profile_id']?.toString() ?? '',
      funcionalidade: map['funcionalidade']?.toString() ?? '',
      ver: map['ver'] == true,
      editar: map['editar'] == true,
      deletar: map['deletar'] == true,
    );
  }
}
