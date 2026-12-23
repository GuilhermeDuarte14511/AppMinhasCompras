import 'package:flutter/material.dart';

import '../../core/utils/format_utils.dart';
import '../../domain/classifications.dart';
import '../../domain/models_and_utils.dart';

part 'catalog_refined_row.dart';

enum CatalogProductAction { addToPantry, edit, updatePrice, delete }

class CatalogProductRow extends StatelessWidget {
  const CatalogProductRow({
    super.key,
    required this.product,
    required this.batchMode,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onAction,
  });
  final CatalogProduct product;
  final bool batchMode, selected;
  final VoidCallback onTap, onLongPress;
  final ValueChanged<CatalogProductAction> onAction;

  @override
  Widget build(BuildContext context) => _RefinedCatalogRow(this);
}
