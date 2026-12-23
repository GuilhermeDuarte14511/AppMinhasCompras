part of 'catalog_product_row.dart';

class _RefinedCatalogRow extends StatelessWidget {
  const _RefinedCatalogRow(this.c);
  final CatalogProductRow c;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), colors = theme.colorScheme, p = c.product;
    return Material(
      color: c.selected
          ? theme.colorScheme.primaryContainer
          : Colors.transparent,
      child: InkWell(
        onTap: c.onTap,
        onLongPress: c.onLongPress,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
          child: Row(
            children: [
              if (c.batchMode)
                Checkbox(value: c.selected, onChanged: (_) => c.onTap()),
              if (p.photo != null)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 38,
                      height: 48,
                      child: ColoredBox(
                        color: colors.surfaceContainerLow,
                        child: Image.network(
                          p.photo!.url,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Center(
                            child: Icon(
                              Icons.image_not_supported_outlined,
                              size: 18,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${p.category.label}${p.barcode?.isNotEmpty == true ? ' · ${p.barcode}' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                p.unitPrice == null ? 'Sem preço' : formatCurrency(p.unitPrice!),
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.right,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (!c.batchMode)
                PopupMenuButton<CatalogProductAction>(
                  tooltip: 'Ações do produto',
                  onSelected: c.onAction,
                  icon: const Icon(Icons.more_horiz, size: 20),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: CatalogProductAction.addToPantry,
                      child: Text('Adicionar à despensa'),
                    ),
                    PopupMenuItem(
                      value: CatalogProductAction.edit,
                      child: Text('Editar produto'),
                    ),
                    PopupMenuItem(
                      value: CatalogProductAction.updatePrice,
                      child: Text('Atualizar preço'),
                    ),
                    PopupMenuItem(
                      value: CatalogProductAction.delete,
                      child: Text('Excluir produto'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
