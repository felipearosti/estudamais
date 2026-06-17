import 'package:estudamais/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('mostra aviso quando Firebase nao foi configurado', (
    tester,
  ) async {
    await tester.pumpWidget(const EstudaMaisApp());

    expect(find.text('EstudaMais'), findsOneWidget);
    expect(find.text('Configuracao do Firebase pendente'), findsOneWidget);
    expect(find.byIcon(Icons.school), findsOneWidget);
  });
}
