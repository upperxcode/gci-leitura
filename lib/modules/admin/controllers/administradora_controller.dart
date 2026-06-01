import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci/modules/admin/data/config/administradora_model.dart';

class AdministradoraController extends GenericController<AdministradoraModel> {
  AdministradoraController()
    : super(
        AdministradoraModel(),
        (fields) => AdministradoraModel()..fields = fields ?? [],
      );
}
