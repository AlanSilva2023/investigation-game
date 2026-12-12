import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:investigation_game/main.dart';

void main() {
  testWidgets('Menu inicia a investigação no saguão', (WidgetTester tester) async {
    await tester.pumpWidget(const InvestigationApp());

    expect(find.text('Arthur Vance — Caso do Desfalque'), findsOneWidget);
    expect(find.text('Iniciar investigação'), findsOneWidget);

    await tester.tap(find.text('Iniciar investigação'));
    await tester.pump();

    expect(find.text('Fase 1 — Saguão'), findsOneWidget);
    expect(find.text('Examinar o crachá no balcão'), findsOneWidget);
    expect(find.text('Arremessar um objeto para distrair o segurança'), findsOneWidget);
  });

  testWidgets('Avança da fase 1 para o escritório e depois para o galpão', (WidgetTester tester) async {
    await tester.pumpWidget(const InvestigationApp());

    await tester.tap(find.text('Iniciar investigação'));
    await tester.pump();

    // Coleta as pistas do saguão antes de avançar
    await tester.tap(find.text('Examinar o crachá no balcão'));
    await tester.pump();
    await tester.tap(find.text('Consultar a lista de moradores'));
    await tester.pump();

    // Avança para o escritório (Sala 402)
    await tester.tap(find.text('Arremessar um objeto para distrair o segurança'));
    await tester.pump();
    expect(find.text('Sala 402 — Escritório'), findsOneWidget);

    // Sem o pendrive, a descriptografia é bloqueada
    await tester.tap(find.text('Usar o pendrive para descriptografar os arquivos'));
    await tester.pump();
    expect(find.text('Você precisa pegar o pendrive primeiro.'), findsOneWidget);

    // Pega o pendrive e inicia a descriptografia
    await tester.tap(find.text('Pegar o pendrive'));
    await tester.pump();
    await tester.tap(find.text('Usar o pendrive para descriptografar os arquivos'));
    await tester.pump();

    // Digita a senha correta e confirma
    await tester.enterText(find.byType(TextField), '4021');
    await tester.tap(find.text('Confirmar senha'));
    await tester.pump();
    expect(find.text('Sala 402 — Arquivos descriptografados'), findsOneWidget);

    // Retorna pelo elevador e segue para o galpão
    await tester.tap(find.text('Sair do prédio pelo elevador'));
    await tester.pump();
    expect(find.text('Fase 2 — Galpão Abandonado'), findsOneWidget);
  });
}
