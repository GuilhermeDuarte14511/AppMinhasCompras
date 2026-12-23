import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/app/shopping_list_app.dart';
import 'package:lista_compras_material/src/application/ports.dart';
import 'package:lista_compras_material/src/domain/classifications.dart';
import 'package:lista_compras_material/src/presentation/shopping_list_editor/widgets/editor_item_card.dart';
import 'package:lista_compras_material/src/presentation/dialogs/widgets/item_editor_category_picker.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';

void main() {
  testWidgets('Dashboard continues an existing list in market mode', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _createListFromDashboard(tester, 'Compra em andamento');
    await _addItem(
      tester,
      name: 'Arroz',
      quantity: '1',
      unitValueDigits: '1000',
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continuar compra'));
    await tester.tap(find.text('Continuar compra'));
    await tester.pumpAndSettle();
    expect(find.text('Modo compra'), findsOneWidget);
    expect(find.text('Arroz'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Initial menu renders expected options', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('Minhas Compras'), findsOneWidget);
    expect(find.byKey(const ValueKey('dash_action_new')), findsOneWidget);
    expect(find.byKey(const ValueKey('dash_action_lists')), findsOneWidget);
    expect(find.byKey(const ValueKey('dash_action_history')), findsOneWidget);
    expect(find.byKey(const ValueKey('dash_action_template')), findsOneWidget);
    expect(find.byKey(const ValueKey('dash_action_based')), findsOneWidget);
  });

  testWidgets('Dashboard shows smart list card from recurring history', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      historyStorage: _MemoryPurchaseHistoryStorage([
        _completedPurchase(
          closedAt: DateTime(2026, 1, 8),
          items: [_historyItem(name: 'Arroz', quantity: 2, unitPrice: 10)],
        ),
        _completedPurchase(
          closedAt: DateTime(2026, 2, 8),
          items: [_historyItem(name: 'Arroz', quantity: 2, unitPrice: 11)],
        ),
        _completedPurchase(
          closedAt: DateTime(2026, 3, 8),
          items: [_historyItem(name: 'Arroz', quantity: 3, unitPrice: 12)],
        ),
        _completedPurchase(
          closedAt: DateTime(2026, 4, 8),
          items: [_historyItem(name: 'Leite', quantity: 1, unitPrice: 7)],
        ),
      ]),
    );

    expect(
      find.byKey(const ValueKey('dash_smart_replenishment_card')),
      findsOneWidget,
    );
    expect(find.text('Próxima compra sugerida'), findsOneWidget);
    expect(find.text('Arroz'), findsWidgets);
    expect(_textContains('Previsto'), findsOneWidget);
  });

  testWidgets('Smart list card handles long product names', (
    WidgetTester tester,
  ) async {
    final longItems = [
      _historyItem(
        name: 'Arroz branco tipo 1 Camil pacote 1kg',
        quantity: 1,
        unitPrice: 8,
      ),
      _historyItem(
        name: 'Molho passata pomodori Mastroianni italiano 420g',
        quantity: 1,
        unitPrice: 14,
      ),
      _historyItem(
        name: 'Leite condensado integral Itambé lata 395g',
        quantity: 2,
        unitPrice: 7,
      ),
    ];

    await _pumpApp(
      tester,
      historyStorage: _MemoryPurchaseHistoryStorage([
        _completedPurchase(closedAt: DateTime(2026, 1, 8), items: longItems),
        _completedPurchase(closedAt: DateTime(2026, 2, 8), items: longItems),
        _completedPurchase(closedAt: DateTime(2026, 3, 8), items: longItems),
      ]),
    );

    expect(find.text('Próxima compra sugerida'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Smart list card creates editable list from recurring items', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      historyStorage: _MemoryPurchaseHistoryStorage([
        _completedPurchase(
          closedAt: DateTime(2026, 1, 8),
          items: [_historyItem(name: 'Arroz', quantity: 2, unitPrice: 10)],
        ),
        _completedPurchase(
          closedAt: DateTime(2026, 2, 8),
          items: [_historyItem(name: 'Arroz', quantity: 2, unitPrice: 11)],
        ),
        _completedPurchase(
          closedAt: DateTime(2026, 3, 8),
          items: [_historyItem(name: 'Arroz', quantity: 3, unitPrice: 12)],
        ),
      ]),
    );

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Criar lista').first,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Criar lista').first);
    await tester.pumpAndSettle();

    expect(find.text('Reposição inteligente'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'Criar lista (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Nova lista por reposição inteligente'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome da lista'),
      'Lista recorrente teste',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Criar lista').last);
    await tester.pumpAndSettle();

    expect(find.text('Lista recorrente teste'), findsOneWidget);
    expect(find.text('Arroz'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('editor_add_item')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Item'), findsOneWidget);
  });

  testWidgets('Create list, add item and edit item', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _createListFromDashboard(tester, 'Mercado do mês');

    expect(find.text('Mercado do mês'), findsOneWidget);

    await _addItem(
      tester,
      name: 'Arroz',
      quantity: '2',
      unitValueDigits: '1050',
    );

    expect(find.text('Arroz'), findsOneWidget);
    expect(_textContains('2 ×'), findsOneWidget);

    await _tapItemActionIcon(
      tester,
      itemName: 'Arroz',
      icon: Icons.edit_rounded,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '3',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '950',
    );
    await _tapVisibleButton<FilledButton>(tester, 'Salvar item');

    expect(find.text('Arroz'), findsOneWidget);
    expect(_textContains('3 ×'), findsOneWidget);
    expect(_textContains('28,50'), findsWidgets);
  });

  testWidgets('Prevent duplicate item names in the same list', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _createListFromDashboard(tester, 'Sem duplicados');

    await _addItem(
      tester,
      name: 'Arroz',
      quantity: '1',
      unitValueDigits: '1000',
    );
    expect(find.text('Arroz'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('editor_add_item')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'Arroz');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '2',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '950',
    );
    await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');
    await tester.pumpAndSettle();

    expect(_textContains('existe na lista'), findsOneWidget);
  });

  testWidgets('Add item can be marked as already picked', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _createListFromDashboard(tester, 'Compra já iniciada');
    await _openAddItemSheet(tester);

    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'Arroz');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '1000',
    );
    await tester.ensureVisible(find.text('Já peguei este item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Já peguei este item'));
    await tester.pumpAndSettle();
    await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');

    expect(
      _textContains(
        '1 item comprado oculto para deixar a lista mais objetiva.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Ver'));
    await tester.pumpAndSettle();

    expect(find.text('Arroz'), findsOneWidget);
    final purchasedCard = find.ancestor(
      of: find.text('Arroz'),
      matching: find.byType(EditorShoppingItemCard),
    );
    final purchasedCheckbox = find.descendant(
      of: purchasedCard,
      matching: find.byType(Checkbox),
    );
    expect(tester.widget<Checkbox>(purchasedCheckbox).value, isTrue);
  });

  testWidgets('Search and sort products in list editor', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _createListFromDashboard(tester, 'Lista de teste');

    await _addItem(
      tester,
      name: 'Arroz',
      quantity: '1',
      unitValueDigits: '3000',
    );
    await _addItem(
      tester,
      name: 'Feijão',
      quantity: '1',
      unitValueDigits: '1200',
    );
    await _addItem(
      tester,
      name: 'Macarrão',
      quantity: '1',
      unitValueDigits: '800',
    );

    await tester.enterText(find.byType(TextField).first, 'arr');
    await tester.pumpAndSettle();

    expect(find.text('Arroz'), findsOneWidget);
    expect(find.text('Feijão'), findsNothing);

    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ordenar itens'));
    await tester.pumpAndSettle();
    final byDescendingValue = _textContains('maior primeiro').last;
    await tester.tap(byDescendingValue, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(_textContains('Maior valor'), findsOneWidget);
    expect(find.text('Arroz'), findsOneWidget);
  });

  testWidgets(
    'Budget alert is shown and draft edits do not create price history',
    (WidgetTester tester) async {
      await _pumpApp(tester);

      await _createListFromDashboard(tester, 'Orçamento e histórico');

      await _openListEditorMenuAction(tester, 'Definir or');
      await tester.enterText(find.byType(TextFormField).last, '1000');
      await tester.tap(find.text('Salvar').last);
      await tester.pumpAndSettle();

      await _addItem(
        tester,
        name: 'Cafe',
        quantity: '1',
        unitValueDigits: '2500',
      );

      expect(_textContains('Excesso R'), findsOneWidget);
      expect(_textContains('acima do'), findsWidgets);

      await _tapItemActionIcon(
        tester,
        itemName: 'Cafe',
        icon: Icons.edit_rounded,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Valor unitário'),
        '3000',
      );
      await _tapVisibleButton<FilledButton>(tester, 'Salvar item');

      await _tapItemActionIcon(
        tester,
        itemName: 'Cafe',
        icon: Icons.query_stats_rounded,
      );

      expect(_textContains('Sem histórico registrado ainda.'), findsOneWidget);
    },
  );

  testWidgets('Add item searches every catalog product and applies details', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage(
        _buildCatalogProducts(
          extraProducts: [
            _catalogProduct(
              name: 'Lentilha Premium',
              barcode: '7890000009999',
              unitPrice: 12.34,
              usageCount: 1,
              updatedAt: DateTime(2026),
            ),
          ],
        ),
      ),
    );

    await _createListFromDashboard(tester, 'Catálogo completo');

    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'lent');
    await tester.pumpAndSettle();

    expect(find.text('Lentilha Premium'), findsOneWidget);

    await tester.tap(find.text('Lentilha Premium'));
    await tester.pumpAndSettle();
    await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');

    expect(find.text('Lentilha Premium'), findsOneWidget);
    await tester.tap(find.text('Lentilha Premium'));
    await tester.pumpAndSettle();
    expect(find.text('7890000009999'), findsOneWidget);
    expect(_textContains('12,34'), findsWidgets);
  });

  testWidgets('Add item warns when typed price is above local history', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        CatalogProduct(
          id: uniqueId(),
          name: 'Leite Integral',
          category: ShoppingCategory.grocery,
          unitPrice: 10.50,
          barcode: '7890000007777',
          usageCount: 4,
          updatedAt: DateTime(2026, 4, 4),
          priceHistory: [
            PriceHistoryEntry(price: 10, recordedAt: DateTime(2026, 4, 1)),
            PriceHistoryEntry(price: 10.50, recordedAt: DateTime(2026, 4, 2)),
            PriceHistoryEntry(price: 11, recordedAt: DateTime(2026, 4, 3)),
          ],
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Compra com alerta');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'lei');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '1300',
    );
    await tester.pumpAndSettle();

    expect(find.text('Assistente de preço'), findsOneWidget);
    expect(find.text('Preço acima da média'), findsOneWidget);
    expect(find.text('Está 17% acima da média do histórico.'), findsOneWidget);
  });

  testWidgets('Tapping a catalog product opens product details', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        CatalogProduct(
          id: uniqueId(),
          name: 'Arroz Integral',
          category: ShoppingCategory.grocery,
          unitPrice: 12,
          barcode: '7890000008888',
          usageCount: 3,
          updatedAt: DateTime(2026, 7, 18),
          priceHistory: [
            PriceHistoryEntry(price: 9, recordedAt: DateTime(2026, 1, 3)),
            PriceHistoryEntry(price: 10, recordedAt: DateTime(2026, 1, 28)),
            PriceHistoryEntry(price: 11, recordedAt: DateTime(2026, 2, 12)),
            PriceHistoryEntry(price: 13, recordedAt: DateTime(2026, 3, 18)),
            PriceHistoryEntry(price: 12, recordedAt: DateTime(2026, 3, 24)),
            PriceHistoryEntry(price: 14, recordedAt: DateTime(2026, 4, 10)),
            PriceHistoryEntry(price: 15, recordedAt: DateTime(2026, 5, 12)),
            PriceHistoryEntry(price: 16, recordedAt: DateTime(2026, 6, 14)),
            PriceHistoryEntry(price: 17, recordedAt: DateTime(2026, 7, 18)),
          ],
        ),
      ]),
    );

    final catalogAction = find.byKey(const ValueKey('dash_action_template'));
    await tester.ensureVisible(catalogAction);
    await tester.pumpAndSettle();
    await tester.tap(catalogAction, warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arroz Integral'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhes do produto'), findsOneWidget);
    expect(find.text('Arroz Integral'), findsWidgets);
    expect(_textContains('6% maior'), findsOneWidget);
    expect(find.text('ANÁLISE LOCAL DE PREÇO'), findsOneWidget);
    expect(find.text('Maior preço registrado'), findsOneWidget);
    expect(
      find.text('Está 31% acima da média. Vale conferir antes de comprar.'),
      findsOneWidget,
    );
    expect(find.text('Histórico de preço'), findsOneWidget);
    expect(find.text('Últimos 6 meses com preço'), findsOneWidget);
    expect(
      find.text('Um ponto por mês: sempre o último preço salvo.'),
      findsOneWidget,
    );
    expect(find.text('fev'), findsOneWidget);
    expect(find.text('mar'), findsOneWidget);
    expect(find.text('abr'), findsOneWidget);
    expect(find.text('mai'), findsOneWidget);
    expect(find.text('jun'), findsOneWidget);
    expect(find.text('jul'), findsOneWidget);
  });

  testWidgets('Item editor shows rich catalog suggestions for partial text', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Tomate Italiano',
          barcode: '7890000001111',
          unitPrice: 10,
        ),
        _catalogProduct(
          name: 'Tomilho',
          barcode: '7890000002222',
          unitPrice: 5,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Compra guiada');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'to');
    await tester.pumpAndSettle();

    expect(find.text('Tomate Italiano'), findsOneWidget);
    expect(find.text('Tomilho'), findsOneWidget);
    expect(find.text('7890000001111'), findsOneWidget);
    expect(find.text('7890000002222'), findsOneWidget);
    expect(find.text('Produtos encontrados'), findsOneWidget);
  });

  testWidgets('Item editor ranks rich catalog suggestions and limits to 6', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Tomate Alfa',
          barcode: '7890000001101',
          unitPrice: 2,
          usageCount: 1,
          updatedAt: DateTime(2026, 4, 1, 8),
        ),
        _catalogProduct(
          name: 'Tomate Beta',
          barcode: '7890000001102',
          unitPrice: 2,
          usageCount: 1,
          updatedAt: DateTime(2026, 4, 1, 9),
        ),
        _catalogProduct(
          name: 'Tomate Gama',
          barcode: '7890000001103',
          unitPrice: 2,
          usageCount: 1,
          updatedAt: DateTime(2026, 4, 1, 10),
        ),
        _catalogProduct(
          name: 'Tomate Delta',
          barcode: '7890000001104',
          unitPrice: 2,
          usageCount: 1,
          updatedAt: DateTime(2026, 4, 1, 11),
        ),
        _catalogProduct(
          name: 'Tomate Epsilon',
          barcode: '7890000001105',
          unitPrice: 2,
          usageCount: 1,
          updatedAt: DateTime(2026, 4, 1, 12),
        ),
        _catalogProduct(
          name: 'Tomate Zeta',
          barcode: '7890000001106',
          unitPrice: 2,
          usageCount: 1,
          updatedAt: DateTime(2026, 4, 1, 13),
        ),
        _catalogProduct(
          name: 'Tomate Premium',
          barcode: '7890000001107',
          unitPrice: 2,
          usageCount: 90,
          updatedAt: DateTime(2026, 3, 1),
        ),
        _catalogProduct(
          name: 'Tomate Favorito',
          barcode: '7890000001108',
          unitPrice: 2,
          usageCount: 80,
          updatedAt: DateTime(2026, 2, 1),
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Ranking guiado');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'to');
    await tester.pumpAndSettle();

    expect(find.text('Tomate Premium'), findsOneWidget);
    expect(find.text('Tomate Favorito'), findsOneWidget);
    expect(find.text('Tomate Zeta'), findsOneWidget);
    expect(find.text('Tomate Epsilon'), findsOneWidget);
    expect(find.text('Tomate Delta'), findsOneWidget);
    expect(find.text('Tomate Gama'), findsOneWidget);
    expect(find.text('Tomate Beta'), findsNothing);
    expect(find.text('Tomate Alfa'), findsNothing);
    expect(find.text('7890000001107'), findsOneWidget);
    expect(find.text('7890000001108'), findsOneWidget);
  });

  testWidgets('Selecting a catalog suggestion overwrites manual item data', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Molho de Tomate',
          barcode: '7890000003333',
          unitPrice: 10,
          category: ShoppingCategory.cleaning,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Compra inteligente');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'molho');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Código de barras (opcional)'),
      '1111111111111',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '999',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Molho de Tomate'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(find.widgetWithText(TextFormField, 'Item'))
          .controller
          ?.text,
      'Molho de Tomate',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Código de barras (opcional)'),
          )
          .controller
          ?.text,
      '7890000003333',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Valor unitário'),
          )
          .controller
          ?.text,
      '10,00',
    );
    expect(find.text('R\$ '), findsOneWidget);
    expect(
      tester
          .widget<ItemEditorCategoryPicker>(
            find.byType(ItemEditorCategoryPicker),
          )
          .value,
      ShoppingCategory.cleaning,
    );
  });

  testWidgets(
    'Selecting a catalog suggestion clears stale manual price without saved price',
    (WidgetTester tester) async {
      await _pumpApp(
        tester,
        catalogStorage: _MemoryProductCatalogStorage([
          CatalogProduct(
            id: uniqueId(),
            name: 'Molho de Tomate',
            category: ShoppingCategory.grocery,
            barcode: '7890000004444',
            unitPrice: null,
            usageCount: 10,
            updatedAt: DateTime(2026, 4, 1),
            priceHistory: const <PriceHistoryEntry>[],
          ),
        ]),
      );

      await _createListFromDashboard(tester, 'Compra sem preço');
      await _openAddItemSheet(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item'),
        'molho',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Valor unitário'),
        '999',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Molho de Tomate'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<TextFormField>(
              find.widgetWithText(TextFormField, 'Valor unitário'),
            )
            .controller
            ?.text,
        isEmpty,
      );
    },
  );

  testWidgets('Changing suggested price shows live price insight label', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Molho de Tomate',
          barcode: '7890000003333',
          unitPrice: 10,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Insight de preço');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'molho');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Molho de Tomate'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '850',
    );
    await tester.pumpAndSettle();

    expect(_textContains('menor que o último preço salvo'), findsOneWidget);
  });

  testWidgets('Equal suggested price shows neutral label', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Molho de Tomate',
          barcode: '7890000003333',
          unitPrice: 10,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Insight neutro');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'molho');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Molho de Tomate'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '850',
    );
    await tester.pumpAndSettle();

    expect(_textContains('menor que o último preço salvo'), findsOneWidget);
    expect(_textContains('Mesmo preço da última compra'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '1000',
    );
    await tester.pumpAndSettle();

    expect(_textContains('Mesmo preço da última compra'), findsOneWidget);
    expect(_textContains('menor que o último preço salvo'), findsNothing);
    expect(_textContains('maior que o último preço salvo'), findsNothing);
  });

  testWidgets(
    'Editing existing catalog-backed item shows live price insight label',
    (WidgetTester tester) async {
      await _pumpApp(
        tester,
        catalogStorage: _MemoryProductCatalogStorage([
          _catalogProduct(
            name: 'Molho de Tomate',
            barcode: '7890000003333',
            unitPrice: 10,
          ),
        ]),
      );

      await _createListFromDashboard(tester, 'Insight ao editar');
      await _openAddItemSheet(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item'),
        'molho',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Molho de Tomate'));
      await tester.pumpAndSettle();
      await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');

      await _tapItemActionIcon(
        tester,
        itemName: 'Molho de Tomate',
        icon: Icons.edit_rounded,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Valor unitário'),
        '850',
      );
      await tester.pumpAndSettle();

      expect(_textContains('menor que o último preço salvo'), findsOneWidget);
    },
  );

  testWidgets(
    'Editing existing manual same-name item does not show live price insight label',
    (WidgetTester tester) async {
      await _pumpApp(
        tester,
        catalogStorage: _MemoryProductCatalogStorage([
          _catalogProduct(
            name: 'Molho de Tomate',
            barcode: '7890000003333',
            unitPrice: 10,
          ),
        ]),
      );

      await _createListFromDashboard(tester, 'Item manual');
      await _addItem(
        tester,
        name: 'Molho de Tomate',
        quantity: '1',
        unitValueDigits: '1000',
      );

      await _tapItemActionIcon(
        tester,
        itemName: 'Molho de Tomate',
        icon: Icons.edit_rounded,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Valor unitário'),
        '850',
      );
      await tester.pumpAndSettle();

      expect(_textContains('menor que o último preço salvo'), findsNothing);
      expect(_textContains('Preço sugerido:'), findsNothing);
    },
  );

  testWidgets(
    'Clearing barcode while editing removes live price insight label',
    (WidgetTester tester) async {
      await _pumpApp(
        tester,
        catalogStorage: _MemoryProductCatalogStorage([
          _catalogProduct(
            name: 'Molho de Tomate',
            barcode: '7890000003333',
            unitPrice: 10,
          ),
        ]),
      );

      await _createListFromDashboard(tester, 'Insight inválido por código');
      await _openAddItemSheet(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item'),
        'molho',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Molho de Tomate'));
      await tester.pumpAndSettle();
      await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');

      await _tapItemActionIcon(
        tester,
        itemName: 'Molho de Tomate',
        icon: Icons.edit_rounded,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Valor unitário'),
        '850',
      );
      await tester.pumpAndSettle();

      expect(_textContains('menor que o último preço salvo'), findsOneWidget);
      expect(_textContains('Preço sugerido:'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Código de barras (opcional)'),
        '',
      );
      await tester.pumpAndSettle();

      expect(_textContains('menor que o último preço salvo'), findsNothing);
      expect(_textContains('Preço sugerido:'), findsNothing);
    },
  );

  testWidgets('Add and continue keeps rich catalog flow for multiple items', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Banana Prata',
          barcode: '7890000001111',
          unitPrice: 6.99,
        ),
        _catalogProduct(
          name: 'Leite Integral',
          barcode: '7890000002222',
          unitPrice: 4.79,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Compra guiada em fila');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'ban');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banana Prata'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Código de barras (opcional)'),
          )
          .controller
          ?.text,
      '7890000001111',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Valor unitário'),
          )
          .controller
          ?.text,
      isNotEmpty,
    );
    expect(_textContains('Preço sugerido:'), findsOneWidget);

    await _tapVisibleButton<OutlinedButton>(tester, 'Adicionar e continuar');

    expect(_textContains('1 item pronto: Banana Prata'), findsOneWidget);
    expect(
      _textContains('Banana Prata adicionado. Continue com o próximo.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextFormField>(find.widgetWithText(TextFormField, 'Item'))
          .controller
          ?.text,
      isEmpty,
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Código de barras (opcional)'),
          )
          .controller
          ?.text,
      isEmpty,
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Valor unitário'),
          )
          .controller
          ?.text,
      isEmpty,
    );
    expect(_textContains('Preço sugerido:'), findsNothing);
    expect(find.text('Banana Prata'), findsNothing);

    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'lei');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leite Integral'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, 'Código de barras (opcional)'),
          )
          .controller
          ?.text,
      '7890000002222',
    );
    expect(_textContains('Preço sugerido:'), findsOneWidget);

    await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');

    expect(find.text('Banana Prata'), findsOneWidget);
    expect(find.text('Leite Integral'), findsOneWidget);
  });

  testWidgets('Manual item still saves without using catalog suggestion', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Cafe Tradicional',
          barcode: '7890000003333',
          unitPrice: 10,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Fluxo manual');
    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'Cafe');
    await tester.pumpAndSettle();

    expect(find.text('Produtos encontrados'), findsOneWidget);
    expect(find.text('Cafe Tradicional'), findsOneWidget);
    expect(_textContains('Preço sugerido:'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '2',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '1234',
    );
    await tester.pumpAndSettle();

    await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');

    expect(find.text('Cafe'), findsOneWidget);
    expect(_textContains('2 ×'), findsOneWidget);
    expect(_textContains('24,68'), findsWidgets);
  });

  testWidgets('Add item sheet can add multiple catalog products', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Banana Prata',
          barcode: '7890000001111',
          unitPrice: 6.99,
        ),
        _catalogProduct(
          name: 'Leite Integral',
          barcode: '7890000002222',
          unitPrice: 4.79,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Compra da semana');

    await _openAddItemSheet(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'ban');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banana Prata'));
    await tester.pumpAndSettle();
    await _tapVisibleButton<OutlinedButton>(tester, 'Adicionar e continuar');
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'lei');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');
    await tester.pumpAndSettle();

    expect(find.text('Banana Prata'), findsOneWidget);
    expect(find.text('Leite Integral'), findsOneWidget);
    await tester.tap(find.text('Banana Prata'));
    await tester.pumpAndSettle();
    expect(find.text('7890000001111'), findsOneWidget);
    await tester.ensureVisible(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leite Integral'));
    await tester.pumpAndSettle();
    expect(find.text('7890000001111'), findsNothing);
    expect(find.text('7890000002222'), findsOneWidget);
  });

  testWidgets('Catalog lookup feedback clears after name diverges', (
    WidgetTester tester,
  ) async {
    await _pumpApp(
      tester,
      catalogStorage: _MemoryProductCatalogStorage([
        _catalogProduct(
          name: 'Banana Prata',
          barcode: '7890000001111',
          unitPrice: 6.99,
        ),
      ]),
    );

    await _createListFromDashboard(tester, 'Limpeza de feedback');

    await _openAddItemSheet(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item'),
      'Banana Prata',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.manage_search_rounded));
    await tester.pumpAndSettle();

    expect(_textContains('Sugestão local aplicada'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'Arroz');
    await tester.pumpAndSettle();

    expect(_textContains('Sugestão local aplicada'), findsNothing);
  });

  testWidgets('Add item sheet can add and continue from keyboard', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _createListFromDashboard(tester, 'Compra rápida');

    await _openAddItemSheet(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item'),
      'Tomate',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '2',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '399',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(_textContains('1 item pronto'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.widgetWithText(TextFormField, 'Item'))
          .controller
          ?.text,
      isEmpty,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Item'),
      'Cebola',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Quantidade'),
      '1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor unitário'),
      '250',
    );
    await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');

    expect(find.text('Tomate'), findsOneWidget);
    expect(find.text('Cebola'), findsOneWidget);
  });

  testWidgets('Delete multiple lists and undo from My Lists', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _createListFromDashboard(tester, 'Lista A');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await _createListFromDashboard(tester, 'Lista B');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final myListsByText = find.text('Minhas listas de compras');
    if (myListsByText.evaluate().isNotEmpty) {
      await tester.tap(myListsByText.first);
    } else {
      await tester.tap(find.byKey(const ValueKey('dash_action_lists')));
    }
    await tester.pumpAndSettle();

    final menuRounded = find.byIcon(Icons.more_vert_rounded);
    final menuDefault = find.byIcon(Icons.more_vert);
    if (menuRounded.evaluate().isNotEmpty) {
      await tester.tap(menuRounded.first);
    } else {
      await tester.tap(menuDefault.first);
    }
    await tester.pumpAndSettle();
    await tester.tap(_textContains('Selecionar v').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lista A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lista B'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Excluir selecionadas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir').last);
    await tester.pumpAndSettle();

    expect(find.text('Lista A'), findsNothing);
    expect(find.text('Lista B'), findsNothing);
    expect(
      find.widgetWithText(FilledButton, 'Criar primeira lista'),
      findsOneWidget,
    );
    expect(find.text('Desfazer'), findsOneWidget);

    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();

    expect(find.text('Lista A'), findsOneWidget);
    expect(find.text('Lista B'), findsOneWidget);
  });

  testWidgets('Trash shows a deleted list and restores it', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);
    await _createListFromDashboard(tester, 'Lista recuperável');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('dash_action_lists')));
    await tester.pumpAndSettle();
    final menuRounded = find.byIcon(Icons.more_vert_rounded);
    final menuDefault = find.byIcon(Icons.more_vert);
    await tester.tap(
      menuRounded.evaluate().isNotEmpty ? menuRounded.first : menuDefault.first,
    );
    await tester.pumpAndSettle();
    await tester.tap(_textContains('Selecionar v').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lista recuperável'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Excluir selecionadas'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('my_lists_trash')));
    await tester.pumpAndSettle();

    expect(find.text('Lixeira'), findsOneWidget);
    expect(find.text('Lista recuperável'), findsOneWidget);
    expect(find.text('Restaurar'), findsOneWidget);

    await tester.tap(find.text('Restaurar'));
    await tester.pumpAndSettle();

    expect(find.text('A lixeira está vazia'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Lista recuperável'), findsOneWidget);
  });

  testWidgets('Finalize purchase stores entry in monthly history', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    await _createListFromDashboard(tester, 'Fechamento mensal');

    await _addItem(
      tester,
      name: 'Leite',
      quantity: '2',
      unitValueDigits: '750',
    );

    await tester.tap(find.byType(Checkbox).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_textContains('item comprado oculto'), findsOneWidget);

    await _openListEditorMenuAction(tester, 'Fechar compra');
    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar fechamento'));
    await tester.pumpAndSettle();

    expect(find.text('Compra concluída'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Concluir'));
    await tester.pumpAndSettle();

    expect(find.text('Minhas Compras'), findsOneWidget);

    final historyAction = find.byKey(const ValueKey('dash_action_history'));
    await tester.tap(historyAction, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Fechamento mensal'), findsOneWidget);
  });
}

Future<void> _pumpApp(
  WidgetTester tester, {
  ProductCatalogStorage? catalogStorage,
  PurchaseHistoryStorage? historyStorage,
}) async {
  await tester.pumpWidget(
    ShoppingListApp(
      storage: _MemoryStorage(),
      catalogStorage: catalogStorage,
      historyStorage: historyStorage,
    ),
  );
  await tester.pumpAndSettle();
}

Finder _textContains(String snippet) {
  return find.byWidgetPredicate(
    (widget) => widget is Text && (widget.data ?? '').contains(snippet),
    description: 'Text containing "$snippet"',
  );
}

Future<void> _addItem(
  WidgetTester tester, {
  required String name,
  required String quantity,
  required String unitValueDigits,
}) async {
  await _openAddItemSheet(tester);

  await tester.enterText(find.widgetWithText(TextFormField, 'Item'), name);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Quantidade'),
    quantity,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Valor unitário'),
    unitValueDigits,
  );
  await _tapVisibleButton<FilledButton>(tester, 'Adicionar item');
}

