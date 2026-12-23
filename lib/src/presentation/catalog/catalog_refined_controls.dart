part of 'catalog_controls.dart';

class _RefinedCatalogControls extends StatelessWidget {
  const _RefinedCatalogControls(this.c);
  final CatalogControls c;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const sorts = {
      CatalogSortOption.updatedAt: 'Atualização',
      CatalogSortOption.name: 'Nome',
      CatalogSortOption.usage: 'Mais frequentes',
      CatalogSortOption.price: 'Preço',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!c.batchMode) ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final create = FilledButton.icon(
                  onPressed: c.onCreate,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Cadastrar produto'),
                );
                if (constraints.maxWidth < 420) {
                  return create;
                }
                return Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${formatCountLabel(c.products.length, 'produto', 'produtos')} no seu catálogo',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    create,
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: c.controller,
                  style: theme.textTheme.bodyMedium,
                  decoration: InputDecoration(
                    hintText: 'Buscar produto, categoria ou código...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: c.controller.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpar busca',
                            onPressed: c.controller.clear,
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerLowest,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                ),
              ),
              if (!c.batchMode) ...[
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Ler código de barras',
                  onPressed: c.onScan,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          ExpansionTile(
            key: const PageStorageKey('catalog_filters'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            visualDensity: VisualDensity.compact,
            minTileHeight: 48,
            title: Text('Filtrar produtos', style: theme.textTheme.bodyMedium),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: PopupMenuButton<String>(
                  tooltip: 'Filtrar categoria',
                  onSelected: (key) => c.onCategory(
                    key.isEmpty
                        ? null
                        : ShoppingCategory.values.firstWhere(
                            (v) => v.key == key,
                          ),
                  ),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: '',
                      key: const ValueKey('catalog_category_all'),
                      child: const Text('Todas as categorias'),
                    ),
                    for (final category in ShoppingCategory.values)
                      CheckedPopupMenuItem(
                        value: category.key,
                        key: ValueKey('catalog_category_${category.key}'),
                        checked: c.category == category,
                        child: Text(category.label),
                      ),
                  ],
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.category_outlined, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              c.category?.label ?? 'Todas as categorias',
                            ),
                          ),
                          const Icon(Icons.expand_more, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Com código de barras'),
                value: c.onlyWithBarcode,
                onChanged: (value) => c.onBarcode(value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sem preço'),
                value: c.priceFilter == CatalogPriceFilter.withoutPrice,
                onChanged: (value) => c.onPrice(
                  value == true
                      ? CatalogPriceFilter.withoutPrice
                      : CatalogPriceFilter.all,
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              if (c.hasFilters)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: c.onClear,
                    child: const Text('Limpar filtros'),
                  ),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatCountLabel(c.visibleCount, 'produto', 'produtos')} ${c.visibleCount == 1 ? 'exibido' : 'exibidos'}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              PopupMenuButton<CatalogSortOption>(
                tooltip: 'Ordenar catálogo',
                onSelected: c.onSort,
                itemBuilder: (_) => [
                  for (final sort in CatalogSortOption.values)
                    CheckedPopupMenuItem(
                      value: sort,
                      checked: c.sort == sort,
                      child: Text(sorts[sort]!),
                    ),
                ],
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(sorts[c.sort]!, style: theme.textTheme.bodySmall),
                        const SizedBox(width: 5),
                        const Icon(Icons.expand_more, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
