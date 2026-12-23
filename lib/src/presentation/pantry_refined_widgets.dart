part of 'pantry_page.dart';

class _PantryFilters extends StatelessWidget {
  const _PantryFilters({
    required this.items,
    required this.selected,
    required this.onChanged,
  });
  final List<PantryItem> items;
  final PantryStockStatus? selected;
  final ValueChanged<PantryStockStatus?> onChanged;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final status in <PantryStockStatus?>[
          null,
          ...PantryStockStatus.values,
        ])
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: selected == status
                        ? Theme.of(context).colorScheme.primary
                        : Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: TextButton(
                key: ValueKey('pantry_filter_${status?.key ?? 'all'}'),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onChanged(status);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  minimumSize: const Size(0, 48),
                  foregroundColor: selected == status
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                child: Text(
                  '${status?.label ?? 'Todos'} (${status == null ? items.length : items.where((p) => p.status == status).length})',
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _CompactPantryOverview extends StatelessWidget {
  const _CompactPantryOverview(this.items);
  final List<PantryItem> items;
  @override
  Widget build(BuildContext context) {
    final restock = items.where((p) => p.needsRestock).length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${formatCountLabel(items.length, 'produto', 'produtos')} acompanhados em casa.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text(
            restock == 0
                ? 'Tudo em dia com a despensa.'
                : '${formatCountLabel(restock, 'produto', 'produtos')} ${restock == 1 ? 'precisa' : 'precisam'} de reposição.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _CompactPantryRow extends StatelessWidget {
  const _CompactPantryRow(this.c);
  final _PantryItemRow c;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), item = c.item;
    return Padding(
      key: ValueKey('pantry_item_${item.id}'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${item.category.label}${item.unitPrice != null ? ' · ${formatCurrency(item.unitPrice!)}' : ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remover ${item.name} da despensa',
                onPressed: c.onRemove,
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              GestureDetector(
                onLongPress: c.onStatusTap,
                child: PopupMenuButton<PantryStockStatus>(
                  tooltip: 'Alterar estado de ${item.name}',
                  initialValue: item.status,
                  onSelected: (status) {
                    HapticFeedback.selectionClick();
                    c.onStatusSelected(status);
                  },
                  itemBuilder: (_) => [
                    for (final status in PantryStockStatus.values)
                      PopupMenuItem(
                        key: ValueKey('pantry_status_${item.id}_${status.key}'),
                        value: status,
                        child: Text(status.label),
                      ),
                  ],
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: item.status == PantryStockStatus.inStock
                          ? theme.colorScheme.primaryContainer.withValues(
                              alpha: .35,
                            )
                          : Colors.transparent,
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.status.label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: item.status == PantryStockStatus.outOfStock
                                ? theme.colorScheme.error
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.expand_more, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
              if (c.onAddToList != null)
                TextButton.icon(
                  onPressed: c.onAddToList,
                  icon: const Icon(Icons.playlist_add_rounded, size: 18),
                  label: const Text('Adicionar à lista'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
