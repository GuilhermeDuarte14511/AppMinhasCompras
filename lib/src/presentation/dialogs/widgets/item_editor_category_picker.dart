import 'package:flutter/material.dart';

import '../../../domain/classifications.dart';
import '../../extensions/classification_ui_extensions.dart';

class ItemEditorCategoryPicker extends StatefulWidget {
  const ItemEditorCategoryPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final ShoppingCategory value;
  final ValueChanged<ShoppingCategory> onChanged;

  @override
  State<ItemEditorCategoryPicker> createState() =>
      _ItemEditorCategoryPickerState();
}

class _ItemEditorCategoryPickerState extends State<ItemEditorCategoryPicker> {
  static final List<ShoppingCategory> _orderedCategories = <ShoppingCategory>{
    ShoppingCategory.grocery,
    ShoppingCategory.produce,
    ShoppingCategory.dairy,
    ShoppingCategory.bakery,
    ShoppingCategory.meat,
    ShoppingCategory.cleaning,
    ShoppingCategory.beverages,
    ShoppingCategory.personalCare,
    ...ShoppingCategory.values,
  }.toList(growable: false);

  final TextEditingController _searchController = TextEditingController();
  bool _expanded = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() {
      _expanded = !_expanded;
      if (!_expanded) {
        _query = '';
        _searchController.clear();
      }
    });
  }

  void _select(ShoppingCategory category) {
    setState(() {
      _expanded = false;
      _query = '';
      _searchController.clear();
    });
    widget.onChanged(category);
  }

  String _searchKey(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final media = MediaQuery.maybeOf(context);
    final availableHeight = media == null
        ? 240.0
        : (media.size.height - media.viewInsets.bottom - 200)
              .clamp(48.0, 240.0);
    final disableAnimations = media?.disableAnimations ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180);

    final filteredCategories = _query.trim().isEmpty
        ? _orderedCategories
        : _orderedCategories
              .where(
                (category) =>
                    _searchKey(category.label).contains(_searchKey(_query)),
              )
              .toList(growable: false);

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            label: 'Categoria: ${widget.value.label}. Alterar categoria',
            child: InkWell(
              key: const ValueKey('item_category_picker'),
              onTap: _toggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(widget.value.icon, size: 21, color: colors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Categoria', style: theme.textTheme.bodySmall),
                          Text(
                            widget.value.label,
                            style: theme.textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _expanded ? 'Fechar' : 'Alterar',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: duration,
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 20,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Flexible(
            fit: FlexFit.loose,
            child: AnimatedSize(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: !_expanded
                  ? const SizedBox.shrink()
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                            child: TextField(
                              controller: _searchController,
                              decoration: const InputDecoration(
                                labelText: 'Buscar categoria',
                                hintText: 'Ex.: limpeza, padaria…',
                                prefixIcon: Icon(Icons.search_rounded),
                                isDense: true,
                              ),
                              onChanged: (value) =>
                                  setState(() => _query = value),
                            ),
                          ),
                          if (filteredCategories.isEmpty)
                            const Padding(
                              padding: EdgeInsets.fromLTRB(12, 8, 12, 16),
                              child: Text(
                                'Nenhuma categoria encontrada. Tente outro nome.',
                              ),
                            )
                          else
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: availableHeight,
                              ),
                              child: ListView.builder(
                                shrinkWrap: true,
                                padding: const EdgeInsets.only(bottom: 6),
                                itemCount: filteredCategories.length,
                                itemBuilder: (context, index) {
                                  final category = filteredCategories[index];
                                  final selected = category == widget.value;
                                  return ListTile(
                                    key: ValueKey(
                                      'item_category_${category.key}',
                                    ),
                                    selected: selected,
                                    selectedTileColor:
                                        colors.secondaryContainer,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    minTileHeight: 48,
                                    leading: Icon(category.icon, size: 22),
                                    title: Text(category.label),
                                    trailing: selected
                                        ? const Icon(Icons.check_rounded)
                                        : null,
                                    onTap: () => _select(category),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
