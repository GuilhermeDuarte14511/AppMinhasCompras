class ProductPhoto {
  const ProductPhoto({
    required this.url,
    required this.sourceName,
    required this.sourceUrl,
  });
  final String url;
  final String sourceName;
  final String sourceUrl;

  static ProductPhoto? fromJson(Object? value) {
    if (value is! Map) return null;
    final url = value['url'];
    final sourceName = value['sourceName'];
    final sourceUrl = value['sourceUrl'];
    if (url is! String ||
        sourceName is! String ||
        sourceUrl is! String ||
        sourceName.trim().isEmpty ||
        sourceName.length > 80 ||
        !_validHttps(url) ||
        !_validHttps(sourceUrl)) {
      return null;
    }
    final host = Uri.parse(url).host;
    if (!const [
          'images.openfoodfacts.org',
          'images.openproductsfacts.org',
          'images.openbeautyfacts.org',
          'images.openpetfoodfacts.org',
          'firebasestorage.googleapis.com',
          'kodebar.korvensistemas.com.br',
          'gtin.rscsistemas.com.br',
        ].contains(host) &&
        !RegExp(r'^pub-[a-z0-9-]+\.r2\.dev$').hasMatch(host)) {
      return null;
    }
    return ProductPhoto(url: url, sourceName: sourceName, sourceUrl: sourceUrl);
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    'sourceName': sourceName,
    'sourceUrl': sourceUrl,
  };
}

class ProductPriceReference {
  const ProductPriceReference({
    required this.price,
    required this.observedAt,
    required this.sourceUrl,
    this.pricePer,
  });
  final double price;
  final DateTime observedAt;
  final String sourceUrl;
  final String? pricePer;

  static ProductPriceReference? fromJson(Object? value) {
    if (value is! Map || value['currency'] != 'BRL') return null;
    final price = value['price'];
    final date = value['observedAt'];
    final source = value['sourceUrl'];
    if (price is! num ||
        !price.isFinite ||
        price <= 0 ||
        price > 1000000 ||
        date is! String ||
        source is! String ||
        !_validHttps(source) ||
        Uri.parse(source).host != 'prices.openfoodfacts.org') {
      return null;
    }
    final observedAt = DateTime.tryParse(date);
    if (observedAt == null ||
        observedAt.isAfter(DateTime.now().add(const Duration(days: 1)))) {
      return null;
    }
    return ProductPriceReference(
      price: price.toDouble(),
      observedAt: observedAt,
      sourceUrl: source,
      pricePer: value['pricePer'] == 'UNIT' || value['pricePer'] == 'KILOGRAM'
          ? value['pricePer'] as String
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'price': price,
    'currency': 'BRL',
    'observedAt': observedAt.toIso8601String().substring(0, 10),
    'sourceUrl': sourceUrl,
    'pricePer': pricePer,
  };
}

List<ProductPriceReference> parseProductPriceReferences(Object? value) =>
    value is List
    ? value
          .map(ProductPriceReference.fromJson)
          .whereType<ProductPriceReference>()
          .take(3)
          .toList(growable: false)
    : const [];

bool _validHttps(String value) {
  final uri = Uri.tryParse(value);
  return value.length <= 2048 &&
      uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty &&
      !uri.hasPort;
}
