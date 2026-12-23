import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';
import 'package:lista_compras_material/src/presentation/widgets/product_photo.dart';

void main() {
  testWidgets('failed photo stays visible with an actionable retry', (
    tester,
  ) async {
    final provider = MemoryImage(Uint8List.fromList([0, 1, 2]));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductPhotoView(
            photo: const ProductPhoto(
              url: 'https://images.openfoodfacts.org/bread.jpg',
              sourceName: 'Open Food Facts',
              sourceUrl:
                  'https://world.openfoodfacts.org/product/7898067340404',
            ),
            productName: 'Pão de alho',
            imageProvider: provider,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => precacheImage(
        provider,
        tester.element(find.byType(ProductPhotoView)),
        onError: (_, _) {},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tentar carregar foto novamente'), findsOneWidget);
    await tester.tap(find.text('Tentar carregar foto novamente'));
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'photo opens a dismissible enlarged view with source attribution',
    (tester) async {
      final provider = MemoryImage(
        File('assets/app_icons/app_icon.png').readAsBytesSync(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductPhotoView(
              photo: const ProductPhoto(
                url: 'https://images.openfoodfacts.org/bread.jpg',
                sourceName: 'Open Food Facts',
                sourceUrl:
                    'https://world.openfoodfacts.org/product/7898067340404',
              ),
              productName: 'Pão de alho Santa Massa 400g',
              imageProvider: provider,
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          provider,
          tester.element(find.byType(ProductPhotoView)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Foto: Open Food Facts'), findsOneWidget);
      await tester.tap(find.byTooltip('Ampliar foto do produto'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Pão de alho Santa Massa 400g'), findsOneWidget);
      await tester.tap(find.byTooltip('Fechar foto'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Open Prices references are labeled separately from paid prices',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductReferencePrices(
              prices: [
                ProductPriceReference(
                  price: 12.9,
                  observedAt: DateTime(2026, 10, 14),
                  sourceUrl: 'https://prices.openfoodfacts.org/prices/123',
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Referências do Open Prices'), findsOneWidget);
      expect(find.textContaining('12,90'), findsOneWidget);
      expect(find.textContaining('14/10/2026'), findsOneWidget);
      expect(
        find.textContaining('não entram no seu histórico'),
        findsOneWidget,
      );
    },
  );
}
