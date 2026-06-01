import 'package:flutter/material.dart';
import 'package:jxwidgets/jxwidgets.dart';

/// Botões padrão para páginas de cadastro (Salvar e Cancelar)
class CadPageButton extends StatelessWidget {
  final VoidCallback? onSave;
  final VoidCallback? onCancel;
  final String saveLabel;
  final String cancelLabel;
  final bool isLoading;

  final List<Widget>? customButtons;

  const CadPageButton({
    super.key,
    required this.onSave,
    this.onCancel,
    this.saveLabel = 'SALVAR',
    this.cancelLabel = 'CANCELAR',
    this.isLoading = false,
    this.customButtons,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (customButtons != null) ...[
          ...customButtons!,
          const SizedBox(width: 24),
        ],
        JxElevatedButton(
          onPressed: isLoading
              ? null
              : (onCancel ?? () => Navigator.of(context).pop()),
          buttonType: JxButtonType.danger,
          child: Text(cancelLabel),
        ),
        const SizedBox(width: 24),
        JxElevatedButton(
          onPressed: isLoading ? null : onSave,
          child: isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(saveLabel),
        ),
      ],
    );
  }
}
