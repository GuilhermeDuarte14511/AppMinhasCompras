import 'dart:math';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/utils/format_utils.dart';
import '../../domain/models_and_utils.dart';
import '../utils/app_modal.dart';

class ProductPhotoView extends StatefulWidget {
  const ProductPhotoView({
    super.key,
    required this.photo,
    required this.productName,
    this.imageProvider,
    this.compact = false,
  });
  final ProductPhoto photo;
  final String productName;
  final ImageProvider? imageProvider;
  final bool compact;

  @override
  State<ProductPhotoView> createState() => _ProductPhotoViewState();
}

class _ProductPhotoViewState extends State<ProductPhotoView> {
  bool _failed = false;
  int _attempt = 0;
  ImageProvider get _provider =>
      widget.imageProvider ?? NetworkImage(widget.photo.url);

  @override
  void didUpdateWidget(covariant ProductPhotoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo.url != widget.photo.url) _failed = false;
  }

  Widget _image({bool enlarged = false}) => Image(
    key: ValueKey(_attempt),
    image: _provider,
    fit: BoxFit.contain,
    semanticLabel: 'Embalagem de ${widget.productName}',
    errorBuilder: (_, _, _) {
      if (!enlarged && !_failed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _failed = true);
        });
      }
      return enlarged
          ? const Center(child: Text('Não foi possível carregar a foto.'))
          : const SizedBox.shrink();
    },
    frameBuilder: (_, child, frame, synchronous) => frame != null || synchronous
        ? child
        : const Center(
            child: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
  );

  Future<void> _expand() => showAppDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.productName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar foto',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: min(440, MediaQuery.sizeOf(context).height * .5),
                width: double.infinity,
                child: ColoredBox(
                  color: Colors.white,
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 3,
                    child: _image(enlarged: true),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _source(),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _source() => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      textStyle: const TextStyle(fontSize: 12),
    ),
    onPressed: () => launchUrl(
      Uri.parse(widget.photo.sourceUrl),
      mode: LaunchMode.externalApplication,
    ),
    child: Text('Foto: ${widget.photo.sourceName}'),
  );

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(
        child: TextButton.icon(
          onPressed: () async {
            await _provider.evict();
            if (mounted) {
              setState(() {
                _failed = false;
                _attempt++;
              });
            }
          },
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar carregar foto novamente'),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: 'Ampliar foto do produto',
            child: Semantics(
              button: true,
              label: 'Ampliar foto de ${widget.productName}',
              child: InkWell(
                onTap: _expand,
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: widget.compact ? 112 : 128,
                  height: widget.compact ? 80 : 108,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ColoredBox(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: _image(),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -4,
                        bottom: -4,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                            ),
                          ),
                          child: Icon(
                            Icons.zoom_in,
                            size: 17,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          _source(),
        ],
      ),
    );
  }
}

class ProductReferencePrices extends StatelessWidget {
  const ProductReferencePrices({
    super.key,
    required this.prices,
    this.showEmptyState = false,
  });
  final List<ProductPriceReference> prices;
  final bool showEmptyState;

  @override
  Widget build(BuildContext context) {
    if (prices.isEmpty && !showEmptyState) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 32),
        Text('Referências do Open Prices', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          'Preços colaborativos; não entram no seu histórico. Confira a data e o local na fonte.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (prices.isEmpty)
          Text(
            'Nenhuma referência disponível para este código.',
            style: theme.textTheme.bodySmall,
          ),
        for (final reference in prices)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatCurrency(reference.price),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        reference.pricePer == 'KILOGRAM'
                            ? 'Preço por kg'
                            : reference.pricePer == 'UNIT'
                            ? 'Preço por unidade'
                            : 'Unidade não informada',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        'Registrado em ${formatShortDate(reference.observedAt)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(reference.sourceUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Ver fonte'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
