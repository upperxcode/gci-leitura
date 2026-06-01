import 'package:gci/core/controllers/supabase_controller.dart';
import 'package:get_it/get_it.dart';
import 'package:jxrdata/jxrdata.dart';
import 'package:jxlog/jx_log.dart';
import 'package:jxcore/exceptions/base_exceptions.dart';

final locator = GetIt.instance;

class GenericController<T extends JxModel> extends SupabaseController<T> {
  GenericController(
    super.prototype,
    super.factory, {
    String? tableName,
    super.writeTableName,
    super.dataSource,
  }) : super(tableName: tableName ?? prototype.tableName) {
    // CHAMADA EXTRA NO CONSTRUTOR:
    _bindSiblings();
  }

  // Se o SupabaseController carregar os fields de forma assíncrona ou em outro momento,
  // você deve chamar este método logo após 'this.fields' ser preenchido.
  void _bindSiblings() {
    if (fields != null) {
      for (var f in fields!) {
        // Injeta a lista completa em cada campo individual
        f.siblings = fields;
      }
    }
  }

  // ===========================================================================
  // CORREÇÃO: Assinatura idêntica ao pai (bool? e parâmetro id)
  // ===========================================================================
  @override
  Future<bool?> saveRecord({dynamic id}) async {
    _bindSiblings();

    // JxLog.warn("🚫 SaverRecord: $id"); // [REMOVED] Noise reduction

    // 1. Limpa erros anteriores de todos os campos
    if (fields != null) {
      for (var f in fields!) {
        f.errorText = null;
      }
    }

    // 2. Valida
    final String? validationError = _validateAllFields();

    if (validationError != null) {
      JxLog.warn("🚫 Validação falhou: $validationError");

      setLastException(
        JxValidationException(
          "Por favor, revise o preenchimento dos campos obrigatórios e formato. $validationError",
          [validationError],
        ),
      );

      // 3. O PULO DO GATO:
      // Avisa a UI que os campos mudaram (agora eles têm errorText preenchido)
      notifyListeners();

      return false;
    }

    return super.saveRecord(id: id);
  }

  String? _validateAllFields() {
    if (fields == null) return null;

    for (var field in fields!) {
      if (field.readOnly ||
          !field.visible ||
          field.name == 'foto' ||
          field.name == 'ocr') {
        continue;
      }

      // Valida
      final String? error = field.validator(field.getFormattedValue());

      if (error != null) {
        // IMPORTANTE: Injeta o erro dentro do campo para a UI ler depois
        field.errorText = error;

        // Retorna o erro para o log
        return "[${field.displayName ?? field.name}] $error";
      }
    }
    return null;
  }
}

// ... Extensions e Locator iguais ao anterior ...
extension LocatorExt on GetIt {
  void registerModelController<T extends JxModel>({
    required T prototype,
    required T Function(List<JxField>?) factory,
  }) {
    registerFactory<GenericController<T>>(
      () => GenericController<T>(prototype, factory),
    );
  }
}

GenericController<T> getController<T extends JxModel>() {
  return locator.get<GenericController<T>>();
}
