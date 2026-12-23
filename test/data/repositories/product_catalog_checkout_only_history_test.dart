import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/application/ports.dart';
import 'package:lista_compras_material/src/data/repositories/product_catalog_repository.dart';
import 'package:lista_compras_material/src/domain/classifications.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';

void main() {
  test(
    'scanning a product imports metadata and price without purchase history',
    () async {
      final repository = ProductCatalogRepository(_CatalogStorage());
      await repository.upsertFromLookupResult(
        const ProductLookupResult(
          source: ProductLookupSource.openFoodFacts,
          barcode: '7898067340404',
          name: 'Pão de alho Santa Massa 400g',
          unitPrice: 12,
        ),
      );
      expect(
        repository.allProducts().single.name,
        'Pão de alho Santa Massa 400g',
      );
      expect(repository.allProducts().single.priceHistory, isEmpty);
    },
  );

  test('editing catalog draft prices does not fabricate purchases', () async {
    final repository = ProductCatalogRepository(_CatalogStorage());
    for (final price in [10.0, 12.0, 11.0]) {
      await repository.upsertFromDraft(
        ShoppingItemDraft(
          name: 'Arroz',
          quantity: 1,
          unitPrice: price,
          category: ShoppingCategory.grocery,
        ),
      );
    }
    expect(repository.allProducts().single.priceHistory, isEmpty);
  });

  test(
    'external price observations are not imported as personal purchases',
    () async {
      final repository = ProductCatalogRepository(_CatalogStorage());
      await repository.upsertFromLookupResult(
        ProductLookupResult(
          source: ProductLookupSource.openFoodFacts,
          barcode: '7898067340404',
          name: 'Pão de alho Santa Massa 400g',
          unitPrice: 12,
          priceHistory: [
            PriceHistoryEntry(price: 12, recordedAt: DateTime(2026, 10, 14)),
          ],
        ),
      );
      expect(repository.allProducts().single.priceHistory, isEmpty);
    },
  );

  test(
    'catalog price without a history remains without a history on load',
    () async {
      final repository = ProductCatalogRepository(
        _CatalogStorage([
          CatalogProduct(
            id: 'rice',
            name: 'Arroz',
            category: ShoppingCategory.grocery,
            unitPrice: 10,
            updatedAt: DateTime(2026, 10, 15),
          ),
        ]),
      );
      await repository.load();
      expect(repository.allProducts().single.priceHistory, isEmpty);
    },
  );

  test(
    'replacing catalog metadata does not manufacture purchase history',
    () async {
      final repository = ProductCatalogRepository(_CatalogStorage());
      await repository.replaceAllProducts([
        CatalogProduct(
          id: 'rice',
          name: 'Arroz',
          category: ShoppingCategory.grocery,
          unitPrice: 10,
          updatedAt: DateTime(2026, 10, 15),
        ),
      ]);
      expect(repository.allProducts().single.priceHistory, isEmpty);
    },
  );

  test('loading catalog JSON with a price does not create an observation', () {
    final product = CatalogProduct.fromJson({
      'id': 'rice',
      'name': 'Arroz',
      'unitPrice': 10,
      'updatedAt': '2026-10-15T10:00:00.000',
      'priceHistory': [],
    });
    expect(product.unitPrice, 10);
    expect(product.priceHistory, isEmpty);
  });

  test(
    'loading open item JSON with a price does not create an observation',
    () {
      final item = ShoppingItem.fromJson({
        'id': 'rice',
        'name': 'Arroz',
        'quantity': 1,
        'unitPrice': 10,
        'priceHistory': [],
      });
      expect(item.unitPrice, 10);
      expect(item.priceHistory, isEmpty);
    },
  );

  test(
    'syncing an open list never records its changing draft prices',
    () async {
      final repository = ProductCatalogRepository(_CatalogStorage());
      for (final price in [10.0, 12.0, 11.0]) {
        await repository.ingestFromLists([_list(price: price)]);
      }
      expect(repository.allProducts().single.priceHistory, isEmpty);
    },
  );

  test(
    'closed list history uses closing time and excludes unpurchased items',
    () async {
      final repository = ProductCatalogRepository(_CatalogStorage());
      final closedAt = DateTime(2026, 10, 15, 12);
      await repository.ingestFromLists([
        _list(price: 10, closedAt: closedAt).copyWith(
          updatedAt: DateTime(2026, 10, 15, 15),
          items: const [
            ShoppingItem(
              id: 'rice',
              name: 'Arroz',
              quantity: 1,
              unitPrice: 10,
              isPurchased: true,
            ),
            ShoppingItem(id: 'milk', name: 'Leite', quantity: 1, unitPrice: 7),
          ],
        ),
      ]);
      final rice = repository.findByName('Arroz')!;
      expect(rice.priceHistory.single.recordedAt, closedAt);
      expect(repository.findByName('Leite')?.priceHistory ?? [], isEmpty);
    },
  );

  test(
    'different real purchases on one day survive reload and repeated sync',
    () async {
      final storage = _CatalogStorage();
      final repository = ProductCatalogRepository(storage);
      final purchases = [
        _list(id: 'morning', price: 10, closedAt: DateTime(2026, 10, 15, 9)),
        _list(id: 'noon', price: 12, closedAt: DateTime(2026, 10, 15, 12)),
        _list(id: 'evening', price: 10, closedAt: DateTime(2026, 10, 15, 18)),
      ];
      await repository.ingestFromLists(purchases);
      await repository.ingestFromLists(purchases);
      final reloaded = ProductCatalogRepository(storage);
      await reloaded.load();
      expect(
        reloaded.findByName('Arroz')!.priceHistory.map((entry) => entry.price),
        [10, 12, 10],
        reason: 'Loading must preserve the evening purchase at the old price',
      );
      await reloaded.ingestFromLists(purchases);
      final history = reloaded.findByName('Arroz')!.priceHistory;
      expect(history.map((entry) => entry.price), [10, 12, 10]);
      expect(
        history.map((entry) => entry.recordedAt),
        purchases.map((list) => list.closedAt),
      );
    },
  );
}

ShoppingListModel _list({
  String id = 'market',
  required double price,
  DateTime? closedAt,
}) {
  final updatedAt = closedAt ?? DateTime(2026, 10, 15, 8);
  return ShoppingListModel(
    id: id,
    name: 'Mercado',
    createdAt: DateTime(2026, 10, 15, 7),
    updatedAt: updatedAt,
    isClosed: closedAt != null,
    closedAt: closedAt,
    items: [
      ShoppingItem(
        id: 'rice',
        name: 'Arroz',
        quantity: 1,
        unitPrice: price,
        isPurchased: closedAt != null,
        category: ShoppingCategory.grocery,
      ),
    ],
  );
}

class _CatalogStorage implements ProductCatalogStorage {
  _CatalogStorage([this.products = const []]);
  List<CatalogProduct> products;
  @override
  Future<List<CatalogProduct>> loadProducts() async => [...products];
  @override
  Future<void> saveProducts(List<CatalogProduct> values) async =>
      products = [...values];
}
