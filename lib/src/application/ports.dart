import '../domain/classifications.dart';
import '../domain/models_and_utils.dart';
import '../domain/pantry.dart';

abstract class ShoppingListsStorage {
  Future<List<ShoppingListModel>> loadLists();

  Future<void> saveLists(List<ShoppingListModel> lists);
}

abstract class ProductCatalogStorage {
  Future<List<CatalogProduct>> loadProducts();

  Future<void> saveProducts(List<CatalogProduct> products);
}

abstract class PurchaseHistoryStorage {
  Future<List<CompletedPurchase>> loadHistory();

  Future<void> saveHistory(List<CompletedPurchase> history);
}

abstract class PantryStorage {
  Future<List<PantryItem>> loadItems();

  Future<void> saveItems(List<PantryItem> items);
}

abstract class SharedCatalogImportPreferences {
  Future<bool> loadAutoImportOwnedSharedLists();

  Future<void> saveAutoImportOwnedSharedLists(bool enabled);

  Future<bool> loadAutoImportAllSharedLists();

  Future<void> saveAutoImportAllSharedLists(bool enabled);

  Future<Set<String>> loadEnabledSharedListIds();

  Future<void> saveEnabledSharedListIds(Set<String> listIds);
}

abstract class ProductCatalogGateway {
  Future<void> load();

  List<CatalogProduct> allProducts();

  CatalogProduct? findByName(String rawName);

  CatalogProduct? findByBarcode(String? rawBarcode);

  List<String> suggestNames({String query = '', int limit = 20});

  Future<void> upsertFromDraft(ShoppingItemDraft draft);

  Future<void> upsertFromLookupResult(ProductLookupResult result);

  Future<void> ingestFromLists(Iterable<ShoppingListModel> lists);

  Future<void> replaceAllProducts(List<CatalogProduct> products);

  void dispose();
}

enum ProductLookupSource {
  cosmos,
  openFoodFacts,
  openProductsFacts,
  kodebar,
  gtin,
  localCatalog,
  notFound,
}

class ProductLookupResult {
  const ProductLookupResult({
    required this.source,
    required this.barcode,
    this.name,
    this.category,
    this.unitPrice,
    this.priceHistory = const [],
    this.photo,
    this.referencePrices = const [],
  });

  final ProductLookupSource source;
  final String barcode;
  final String? name;
  final ShoppingCategory? category;
  final double? unitPrice;
  final List<PriceHistoryEntry> priceHistory;
  final ProductPhoto? photo;
  final List<ProductPriceReference> referencePrices;

  bool get hasData => name != null || category != null || unitPrice != null;
}

abstract class ProductLookupService {
  Future<ProductLookupResult?> lookupByBarcode(String barcode);
}

abstract class ShoppingBackupService {
  Future<BackupExportResult> exportBackup(String payload);

  Future<String?> importBackup();
}

abstract class ShoppingReminderService {
  Future<void> initialize();

  Future<void> scheduleForList(ShoppingListModel list);

  Future<void> cancelForList(String listId);

  Future<void> notifyBudgetNearLimit(
    ShoppingListModel list, {
    required double budgetUsageRatio,
  });

  Future<void> notifySyncPending({
    required int pendingRecords,
    required bool hasNetworkConnection,
  });

  Future<void> syncFromLists(
    List<ShoppingListModel> lists, {
    bool reset = false,
  });
}

abstract class ShoppingHomeWidgetService {
  Future<void> updateSnapshot({
    required List<ShoppingListModel> lists,
    required List<PantryItem> pantryItems,
  });
}

class ShoppingVoiceRecognitionUpdate {
  const ShoppingVoiceRecognitionUpdate({
    required this.words,
    required this.isFinal,
  });

  final String words;
  final bool isFinal;
}

abstract class ShoppingVoiceRecognitionService {
  bool get isListening;

  Future<bool> initialize({
    required void Function(String message) onError,
    required void Function(String status) onStatus,
  });

  Future<void> startListening({
    required void Function(ShoppingVoiceRecognitionUpdate update) onResult,
    String localeId = 'pt_BR',
  });

  Future<void> stopListening();

  Future<void> cancelListening();
}
