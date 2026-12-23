import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lista_compras_material/src/data/remote/open_food_facts_product_lookup_service.dart';

void main() {
  const barcode = '7898067340404';

  Future<String?> importedName(Map<String, Object?> product) async {
    final service = OpenFoodFactsProductLookupService(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v2/product/$barcode.json');
        return http.Response.bytes(
          utf8.encode(jsonEncode({'status': 1, 'product': product})),
          200,
        );
      }),
    );
    return (await service.lookupByBarcode(barcode))?.name;
  }

  test('imports product name with brand and package quantity', () async {
    final name = await importedName({
      'product_name': 'Garlic bread',
      'product_name_pt': 'Pão de alho',
      'brands': 'Santa Massa',
      'quantity': '400 g',
    });

    expect(name, 'Pão de alho Santa Massa 400g');
  });

  test('does not duplicate brand or package already present in name', () async {
    final name = await importedName({
      'product_name': 'Pão de alho Santa Massa 400g',
      'brands': 'Santa Massa',
      'quantity': '400 g',
    });

    expect(name, 'Pão de alho Santa Massa 400g');
  });

  test('places a missing brand before an existing package suffix', () async {
    final name = await importedName({
      'product_name': 'Pão de alho 400 g',
      'brands': 'Santa Massa',
      'quantity': '400g',
    });

    expect(name, 'Pão de alho Santa Massa 400g');
  });

  test(
    'ignores case and accents when checking for an existing brand',
    () async {
      final name = await importedName({
        'product_name': 'Leite condensado NESTLE',
        'brands': 'Nestlé',
        'quantity': '395 g',
      });

      expect(name, 'Leite condensado NESTLE 395g');
    },
  );

  test('does not treat a partial word as the complete brand', () async {
    final name = await importedName({
      'product_name': 'Leite Integral',
      'brands': 'Integralmedica',
      'quantity': '1 L',
    });

    expect(name, 'Leite Integral Integralmedica 1L');
  });

  test('does not repeat a brand in a list of brands', () async {
    final name = await importedName({
      'product_name': 'Leite Ninho',
      'brands': 'Nestlé, Ninho, Nestlé',
      'quantity': '400 g',
    });

    expect(name, 'Leite Ninho Nestlé 400g');
  });

  test('keeps the available name when brand and quantity are absent', () async {
    expect(await importedName({'product_name': 'Pão de alho'}), 'Pão de alho');
  });

  test(
    'keeps brand fallback without inventing a product description',
    () async {
      expect(await importedName({'brands': 'Santa Massa'}), 'Santa Massa');
    },
  );

  test('preserves decimal package size without changing its value', () async {
    final name = await importedName({
      'product_name': 'Suco',
      'brands': 'Marca Exemplo',
      'quantity': '1,5 L',
    });

    expect(name, 'Suco Marca Exemplo 1,5L');
  });

  test('Open Products Facts also imports brand and package size', () async {
    final service = OpenProductsFactsProductLookupService(
      client: MockClient((request) async {
        expect(request.url.queryParameters['fields'], contains('quantity'));
        expect(request.url.host, 'world.openproductsfacts.org');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'status': 1,
              'product': {
                'product_name': 'Detergente neutro',
                'brands': 'Ypê',
                'quantity': '500 ml',
              },
            }),
          ),
          200,
        );
      }),
    );

    expect(
      (await service.lookupByBarcode(barcode))?.name,
      'Detergente neutro Ypê 500ml',
    );
  });
}
