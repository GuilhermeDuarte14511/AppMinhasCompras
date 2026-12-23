import 'package:flutter/material.dart';

import '../../domain/classifications.dart';
import '../../domain/models_and_utils.dart';

part 'catalog_refined_controls.dart';

enum CatalogSortOption { updatedAt, name, usage, price }

enum CatalogPriceFilter { all, withoutPrice }

class CatalogControls extends StatelessWidget {
  const CatalogControls({
    super.key,
    required this.controller,
    required this.products,
    required this.category,
    required this.sort,
    required this.priceFilter,
    required this.onlyWithBarcode,
    required this.hasFilters,
    required this.onCategory,
    required this.onSort,
    required this.onPrice,
    required this.onBarcode,
    required this.onClear,
    required this.onCreate,
    required this.onScan,
    required this.visibleCount,
    required this.batchMode,
  });
  final TextEditingController controller;
  final List<CatalogProduct> products;
  final ShoppingCategory? category;
  final CatalogSortOption sort;
  final CatalogPriceFilter priceFilter;
  final bool onlyWithBarcode, hasFilters, batchMode;
  final int visibleCount;
  final ValueChanged<ShoppingCategory?> onCategory;
  final ValueChanged<CatalogSortOption> onSort;
  final ValueChanged<CatalogPriceFilter> onPrice;
  final ValueChanged<bool> onBarcode;
  final VoidCallback onClear, onCreate, onScan;

  @override
  Widget build(BuildContext context) => _RefinedCatalogControls(this);
}
