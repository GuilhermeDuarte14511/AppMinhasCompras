import 'package:flutter_test/flutter_test.dart';
import 'package:lista_compras_material/src/application/ports.dart';
import 'package:lista_compras_material/src/application/store_and_services.dart';
import 'package:lista_compras_material/src/data/repositories/product_catalog_repository.dart';
import 'package:lista_compras_material/src/data/services/home_widget_service.dart';
import 'package:lista_compras_material/src/data/services/reminder_service.dart';
import 'package:lista_compras_material/src/domain/classifications.dart';
import 'package:lista_compras_material/src/domain/models_and_utils.dart';

void main() {
  test(
    'creating an open list from imported drafts leaves price histories empty',
    () async {
      final store = _store();
      addTearDown(store.dispose);
      await store.load();
      final list = await store.createListFromDrafts(
        name: 'Mercado',
        drafts: const [
          ShoppingItemDraft(
            name: 'Arroz',
            quantity: 1,
            unitPrice: 10,
            category: ShoppingCategory.grocery,
          ),
        ],
      );
      expect(list.items.single.priceHistory, isEmpty);
      expect(store.catalogProducts.single.priceHistory, isEmpty);
      expect(store.purchaseHistory, isEmpty);
    },
  );

  test(
    'repeated barcode scans do not record unconfirmed purchase prices',
    () async {
      final store = _store(lookup: const _FoundProduct());
      addTearDown(store.dispose);
      await store.load();
      await store.lookupProductByBarcode('7898067340404');
      await store.lookupProductByBarcode('7898067340404');
      expect(store.catalogProducts.single.priceHistory, isEmpty);
      expect(store.purchaseHistory, isEmpty);
    },
  );

  test(
    'editing a list records only the final bought price upon closing',
    () async {
      final store = _store();
      addTearDown(store.dispose);
      await store.load();
      final initial = await store.createList(name: 'Mercado');
      for (final price in [10.0, 12.0, 11.0]) {
        await store.upsertList(
          initial.copyWith(
            updatedAt: DateTime(2026, 10, 15, 8),
            items: [
              ShoppingItem(
                id: 'rice',
                name: 'Arroz',
                quantity: 1,
                unitPrice: price,
                isPurchased: true,
              ),
            ],
          ),
        );
      }
      expect(store.catalogProducts.single.priceHistory, isEmpty);
      final closed = await store.finalizeList(initial.id);
      final history = store.catalogProducts.single.priceHistory;
      expect(history, hasLength(1));
      expect(history.single.price, 11);
      expect(history.single.recordedAt, closed!.closedAt);
      await store.finalizeList(initial.id);
      expect(store.catalogProducts.single.priceHistory, hasLength(1));
      expect(store.purchaseHistory, hasLength(1));
    },
  );

  test(
    'closing and reloading retains the exact recorded price and does not add another',
    () async {
      final lists = _Lists();
      final catalog = _Catalog();
      final purchases = _Purchases();
      final store = _store(
        lists: lists,
        catalog: catalog,
        purchases: purchases,
      );
      addTearDown(store.dispose);
      await store.load();
      final open = await store.createList(name: 'Mercado');
      await store.upsertList(
        open.copyWith(
          items: const [
            ShoppingItem(
              id: 'rice',
              name: 'Arroz',
              quantity: 1,
              unitPrice: 11,
              isPurchased: true,
            ),
          ],
        ),
        ingestCatalog: false,
      );
      final closed = await store.finalizeList(open.id);
      final recordedAt =
          store.catalogProducts.single.priceHistory.single.recordedAt;
      expect(recordedAt, closed!.closedAt);

      final restored = _store(
        lists: lists,
        catalog: catalog,
        purchases: purchases,
      );
      addTearDown(restored.dispose);
      await restored.load();
      await restored.upsertList(restored.findById(open.id)!);
      await restored.finalizeList(open.id);
      expect(restored.catalogProducts.single.priceHistory, hasLength(1));
      expect(
        restored.catalogProducts.single.priceHistory.single.recordedAt,
        recordedAt,
      );
      expect(restored.purchaseHistory, hasLength(1));
    },
  );
}

ShoppingListsStore _store({
  _Lists? lists,
  _Catalog? catalog,
  _Purchases? purchases,
  ProductLookupService? lookup,
}) => ShoppingListsStore(
  lists ?? _Lists(),
  reminderService: const NoopShoppingReminderService(),
  productCatalog: ProductCatalogRepository(catalog ?? _Catalog()),
  historyStorage: purchases ?? _Purchases(),
  lookupService: lookup ?? const _NoProduct(),
  homeWidgetService: const NoopShoppingHomeWidgetService(),
);

class _Lists implements ShoppingListsStorage {
  List<ShoppingListModel> values = [];
  @override
  Future<List<ShoppingListModel>> loadLists() async => [...values];
  @override
  Future<void> saveLists(List<ShoppingListModel> lists) async =>
      values = [...lists];
}

class _Catalog implements ProductCatalogStorage {
  List<CatalogProduct> values = [];
  @override
  Future<List<CatalogProduct>> loadProducts() async => [...values];
  @override
  Future<void> saveProducts(List<CatalogProduct> products) async =>
      values = [...products];
}

class _Purchases implements PurchaseHistoryStorage {
  List<CompletedPurchase> values = [];
  @override
  Future<List<CompletedPurchase>> loadHistory() async => [...values];
  @override
  Future<void> saveHistory(List<CompletedPurchase> history) async =>
      values = [...history];
}

class _NoProduct implements ProductLookupService {
  const _NoProduct();
  @override
  Future<ProductLookupResult?> lookupByBarcode(String barcode) async => null;
}

class _FoundProduct implements ProductLookupService {
  const _FoundProduct();
  @override
  Future<ProductLookupResult?> lookupByBarcode(String barcode) async =>
      ProductLookupResult(
        source: ProductLookupSource.openFoodFacts,
        barcode: barcode,
        name: 'Pão de alho Santa Massa 400g',
        unitPrice: 12,
      );
}
