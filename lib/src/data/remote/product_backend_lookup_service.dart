import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../application/ports.dart';
import '../../domain/classifications.dart';
import '../../domain/models_and_utils.dart';
import 'cosmos_backend_product_lookup_service.dart' show hasValidGtinCheckDigit;
import 'imported_product_name.dart';

typedef ProductBackendLookup = Future<Object?> Function(String barcode);

class ProductBackendLookupService implements ProductLookupService {
  ProductBackendLookupService({ProductBackendLookup? lookup})
    : _lookup = lookup ?? _callBackend;
  final ProductBackendLookup _lookup;

  @override
  Future<ProductLookupResult?> lookupByBarcode(String barcode) async {
    final gtin = sanitizeBarcode(barcode);
    if (gtin == null || !hasValidGtinCheckDigit(gtin)) return null;
    try {
      final response = await _lookup(gtin);
      if (response is! Map || response['product'] is! Map) return null;
      final p = response['product'] as Map;
      if (p['gtin'] != gtin || p['name'] is! String) return null;
      final source = switch (p['source']) {
        'openFoodFacts' => ProductLookupSource.openFoodFacts,
        'openProductsFacts' => ProductLookupSource.openProductsFacts,
        'kodebar' => ProductLookupSource.kodebar,
        'gtin' => ProductLookupSource.gtin,
        _ => null,
      };
      if (source == null) return null;
      return ProductLookupResult(
        source: source,
        barcode: gtin,
        name: buildImportedProductName(
          p['name'] as String,
          brands: p['brand'] as String?,
          quantity: p['quantity'] as String?,
        ),
        category: ShoppingCategory.values
            .where((c) => c.key == p['categoryKey'])
            .firstOrNull,
        photo: ProductPhoto.fromJson(p['photo']),
        referencePrices: parseProductPriceReferences(p['referencePrices']),
      );
    } catch (error) {
      debugPrint(
        '[ProductLookup] Consulta indisponível (${error is FirebaseFunctionsException ? error.code : 'network'}).',
      );
      return null;
    }
  }

  static Future<Object?> _callBackend(String gtin) async {
    if (FirebaseAuth.instance.currentUser == null) return null;
    final result =
        await FirebaseFunctions.instanceFor(region: 'southamerica-east1')
            .httpsCallable(
              'lookupProduct',
              options: HttpsCallableOptions(
                timeout: const Duration(seconds: 45),
              ),
            )
            .call<Object?>({'gtin': gtin});
    return result.data;
  }
}
