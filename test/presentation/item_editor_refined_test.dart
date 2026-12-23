import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/application/ports.dart';
import 'package:lista_compras_material/src/domain/classifications.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';
import 'package:lista_compras_material/src/presentation/dialogs/sheets/shopping_item_editor_sheet.dart';
import 'package:lista_compras_material/src/presentation/dialogs/widgets/item_editor_category_picker.dart';
import 'package:lista_compras_material/src/presentation/widgets/product_photo.dart';

void main() {
  for (final mode in ShoppingItemEditorMode.values) {
    testWidgets('local product fills missing photo in ${mode.name}', (
      tester,
    ) async {
      final product = CatalogProduct(
        id: 'bread',
        name: 'Pão de alho Santa Massa 400g',
        category: ShoppingCategory.bakery,
        barcode: '7898067340404',
        unitPrice: 12.9,
        updatedAt: DateTime(2026),
      );
      const photo = ProductPhoto(
        url: 'https://images.openfoodfacts.org/bread.jpg',
        sourceName: 'Open Food Facts',
        sourceUrl: 'https://world.openfoodfacts.org/product/7898067340404',
      );
      var requests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showShoppingItemEditorSheet(
                  context,
                  mode: mode,
                  catalogProducts: [product],
                  onLookupCatalogByName: (_) async => product,
                  onLookupBarcode: (barcode) async {
                    requests++;
                    return ProductLookupResult(
                      source: ProductLookupSource.openFoodFacts,
                      barcode: barcode,
                      name: 'Nome remoto diferente',
                      photo: photo,
                    );
                  },
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, product.name);
      await tester.tap(find.byTooltip('Buscar no catálogo local'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(requests, 1);
      expect(find.byType(ProductPhotoView), findsOneWidget);
      expect(
        tester.widget<ProductPhotoView>(find.byType(ProductPhotoView)).photo,
        photo,
      );
      expect(find.text(product.name), findsWidgets);
      expect(find.text('12,90'), findsOneWidget);
    });
  }
  testWidgets(
    'category search stays reachable in a short viewport with keyboard',
    (tester) async {
      ShoppingCategory selected = ShoppingCategory.bakery;
      tester.view.physicalSize = const Size(640, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.4),
              viewInsets: const EdgeInsets.only(bottom: 180),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: ItemEditorCategoryPicker(
              value: ShoppingCategory.bakery,
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Alterar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'limpeza');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Limpeza'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Limpeza'));
      await tester.pumpAndSettle();
      expect(selected, ShoppingCategory.cleaning);
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('editing a voice draft disables unavailable lookup actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showShoppingItemEditorSheet(
                context,
                existingItem: ShoppingItem(
                  id: 'voice-0',
                  name: 'Arroz',
                  quantity: 2,
                  unitPrice: 12.9,
                ),
              ),
              child: const Text('Editar voz'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Editar voz'));
    await tester.pumpAndSettle();
    final barcode = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.search_rounded),
    );
    expect(barcode.onPressed, isNull);
    final catalog = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.manage_search_rounded),
    );
    expect(catalog.onPressed, isNull);
  });

  testWidgets('category search handles accents, empty results and selection', (
    tester,
  ) async {
    ShoppingCategory selected = ShoppingCategory.bakery;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ItemEditorCategoryPicker(
              value: selected,
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Alterar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'inexistente');
    await tester.pump();
    expect(
      find.text('Nenhuma categoria encontrada. Tente outro nome.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'laticinios');
    await tester.pump();
    expect(find.text('Laticínios'), findsOneWidget);
    expect(find.text('Limpeza'), findsNothing);
    await tester.tap(find.text('Laticínios'));
    await tester.pumpAndSettle();
    expect(selected, ShoppingCategory.dairy);
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Laticínios'), findsOneWidget);
  });

  testWidgets(
    'barcode lookup without price keeps manual entry and draft data',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      List<ShoppingItemDraft>? drafts;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    drafts = await showShoppingItemsEditorSheet(
                      context,
                      onLookupBarcode: (barcode) async => ProductLookupResult(
                        barcode: barcode,
                        name: 'Pão de alho Santa Massa 400g',
                        category: ShoppingCategory.bakery,
                        source: ProductLookupSource.openFoodFacts,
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
      final barcode = find.widgetWithText(
        TextFormField,
        'Código de barras (opcional)',
      );
      await tester.ensureVisible(barcode);
      await tester.enterText(barcode, '7898067340404');
      final lookup = find.byTooltip('Buscar código');
      expect(
        tester.getCenter(lookup).dy,
        closeTo(tester.getCenter(barcode).dy, 24),
      );
      await tester.tap(lookup);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Preço não informado pela fonte. Preencha o valor da compra.',
        ),
        findsOneWidget,
      );
      expect(find.text('Informe o preço'), findsOneWidget);
      final price = find.widgetWithText(TextFormField, 'Valor unitário');
      await tester.ensureVisible(price);
      await tester.enterText(price, '1290');
      await tester.tap(find.byTooltip('Aumentar quantidade'));
      await tester.pumpAndSettle();
      expect(find.textContaining('25,80'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Adicionar item'));
      await tester.pumpAndSettle();
      expect(drafts!.single.name, 'Pão de alho Santa Massa 400g');
      expect(drafts!.single.quantity, 2);
      expect(drafts!.single.unitPrice, 12.9);
      expect(drafts!.single.category, ShoppingCategory.bakery);
      expect(drafts!.single.barcode, '7898067340404');
      expect(tester.takeException(), isNull);
    },
  );
}
