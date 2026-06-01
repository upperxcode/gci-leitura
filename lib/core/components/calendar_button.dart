// components/calendar_button.dart

import 'package:gci/core/components/jx_text_style.dart';
import 'package:gci/core/notifiers/data_nofiier.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';

class CalendarButton extends StatelessWidget {
  const CalendarButton({super.key});

  @override
  Widget build(BuildContext context) {
    // Acessa o controlador a partir do InheritedWidget

    //final dataController = locator<DataNotifier>();
    final dataController = GetIt.instance.get<DataNotifier>();

    Future<void> selectDate() async {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: dataController.dataAtual,
        firstDate: DateTime(2000),
        lastDate: DateTime(2101),
      );

      if (picked != null) {
        dataController.setData(picked);
      }
    }

    String formattedDate() {
      return DateFormat('dd/MM/yyyy').format(dataController.dataAtual);
    }

    // Dentro do seu método build...
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: selectDate,
      borderRadius: BorderRadius.circular(8.0), // Arredonda o clique
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          // 1. Fundo: Em vez de blue[50], usamos primaryContainer (o tom suave do tema)
          color: colorScheme.primaryContainer.withValues(alpha: 0.5),

          borderRadius: BorderRadius.circular(8.0),

          // 2. Borda: Em vez de blue, usamos a cor primária
          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize:
              MainAxisSize.min, // Use min para não esticar se não precisar
          children: [
            // 3. Ícone: Segue a cor do tema
            Icon(Icons.calendar_today, color: colorScheme.primary, size: 20),

            const SizedBox(width: 8.0),

            ListenableBuilder(
              listenable: dataController,
              builder: (context, child) {
                return Text(
                  formattedDate(),
                  // 4. Texto: Usando sua nova classe JxTextStyle!
                  // O isPrimary: true garante que ele pegue a cor do tema (Vinho, Verde, etc)
                  style: JxTextStyle.get(
                    context,
                    isPrimary: true,
                    isBold: true, // Fica mais bonito em botões
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
