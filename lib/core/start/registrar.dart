// T deve ser o tipo exato do seu Model (ex: LeituraModel)
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:get_it/get_it.dart';
import 'package:jxrdata/core/jx_model.dart';
import 'package:jxlog/jx_log.dart';

final locator = GetIt.instance;

void registrar<T extends JxModel>(T Function() createInstance) {
  JxLog.info("Registrando modelo ${T.toString()}...");

  locator.registerModelController(
    prototype: createInstance(),

    factory: (fields) => createInstance()..fields = fields,
  );
}