Future<void> _openAddItemSheet(WidgetTester tester) async {
  final addItemFab = find.widgetWithText(
    FloatingActionButton,
    'Adicionar item',
  );
  if (addItemFab.evaluate().isNotEmpty) {
    await tester.tap(addItemFab.first);
  } else {
    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
  }
  await tester.pumpAndSettle();
}

Future<void> _tapVisibleButton<T extends ButtonStyleButton>(
  WidgetTester tester,
  String label,
) async {
  final finder = find.widgetWithText(T, label);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> _openListEditorMenuAction(
  WidgetTester tester,
  String actionLabelSnippet,
) async {
  await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
  await tester.pumpAndSettle();

  var target = _textContains(actionLabelSnippet).hitTestable();
  if (target.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(target, 180, scrollable: scrollable);
    await tester.pumpAndSettle();
    target = _textContains(actionLabelSnippet).hitTestable();
  }

  expect(target, findsWidgets);
  await tester.tap(target.first, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> _createListFromDashboard(
  WidgetTester tester,
  String listName,
) async {
  final fabByLabel = find.widgetWithText(FloatingActionButton, 'Nova lista');
  if (fabByLabel.evaluate().isNotEmpty) {
    await tester.tap(fabByLabel.first);
  } else {
    await tester.tap(find.byKey(const ValueKey('dash_action_new')).first);
  }
  await tester.pumpAndSettle();

  await tester.enterText(
    find.widgetWithText(TextFormField, 'Nome da lista'),
    listName,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Criar lista').last);
  await tester.pumpAndSettle();
}

Future<void> _tapItemActionIcon(
  WidgetTester tester, {
  required String itemName,
  required IconData icon,
}) async {
  final itemText = find.text(itemName).first;
  await tester.ensureVisible(itemText);
  await tester.pumpAndSettle();
  final card = find
      .ancestor(of: itemText, matching: find.byType(EditorShoppingItemCard))
      .first;
  final directAction = find.descendant(of: card, matching: find.byIcon(icon));

  if (directAction.evaluate().isNotEmpty) {
    final iconButtonFinder = find.ancestor(
      of: directAction.first,
      matching: find.byType(IconButton),
    );
    if (iconButtonFinder.evaluate().isNotEmpty) {
      tester.widget<IconButton>(iconButtonFinder.first).onPressed?.call();
    } else {
      await tester.tap(directAction.first, warnIfMissed: false);
    }
    await tester.pumpAndSettle();
    return;
  }

  final menuLabel = switch (icon) {
    Icons.edit_rounded => 'Editar item',
    Icons.query_stats_rounded => 'Histórico de preço',
    Icons.delete_outline_rounded => 'Excluir item',
    _ => throw TestFailure('Ação não mapeada para o ícone $icon.'),
  };
  final menuButton = find.descendant(
    of: card,
    matching: find.byTooltip('Mais ações'),
  );

  expect(menuButton, findsOneWidget);
  await tester.tap(menuButton);
  await tester.pumpAndSettle();
  await tester.tap(find.text(menuLabel).last);
  await tester.pumpAndSettle();
}

class _MemoryStorage implements ShoppingListsStorage {
  List<ShoppingListModel> _lists = const [];

  @override
  Future<List<ShoppingListModel>> loadLists() async {
    return _lists.map((list) => list.deepCopy()).toList(growable: false);
  }

  @override
  Future<void> saveLists(List<ShoppingListModel> lists) async {
    _lists = lists.map((list) => list.deepCopy()).toList(growable: false);
  }
}

class _MemoryProductCatalogStorage implements ProductCatalogStorage {
  _MemoryProductCatalogStorage([List<CatalogProduct> products = const []])
    : _products = _cloneProducts(products);

  List<CatalogProduct> _products;

  @override
  Future<List<CatalogProduct>> loadProducts() async {
    return _cloneProducts(_products);
  }

  @override
  Future<void> saveProducts(List<CatalogProduct> products) async {
    _products = _cloneProducts(products);
  }

  static List<CatalogProduct> _cloneProducts(List<CatalogProduct> source) {
    return source
        .map(
          (product) => product.copyWith(
            priceHistory: List<PriceHistoryEntry>.from(product.priceHistory),
            updatedAt: product.updatedAt,
          ),
        )
        .toList(growable: false);
  }
}

class _MemoryPurchaseHistoryStorage implements PurchaseHistoryStorage {
  _MemoryPurchaseHistoryStorage([List<CompletedPurchase> history = const []])
    : _history = _cloneHistory(history);

  List<CompletedPurchase> _history;

  @override
  Future<List<CompletedPurchase>> loadHistory() async {
    return _cloneHistory(_history);
  }

  @override
  Future<void> saveHistory(List<CompletedPurchase> history) async {
    _history = _cloneHistory(history);
  }

  static List<CompletedPurchase> _cloneHistory(List<CompletedPurchase> source) {
    return source
        .map(
          (entry) => entry.copyWith(
            items: entry.items.map((item) => item.copyWith()).toList(),
            closedAt: entry.closedAt,
          ),
        )
        .toList(growable: false);
  }
}

List<CatalogProduct> _buildCatalogProducts({
  List<CatalogProduct> extraProducts = const [],
}) {
  return [
    for (var index = 0; index < 24; index++)
      _catalogProduct(
        name: 'Produto Recente $index',
        barcode: '789000100${index.toString().padLeft(4, '0')}',
        unitPrice: 2.0 + index,
        usageCount: 50 - index,
        updatedAt: DateTime(2026, 4, 1, 12, index),
      ),
    ...extraProducts,
  ];
}

CatalogProduct _catalogProduct({
  required String name,
  required String barcode,
  required double unitPrice,
  ShoppingCategory category = ShoppingCategory.grocery,
  int usageCount = 10,
  DateTime? updatedAt,
}) {
  final recordedAt = updatedAt ?? DateTime(2026, 4, 1);
  return CatalogProduct(
    id: uniqueId(),
    name: name,
    category: category,
    unitPrice: unitPrice,
    barcode: barcode,
    usageCount: usageCount,
    updatedAt: recordedAt,
    priceHistory: [PriceHistoryEntry(price: unitPrice, recordedAt: recordedAt)],
  );
}

CompletedPurchase _completedPurchase({
  required DateTime closedAt,
  required List<ShoppingItem> items,
}) {
  return CompletedPurchase(
    id: uniqueId(),
    listId: uniqueId(),
    listName: 'Compra',
    closedAt: closedAt,
    items: items,
  );
}

ShoppingItem _historyItem({
  required String name,
  required int quantity,
  required double unitPrice,
}) {
  return ShoppingItem(
    id: uniqueId(),
    name: name,
    quantity: quantity,
    unitPrice: unitPrice,
    isPurchased: true,
    category: ShoppingCategory.grocery,
    priceHistory: [
      PriceHistoryEntry(price: unitPrice, recordedAt: DateTime(2026, 1, 1)),
    ],
  );
}
