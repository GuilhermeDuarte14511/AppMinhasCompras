String? buildImportedProductName(
  String? name, {
  String? brands,
  String? quantity,
}) {
  if (name == null) {
    return null;
  }
  var result = name.replaceAll(RegExp(r'\s+'), ' ').trim();
  final packageSize = _compactPackageSize(quantity ?? '');
  // Move an existing package suffix after the brand, rather than repeat it.
  if (packageSize.isNotEmpty) {
    final quantityPattern = packageSize
        .split('')
        .map(RegExp.escape)
        .join(r'\s*');
    final suffix = RegExp(
      '\\s+$quantityPattern'
      r'$',
      caseSensitive: false,
    );
    result = result.replaceFirst(suffix, '').trim();
  }
  for (final rawBrand in (brands ?? '').split(',')) {
    final brand = rawBrand.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (brand.isNotEmpty && !_containsNamePart(result, brand)) {
      result = '$result $brand';
    }
  }
  if (packageSize.isNotEmpty && !_containsNamePart(result, packageSize)) {
    result = '$result $packageSize';
  }
  return result;
}

String _compactPackageSize(String value) => value
    .trim()
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAllMapped(
      RegExp(r'(\d)\s+(kg|mg|g|ml|cl|dl|l)\b', caseSensitive: false),
      (match) => '${match[1]}${match[2]}',
    );

bool _containsNamePart(String name, String part) {
  String normalize(String value) => _compactPackageSize(value)
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim();

  return ' ${normalize(name)} '.contains(' ${normalize(part)} ');
}
