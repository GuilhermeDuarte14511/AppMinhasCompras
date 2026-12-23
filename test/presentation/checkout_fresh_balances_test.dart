import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/application/finance_integration.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';
import 'package:lista_compras_material/src/presentation/purchase_checkout_dialog.dart';

FinanceWorkspace workspace(int cents, {bool split = false}) => FinanceWorkspace(
  householdId: 'house',
  householdName: 'Casa',
  cards: const [],
  categories: const [],
  asOf: DateTime(2026, 10, 11),
  paymentSources: [
    FinancePaymentSource(
      id: 'va',
      kind: FinancePaymentSourceKind.foodVoucher,
      name: 'Pluxee',
      availableCents: cents,
      colorHex: '#123456',
    ),
    if (split)
      const FinancePaymentSource(
        id: 'debit',
        kind: FinancePaymentSourceKind.debit,
        name: 'Débito',
        availableCents: 50000,
        colorHex: '#123456',
      ),
  ],
);

Future<void> openCheckout(
  WidgetTester tester, {
  required Future<FinanceWorkspace> Function() refresh,
  required ValueChanged<PurchaseCheckoutResult?> onResult,
  bool split = false,
}) async {
  final now = DateTime(2026, 10, 11);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => onResult(
              await showPurchaseCheckoutDialog(
                context,
                list: ShoppingListModel(
                  id: 'list',
                  name: 'Mercado',
                  createdAt: now,
                  updatedAt: now,
                  items: const [
                    ShoppingItem(
                      id: 'rice',
                      name: 'Arroz',
                      quantity: 1,
                      unitPrice: 120,
                      isPurchased: true,
                    ),
                  ],
                ),
                financeWorkspace: workspace(50000, split: split),
                refreshFinanceWorkspace: refresh,
              ),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
}

Finder get confirm => find.widgetWithText(FilledButton, 'Confirmar fechamento');

void main() {
  testWidgets(
    'consulta em andamento não fecha nem permite alterar pagamentos',
    (tester) async {
      final response = Completer<FinanceWorkspace>();
      PurchaseCheckoutResult? result;
      await openCheckout(
        tester,
        refresh: () => response.future,
        onResult: (value) => result = value,
      );
      await tester.tap(confirm);
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      expect(
        find.text('Atualizando saldos do Minhas Finanças…'),
        findsOneWidget,
      );
      expect(result, isNull);
      response.complete(workspace(50000));
      await tester.pumpAndSettle();
      expect(result?.financeAllocations.single.amountCents, 12000);
    },
  );

  testWidgets(
    'cartão removido no endpoint permite desligar lançamento e fechar local',
    (tester) async {
      PurchaseCheckoutResult? result;
      await openCheckout(
        tester,
        refresh: () async => FinanceWorkspace(
          householdId: 'house',
          householdName: 'Casa',
          cards: const [],
          categories: const [],
          asOf: DateTime(2026, 10, 11),
        ),
        onResult: (value) => result = value,
      );
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(tester.takeException(), isNull);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.ensureVisible(
        find.byKey(const ValueKey('checkout_send_to_finance')),
      );
      await tester.tap(find.byKey(const ValueKey('checkout_send_to_finance')));
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(result?.sendToFinance, isFalse);
    },
  );

  testWidgets('consulta endpoint e impede fechamento quando saldo cai', (
    tester,
  ) async {
    PurchaseCheckoutResult? result;
    await openCheckout(
      tester,
      refresh: () async => workspace(5000),
      onResult: (value) => result = value,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.textContaining('Os saldos mudaram'), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    expect(find.textContaining('50,00'), findsWidgets);
  });

  testWidgets('saldo alterado suficiente exige rever antes de confirmar', (
    tester,
  ) async {
    PurchaseCheckoutResult? result;
    await openCheckout(
      tester,
      refresh: () async => workspace(20000),
      onResult: (value) => result = value,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.textContaining('Os saldos mudaram'), findsOneWidget);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result?.financeAllocations.single.amountCents, 12000);
  });

  testWidgets('falha de consulta mantém compra aberta e permite fechar local', (
    tester,
  ) async {
    PurchaseCheckoutResult? result;
    await openCheckout(
      tester,
      refresh: () async => throw Exception('offline'),
      onResult: (value) => result = value,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(
      find.textContaining('Não foi possível atualizar os saldos'),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('checkout_send_to_finance')),
    );
    await tester.tap(find.byKey(const ValueKey('checkout_send_to_finance')));
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result?.sendToFinance, isFalse);
  });

  testWidgets('pagamento dividido respeita saldo novo sem perder os valores', (
    tester,
  ) async {
    PurchaseCheckoutResult? result;
    await openCheckout(
      tester,
      split: true,
      refresh: () async => workspace(1000, split: true),
      onResult: (value) => result = value,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('checkout_split_payment')),
    );
    await tester.tap(find.byKey(const ValueKey('checkout_split_payment')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('split-amount-0')));
    await tester.enterText(
      find.byKey(const ValueKey('split-amount-0')),
      '6000',
    );
    await tester.ensureVisible(find.text('Adicionar pagamento'));
    await tester.tap(find.text('Adicionar pagamento'));
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    expect(find.textContaining('Valor acima do saldo'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('split-amount-0')))
          .controller!
          .text,
      contains('60,00'),
    );
  });
}
