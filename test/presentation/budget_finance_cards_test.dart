import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/application/finance_integration.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';
import 'package:lista_compras_material/src/presentation/dialogs/budget_editor_dialog.dart';
import 'package:lista_compras_material/src/presentation/dialogs/list_name_dialog.dart';

void main() {
  setUpAll(() async {
    for (final font in {
      'MercadoPublicSans': 'assets/fonts/PublicSans.ttf',
      'MercadoNewsreader': 'assets/fonts/Newsreader.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  testWidgets('salvar orçamento mantém as duas fontes e seus vínculos', (
    tester,
  ) async {
    BudgetEditorResult? result;
    final repository = _BudgetFinanceRepository();
    const balances = [
      PaymentBalance(
        id: 'local-pluxee',
        name: 'Pluxee momo',
        type: PaymentBalanceType.foodVoucher,
        amount: 814,
        financeSourceId: 'pluxee-id',
        financeSourceKind: 'foodVoucher',
      ),
      PaymentBalance(
        id: 'local-alelo',
        name: 'VA ALELO',
        type: PaymentBalanceType.foodVoucher,
        amount: 80,
        financeSourceId: 'alelo-id',
        financeSourceKind: 'foodVoucher',
      ),
    ];
    await _openBudget(
      tester,
      repository: repository,
      initialPaymentBalances: balances,
      onResult: (value) => result = value,
    );
    await tester.enterText(find.byKey(const Key('budget_field')), '90000');
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar').hitTestable());
    await tester.pumpAndSettle();
    expect(result?.value, 900);
    expect(
      result!.paymentBalances!.map((balance) => balance.toJson()).toList(),
      balances.map((balance) => balance.toJson()).toList(),
    );
    expect(repository.submittedPurchases, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('orçamento busca cartões do Finanças e permite duas fontes', (
    tester,
  ) async {
    BudgetEditorResult? result;
    final repository = _BudgetFinanceRepository();
    await _openBudget(
      tester,
      repository: repository,
      onResult: (value) => result = value,
    );
    await tester.enterText(find.byKey(const Key('budget_field')), '81400');
    await _selectTwoCards(tester);
    expect(find.text('Saldos de pagamento'), findsNothing);
    expect(repository.workspaceLoads, 1);
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar').hitTestable());
    await tester.pumpAndSettle();
    expect(result?.value, 814);
    expect(result!.paymentBalances, hasLength(2));
    expect(result!.paymentBalances!.map((balance) => balance.financeSourceId), [
      'pluxee-id',
      'alelo-id',
    ]);
    expect(result!.paymentBalances!.map((balance) => balance.amount), [
      814,
      80,
    ]);
    expect(repository.submittedPurchases, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'criar lista conserva nome, orçamento automático e dois cartões',
    (tester) async {
      ListSetupResult? result;
      final repository = _BudgetFinanceRepository();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showListSetupDialog(
                    context,
                    title: 'Nova lista',
                    confirmLabel: 'Criar lista',
                    financeRepository: repository,
                  );
                },
                child: const Text('Abrir criação'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir criação'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('list_name_field')),
        '  Mercado de hoje  ',
      );
      await tester.tap(find.text('Definir orçamento e cartões'));
      await tester.pumpAndSettle();
      await _selectTwoCards(tester);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('budget_field')))
            .controller!
            .text,
        contains('894,00'),
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Salvar').hitTestable(),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Criar lista').hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(result?.name, 'Mercado de hoje');
      expect(result?.budget, 894);
      expect(
        result!.paymentBalances.map((balance) => balance.financeSourceId),
        ['pluxee-id', 'alelo-id'],
      );
      expect(result!.paymentBalances.map((balance) => balance.amount), [
        814,
        80,
      ]);
      expect(repository.workspaceLoads, 1);
      expect(repository.submittedPurchases, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'refresh keeps amounts and rejects reduced funds until corrected',
    (tester) async {
      final repository = _BudgetFinanceRepository();
      BudgetEditorResult? result;
      await _openBudget(
        tester,
        repository: repository,
        onResult: (value) => result = value,
      );
      await tester.tap(find.byKey(const Key('finance_source_pluxee-id')));
      await tester.pumpAndSettle();
      final amount = find.byKey(const Key('finance_amount_pluxee-id'));
      await tester.enterText(amount, '20000');
      await tester.enterText(find.byKey(const Key('budget_field')), '30000');
      repository.pluxeeCents = 15000;
      await tester.ensureVisible(find.text('Atualizar saldos'));
      await tester.tap(find.text('Atualizar saldos'));
      await tester.pumpAndSettle();
      expect(repository.workspaceLoads, 2);
      expect(
        tester.widget<TextFormField>(amount).controller?.text ??
            tester.widget<TextFormField>(amount).initialValue,
        contains('200,00'),
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Salvar').hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(find.text('O valor supera o saldo disponível.'), findsOneWidget);
      await tester.ensureVisible(amount);
      await tester.enterText(amount, '10000');
      await tester.tap(
        find.widgetWithText(FilledButton, 'Salvar').hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(result?.value, 300);
      expect(result?.paymentBalances?.single.amount, 100);
    },
  );

  testWidgets(
    'zero balance cannot be selected and endpoint error preserves manual budget',
    (tester) async {
      final repository = _BudgetFinanceRepository()..pluxeeCents = 0;
      BudgetEditorResult? result;
      await _openBudget(
        tester,
        repository: repository,
        onResult: (value) => result = value,
      );
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const Key('finance_source_pluxee-id')),
            )
            .onChanged,
        isNull,
      );
      repository.fail = true;
      await tester.tap(find.text('Atualizar saldos'));
      await tester.pumpAndSettle();
      expect(
        find.text('Não foi possível atualizar os saldos. Tente novamente.'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('budget_field')), '30000');
      await tester.tap(
        find.widgetWithText(FilledButton, 'Salvar').hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(result?.value, 300);
      expect(result?.paymentBalances, isEmpty);
    },
  );
  testWidgets('unified budget visual reference shows two inline allocations', (
    tester,
  ) async {
    final repository = _BudgetFinanceRepository();
    await _openBudget(tester, repository: repository, onResult: (_) {});
    await _selectTwoCards(tester);
    await tester.enterText(
      find.byKey(const Key('finance_amount_pluxee-id')),
      '20000',
    );
    await tester.enterText(
      find.byKey(const Key('finance_amount_alelo-id')),
      '5000',
    );
    await tester.enterText(find.byKey(const Key('budget_field')), '30000');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/budget_unified_390.png'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact dark keyboard keeps save reachable without overflow', (
    tester,
  ) async {
    await _openBudget(
      tester,
      repository: _BudgetFinanceRepository(),
      onResult: (_) {},
      dark: true,
      scale: 1.5,
    );
    await _selectTwoCards(tester);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.widgetWithText(FilledButton, 'Salvar').hitTestable(),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/budget_unified_dark_320.png'),
    );
  });
}

Future<void> _selectTwoCards(WidgetTester tester) async {
  for (final id in ['pluxee-id', 'alelo-id']) {
    final checkbox = find.byKey(Key('finance_source_$id'));
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
  }
}

Future<void> _openBudget(
  WidgetTester tester, {
  required _BudgetFinanceRepository repository,
  List<PaymentBalance> initialPaymentBalances = const [],
  required ValueChanged<BudgetEditorResult?> onResult,
  bool dark = false,
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark
          ? ThemeData.dark(useMaterial3: true)
          : ThemeData(useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => onResult(
              await showBudgetEditorDialog(
                context,
                initialPaymentBalances: initialPaymentBalances,
                financeRepository: repository,
              ),
            ),
            child: const Text('Abrir orçamento'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir orçamento'));
  await tester.pumpAndSettle();
}

class _BudgetFinanceRepository implements FinanceIntegrationRepository {
  int workspaceLoads = 0;
  int pluxeeCents = 81400;
  bool fail = false;
  int submittedPurchases = 0;

  @override
  Future<FinanceWorkspace> loadWorkspace() async {
    workspaceLoads++;
    if (fail) throw StateError("offline");
    return FinanceWorkspace(
      householdId: 'household-id',
      householdName: 'Casa',
      cards: const [],
      paymentSources: [
        FinancePaymentSource(
          id: 'pluxee-id',
          kind: FinancePaymentSourceKind.foodVoucher,
          name: 'Pluxee momo',
          availableCents: pluxeeCents,
          colorHex: '#176B4B',
        ),
        FinancePaymentSource(
          id: 'alelo-id',
          kind: FinancePaymentSourceKind.foodVoucher,
          name: 'VA ALELO',
          availableCents: 8000,
          colorHex: '#6D9B35',
        ),
      ],
      categories: const [],
      asOf: DateTime(2026, 10, 11),
    );
  }

  @override
  Future<bool> isConnected() async => true;
  @override
  Future<String> connectionId() async => 'budget-test-connection';
  @override
  Future<List<FinancePurchaseSync>> purchaseSyncHistory() async => [];
  @override
  Future<int> pendingPurchaseCount() async => 0;
  @override
  Future<int> retryPendingPurchases() async => 0;
  @override
  Future<void> disconnect() async {}
  @override
  Future<void> retryPurchase(String purchaseId) async {}
  @override
  Future<void> submitPurchasePlan(List<FinancePurchaseSync> plan) async {
    submittedPurchases++;
  }

  @override
  Future<FinancePurchaseSubmission> submitPurchase(
    FinancePurchaseRequest purchase,
  ) {
    submittedPurchases++;
    throw UnimplementedError();
  }

  @override
  Future<FinancePaymentSource> createPaymentSource(
    FinancePaymentSourceRequest request,
  ) => throw UnimplementedError();
  @override
  Future<FinanceIntegrationConnection> connect(String code) =>
      throw UnimplementedError();
}
