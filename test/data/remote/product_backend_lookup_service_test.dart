import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/application/ports.dart';
import 'package:lista_compras_material/src/data/remote/product_backend_lookup_service.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';

void main() {
  test(
    'imports full name and photo without treating Open Prices as paid history',
    () async {
      final service = ProductBackendLookupService(
        lookup: (_) async => {
          'product': {
            'gtin': '7898067340404',
            'name': 'Pão de alho',
            'brand': 'Santa Massa',
            'quantity': '400 g',
            'source': 'openFoodFacts',
            'categoryKey': 'bakery',
            'photo': {
              'url': 'https://images.openfoodfacts.org/product.jpg',
              'sourceName': 'Open Food Facts',
              'sourceUrl':
                  'https://world.openfoodfacts.org/product/7898067340404',
            },
            'referencePrices': [
              {
                'price': 12.9,
                'currency': 'BRL',
                'observedAt': '2026-10-14',
                'sourceUrl': 'https://prices.openfoodfacts.org/prices/123',
              },
            ],
          },
        },
      );
      final result = await service.lookupByBarcode('7898067340404');
      expect(result!.name, 'Pão de alho Santa Massa 400g');
      expect(result.photo!.sourceName, 'Open Food Facts');
      expect(result.referencePrices.single.price, 12.9);
      expect(result.unitPrice, isNull);
      expect(result.priceHistory, isEmpty);
      expect(result.source, ProductLookupSource.openFoodFacts);
    },
  );
  test('photo and reference metadata survive catalog serialization', () {
    final product = CatalogProduct.fromJson({
      'id': 'bread',
      'name': 'Pão de alho Santa Massa 400g',
      'category': 'bakery',
      'updatedAt': '2026-10-15T12:00:00Z',
      'photo': {
        'url': 'https://images.openfoodfacts.org/product.jpg',
        'sourceName': 'Open Food Facts',
        'sourceUrl': 'https://world.openfoodfacts.org/product/7898067340404',
      },
      'referencePrices': [
        {
          'price': 12.9,
          'currency': 'BRL',
          'observedAt': '2026-10-14',
          'sourceUrl': 'https://prices.openfoodfacts.org/prices/123',
        },
      ],
    });
    final restored = CatalogProduct.fromJson(
      product.copyWith(name: 'Pão de alho').toJson(),
    );
    expect(restored.photo!.url, 'https://images.openfoodfacts.org/product.jpg');
    expect(restored.referencePrices.single.price, 12.9);
    expect(restored.priceHistory, isEmpty);
  });
  test(
    'rejects mismatched barcode and ignores unsafe photos and non-BRL references',
    () async {
      final service = ProductBackendLookupService(
        lookup: (_) async => {
          'product': {
            'gtin': '7891000100103',
            'name': 'Outro produto',
            'source': 'gtin',
          },
        },
      );
      expect(await service.lookupByBarcode('7898067340404'), isNull);
      expect(
        ProductPhoto.fromJson({
          'url': 'http://localhost/private',
          'sourceName': 'x',
          'sourceUrl': 'https://example.com',
        }),
        isNull,
      );
      expect(
        ProductPriceReference.fromJson({
          'price': 2,
          'currency': 'EUR',
          'observedAt': '2026-10-14',
          'sourceUrl': 'https://prices.openfoodfacts.org/prices/123',
        }),
        isNull,
      );
    },
  );
}
