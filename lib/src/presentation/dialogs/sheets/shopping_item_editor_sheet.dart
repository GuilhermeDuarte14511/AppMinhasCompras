import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../application/ports.dart';
import '../../../core/utils/format_utils.dart';
import '../../../domain/classifications.dart';
import '../../../domain/models_and_utils.dart';
import '../../../domain/product_price_analysis.dart';
import '../widgets/item_editor_theme.dart';
import '../widgets/item_editor_category_picker.dart';
import '../../utils/app_modal.dart';
import '../../utils/item_price_insight.dart';
import '../../widgets/product_photo.dart';
import '../widgets/brl_currency_input_formatter.dart';
import '../widgets/item_editor_support_widgets.dart';
import 'barcode_scanner_sheet.dart';
import 'pending_drafts_review_sheet.dart';

enum ShoppingItemEditorMode { listItem, catalogProduct }

Future<ShoppingItemDraft?> showShoppingItemEditorSheet(
  BuildContext context, {
  ShoppingItem? existingItem,
  Set<String> blockedNormalizedNames = const <String>{},
  List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
  Future<ProductLookupResult> Function(String barcode)? onLookupBarcode,
  Future<CatalogProduct?> Function(String name)? onLookupCatalogByName,
  ShoppingItemEditorMode mode = ShoppingItemEditorMode.listItem,
  bool startBarcodeScan = false,
}) {
  return showAppModalBottomSheet<ShoppingItemDraft>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF20231E)
        : const Color(0xFFFBF9F3),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 500),
    builder: (context) {
      return _ShoppingItemEditorSheet(
        existingItem: existingItem,
        blockedNormalizedNames: blockedNormalizedNames,
        catalogProducts: catalogProducts,
        onLookupBarcode: onLookupBarcode,
        onLookupCatalogByName: onLookupCatalogByName,
        mode: mode,
        allowMultiple: false,
        startBarcodeScan: startBarcodeScan,
      );
    },
  );
}

Future<List<ShoppingItemDraft>?> showShoppingItemsEditorSheet(
  BuildContext context, {
  Set<String> blockedNormalizedNames = const <String>{},
  List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
  Future<ProductLookupResult> Function(String barcode)? onLookupBarcode,
  Future<CatalogProduct?> Function(String name)? onLookupCatalogByName,
}) {
  return showAppModalBottomSheet<List<ShoppingItemDraft>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF20231E)
        : const Color(0xFFFBF9F3),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 500),
    builder: (context) {
      return _ShoppingItemEditorSheet(
        existingItem: null,
        blockedNormalizedNames: blockedNormalizedNames,
        catalogProducts: catalogProducts,
        onLookupBarcode: onLookupBarcode,
        onLookupCatalogByName: onLookupCatalogByName,
        mode: ShoppingItemEditorMode.listItem,
        allowMultiple: true,
      );
    },
  );
}

class _ShoppingItemEditorSheet extends StatefulWidget {
  const _ShoppingItemEditorSheet({
    required this.existingItem,
    required this.blockedNormalizedNames,
    required this.catalogProducts,
    required this.onLookupBarcode,
    required this.onLookupCatalogByName,
    required this.mode,
    required this.allowMultiple,
    this.startBarcodeScan = false,
  });

  final ShoppingItem? existingItem;
  final Set<String> blockedNormalizedNames;
  final List<CatalogProduct> catalogProducts;
  final Future<ProductLookupResult> Function(String barcode)? onLookupBarcode;
  final Future<CatalogProduct?> Function(String name)? onLookupCatalogByName;
  final ShoppingItemEditorMode mode;
  final bool allowMultiple;
  final bool startBarcodeScan;

  @override
  State<_ShoppingItemEditorSheet> createState() =>
      _ShoppingItemEditorSheetState();
}

class _ShoppingItemEditorSheetState extends State<_ShoppingItemEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currencyFormatter = BrlCurrencyInputFormatter(
    formatter: NumberFormat.decimalPatternDigits(
      locale: 'pt_BR',
      decimalDigits: 2,
    ),
  );

  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  final FocusNode _nameFocusNode = FocusNode();
  late ShoppingCategory _selectedCategory;
  bool _isLookingUpBarcode = false;
  bool _isLookingUpCatalog = false;
  bool _isApplyingCatalogProduct = false;
  bool _lookupMissingPrice = false;
  late bool _isPurchased;
  String? _lookupFeedback;
  CatalogProduct? _catalogMatch;
  ProductPhoto? _photo;
  String? _photoBarcode;
  int _photoRequest = 0;
  bool _loadingPhoto = false;
  List<ProductPriceReference> _referencePrices = const [];
  final List<ShoppingItemDraft> _pendingDrafts = <ShoppingItemDraft>[];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingItem?.name ?? '',
    );
    _barcodeController = TextEditingController(
      text: widget.existingItem?.barcode ?? '',
    );
    _quantityController = TextEditingController(
      text: widget.existingItem?.quantity.toString() ?? '1',
    );
    _priceController = TextEditingController(
      text: widget.existingItem == null
          ? ''
          : _currencyFormatter.formatValue(widget.existingItem!.unitPrice),
    );
    _selectedCategory =
        widget.existingItem?.category ?? ShoppingCategory.grocery;
    _isPurchased = widget.existingItem?.isPurchased ?? false;
    _catalogMatch = _catalogProductFromExistingItem(widget.existingItem);
    _photo = _catalogMatch?.photo;
    _photoBarcode = widget.existingItem?.barcode;
    _referencePrices = _catalogMatch?.referencePrices ?? const [];
    _nameController.addListener(_handleCatalogMatchChanged);
    _barcodeController.addListener(_handleCatalogMatchChanged);
    final initialProduct = _catalogMatch;
    if (initialProduct != null && initialProduct.photo == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_loadMissingPhoto(initialProduct));
      });
    }
    if (widget.startBarcodeScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_scanBarcode());
      });
    }
  }

  CatalogProduct? _catalogProductFromExistingItem(ShoppingItem? item) {
    if (item == null) {
      return null;
    }

    final barcode = sanitizeBarcode(item.barcode);
    if (barcode == null || barcode.isEmpty) {
      return null;
    }

    for (final product in widget.catalogProducts) {
      if (product.barcode == barcode) {
        return product;
      }
    }
    return null;
  }

  void _handleCatalogMatchChanged() {
    if (_isApplyingCatalogProduct) {
      return;
    }
    if (_photoBarcode != null &&
        sanitizeBarcode(_barcodeController.text) != _photoBarcode) {
      _photo = null;
      _photoBarcode = null;
      _referencePrices = const [];
    }

    final match = _catalogMatch;
    if (match == null) {
      if (mounted) {
        setState(() {});
      }
      return;
    }

    final currentName = normalizeQuery(_nameController.text);
    final catalogName = normalizeQuery(match.name);
    final currentBarcode = sanitizeBarcode(_barcodeController.text) ?? '';
    final catalogBarcode = sanitizeBarcode(match.barcode) ?? '';
    if (currentName == catalogName && currentBarcode == catalogBarcode) {
      if (mounted) {
        setState(() {});
      }
      return;
    }

    setState(() {
      _catalogMatch = null;
      if (_lookupFeedback?.startsWith('Sugestão local aplicada') == true) {
        _lookupFeedback = null;
      }
    });
  }

  List<CatalogProduct> get _matchingCatalogSuggestions {
    final query = normalizeQuery(_nameController.text);
    final suggestions = <CatalogProduct>[];
    for (final product in widget.catalogProducts) {
      final normalized = normalizeQuery(product.name);
      final shouldInclude = query.isEmpty ? true : normalized.contains(query);
      if (!shouldInclude ||
          normalized == query ||
          _blockedNormalizedNames.contains(normalized)) {
        continue;
      }
      suggestions.add(product);
    }
    suggestions.sort(_compareCatalogSuggestions);
    return suggestions.take(6).toList(growable: false);
  }

  int _compareCatalogSuggestions(CatalogProduct a, CatalogProduct b) {
    final byUsage = b.usageCount.compareTo(a.usageCount);
    if (byUsage != 0) {
      return byUsage;
    }
    final byDate = b.updatedAt.compareTo(a.updatedAt);
    if (byDate != 0) {
      return byDate;
    }
    return normalizeQuery(a.name).compareTo(normalizeQuery(b.name));
  }

  ItemPriceInsight? get _currentPriceInsight {
    final product = _catalogMatch;
    final currentPrice = BrlCurrencyInputFormatter.tryParse(
      _priceController.text,
    );
    final referencePrice = product?.unitPrice;
    if (product == null || currentPrice == null || referencePrice == null) {
      return null;
    }
    return buildPriceInsight(
      currentPrice: currentPrice,
      referencePrice: referencePrice,
    );
  }

  ProductPriceAdvice? get _currentPriceAdvice {
    final product = _catalogMatch;
    final currentPrice = BrlCurrencyInputFormatter.tryParse(
      _priceController.text,
    );
    if (product == null || currentPrice == null || currentPrice <= 0) {
      return null;
    }
    final advice = ProductPriceAdvice.forCurrentPrice(
      history: product.priceHistory,
      currentPrice: currentPrice,
    );
    return _shouldShowPriceAdvice(advice) ? advice : null;
  }

  Future<void> _applySuggestion(CatalogProduct product) async {
    final value = product.name;
    _nameController
      ..text = value
      ..selection = TextSelection.collapsed(offset: value.length);
    _applyCatalogProduct(product);
    setState(() {
      final latestPrice = product.unitPrice;
      _lookupFeedback = latestPrice != null && latestPrice > 0
          ? 'Sugestão local aplicada com último preço salvo (${formatCurrency(latestPrice)}).'
          : 'Sugestão local aplicada a partir do catálogo.';
    });
  }

  Set<String> get _blockedNormalizedNames {
    return <String>{
      ...widget.blockedNormalizedNames,
      for (final draft in _pendingDrafts) normalizeQuery(draft.name),
    };
  }

  Future<void> _scanBarcode() async {
    final code = await showBarcodeScannerSheet(context);
    if (!mounted || code == null) {
      return;
    }
    _barcodeController
      ..text = code
      ..selection = TextSelection.collapsed(offset: code.length);
    await _lookupBarcode(code);
  }

  Future<void> _lookupBarcode([String? rawValue]) async {
    if (widget.onLookupBarcode == null) {
      return;
    }
    final barcode = sanitizeBarcode(rawValue ?? _barcodeController.text);
    if (barcode == null || barcode.isEmpty) {
      return;
    }
    setState(() {
      _isLookingUpBarcode = true;
      _lookupFeedback = null;
    });

    try {
      final result = await widget.onLookupBarcode!(barcode);
      if (!mounted) {
        return;
      }
      _applyLookupResult(result);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLookingUpBarcode = false;
        _lookupFeedback =
            'Não foi possível consultar online agora. Continue manualmente.';
      });
    }
  }

  Future<void> _lookupCatalogByName([
    String? rawValue,
    bool silentIfMissing = false,
  ]) async {
    if (widget.onLookupCatalogByName == null) {
      return;
    }
    final query = (rawValue ?? _nameController.text).trim();
    if (query.isEmpty) {
      return;
    }

    setState(() {
      _isLookingUpCatalog = true;
    });

    try {
      final result = await widget.onLookupCatalogByName!(query);
      if (!mounted) {
        return;
      }
      if (result == null) {
        setState(() {
          _isLookingUpCatalog = false;
          _catalogMatch = null;
          if (!silentIfMissing) {
            _lookupFeedback =
                'Nenhum cadastro local encontrado para esse nome.';
          }
        });
        return;
      }
      _applyCatalogProduct(result);
      setState(() {
        _isLookingUpCatalog = false;
        final latestPrice = result.unitPrice;
        _lookupFeedback = latestPrice != null && latestPrice > 0
            ? 'Sugestão local aplicada com último preço salvo (${formatCurrency(latestPrice)}).'
            : 'Sugestão local aplicada a partir do catálogo.';
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLookingUpCatalog = false;
      });
    }
  }

  void _applyCatalogProduct(CatalogProduct product) {
    _isApplyingCatalogProduct = true;
    try {
      final productName = product.name.trim();

      _nameController
        ..text = productName
        ..selection = TextSelection.collapsed(offset: productName.length);

      _selectedCategory = product.category;
      _lookupMissingPrice =
          product.unitPrice == null || product.unitPrice! <= 0;
      _photo = product.photo;
      _photoBarcode = product.barcode;
      _referencePrices = product.referencePrices;

      final barcode = product.barcode;
      _barcodeController
        ..text = barcode ?? ''
        ..selection = TextSelection.collapsed(offset: (barcode ?? '').length);

      final price = product.unitPrice;
      if (price != null && price > 0) {
        _priceController.text = _currencyFormatter.formatValue(price);
        _catalogMatch = product;
        return;
      }
      _priceController.clear();
      _catalogMatch = product;
    } finally {
      _isApplyingCatalogProduct = false;
      unawaited(_loadMissingPhoto(product));
    }
  }

  Future<void> _loadMissingPhoto(CatalogProduct product) async {
    final request = ++_photoRequest;
    final barcode = sanitizeBarcode(product.barcode);
    if (product.photo != null ||
        barcode == null ||
        widget.onLookupBarcode == null) {
      if (mounted && _loadingPhoto) setState(() => _loadingPhoto = false);
      return;
    }
    setState(() => _loadingPhoto = true);
    try {
      final result = await widget.onLookupBarcode!(barcode);
      if (!mounted ||
          request != _photoRequest ||
          sanitizeBarcode(_barcodeController.text) != barcode ||
          result.barcode != barcode) {
        return;
      }
      // Enrich only the image: keep the user's name, price and quantity.
      setState(() {
        _photo = result.photo;
        _photoBarcode = barcode;
        _referencePrices = result.referencePrices;
      });
    } catch (_) {
      // Local products remain editable when the lookup is unavailable.
    } finally {
      if (mounted && request == _photoRequest) {
        setState(() => _loadingPhoto = false);
      }
    }
  }

  void _applyLookupResult(ProductLookupResult result) {
    final sourceMessage = switch (result.source) {
      ProductLookupSource.cosmos => 'Produto encontrado no Cosmos API.',
      ProductLookupSource.openFoodFacts =>
        'Produto encontrado no Open Food Facts.',
      ProductLookupSource.openProductsFacts =>
        'Produto encontrado no Open Products Facts.',
      ProductLookupSource.kodebar => 'Produto encontrado no Kodebar.',
      ProductLookupSource.gtin => 'Produto encontrado na API GTIN.',
      ProductLookupSource.localCatalog =>
        'Produto encontrado no seu catálogo local.',
      ProductLookupSource.notFound =>
        'Código lido, mas sem resultado online/local. Complete manualmente.',
    };
    final latestPriceMessage =
        (result.unitPrice != null && result.unitPrice! > 0)
        ? ' Último preço salvo: ${formatCurrency(result.unitPrice!)}.'
        : '';
    setState(() {
      _isLookingUpBarcode = false;
      _lookupMissingPrice =
          result.hasData &&
          (result.unitPrice == null || result.unitPrice! <= 0);
      _lookupFeedback = '$sourceMessage$latestPriceMessage';
    });

    final name = result.name?.trim();
    if (name != null && name.isNotEmpty) {
      _nameController
        ..text = name
        ..selection = TextSelection.collapsed(offset: name.length);
    }
    if (result.category != null) {
      _selectedCategory = result.category!;
    }
    if (result.unitPrice != null && result.unitPrice! > 0) {
      _priceController.text = _currencyFormatter.formatValue(result.unitPrice!);
    }
    if (result.priceHistory.isNotEmpty &&
        result.name != null &&
        result.category != null) {
      _catalogMatch = CatalogProduct(
        id: uniqueId(),
        name: result.name!,
        category: result.category!,
        unitPrice: result.unitPrice,
        barcode: result.barcode,
        updatedAt: DateTime.now(),
        priceHistory: result.priceHistory,
      );
    }
    setState(() {
      _photo = result.photo;
      _photoBarcode = result.barcode;
      _referencePrices = result.referencePrices;
    });
  }

  @override
  void dispose() {
    _nameController.removeListener(_handleCatalogMatchChanged);
    _barcodeController.removeListener(_handleCatalogMatchChanged);
    _nameController.dispose();
    _barcodeController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  ShoppingItemDraft? _buildDraftFromForm() {
    if (_formKey.currentState?.validate() != true) {
      return null;
    }

    final quantity = widget.mode == ShoppingItemEditorMode.catalogProduct
        ? 1
        : int.tryParse(_quantityController.text.trim());
    final unitPrice = BrlCurrencyInputFormatter.tryParse(_priceController.text);
    if (quantity == null ||
        quantity < 1 ||
        unitPrice == null ||
        unitPrice <= 0) {
      return null;
    }

    return ShoppingItemDraft(
      name: _nameController.text.trim(),
      quantity: quantity,
      unitPrice: unitPrice,
      category: _selectedCategory,
      barcode: sanitizeBarcode(_barcodeController.text),
      isPurchased: _isPurchased,
      photo: _photo,
      referencePrices: _referencePrices,
    );
  }

  void _resetFormAfterQueuedDraft(String productName) {
    _formKey.currentState?.reset();
    _nameController.clear();
    _barcodeController.clear();
    _quantityController.text = '1';
    _priceController.clear();
    setState(() {
      _selectedCategory = ShoppingCategory.grocery;
      _lookupMissingPrice = false;
      _isPurchased = false;
      _catalogMatch = null;
      _photo = null;
      _photoBarcode = null;
      _referencePrices = const [];
      _lookupFeedback = '$productName adicionado. Continue com o próximo.';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _nameFocusNode.requestFocus();
      }
    });
  }

  void _addAndContinue() {
    final draft = _buildDraftFromForm();
    if (draft == null) {
      return;
    }
    setState(() {
      _pendingDrafts.add(draft);
    });
    _resetFormAfterQueuedDraft(draft.name);
  }

  Future<void> _reviewPendingDrafts() async {
    FocusScope.of(context).unfocus();
    await showPendingDraftsReviewSheet(
      context,
      drafts: _pendingDrafts,
      onChanged: (drafts) {
        if (!mounted) return;
        setState(() {
          _pendingDrafts
            ..clear()
            ..addAll(drafts);
          _lookupFeedback = null;
        });
      },
    );
  }

  void _submit() {
    final draft = _buildDraftFromForm();
    if (draft == null) {
      return;
    }

    if (widget.allowMultiple) {
      Navigator.pop(
        context,
        List<ShoppingItemDraft>.unmodifiable([..._pendingDrafts, draft]),
      );
      return;
    }

    Navigator.pop(context, draft);
  }

  void _handleLastFieldSubmitted() {
    if (widget.allowMultiple && widget.existingItem == null) {
      _addAndContinue();
      return;
    }
    _submit();
  }

  Widget _quantityField() => TextFormField(
    controller: _quantityController,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.next,
    textAlign: TextAlign.center,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    decoration: InputDecoration(
      labelText: 'Quantidade',
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      prefixIcon: IconButton(
        tooltip: 'Diminuir quantidade',
        onPressed: () => _changeQuantity(-1),
        icon: const Icon(Icons.remove_rounded, size: 20),
      ),
      suffixIcon: IconButton(
        tooltip: 'Aumentar quantidade',
        onPressed: () => _changeQuantity(1),
        icon: const Icon(Icons.add_rounded, size: 20),
      ),
    ),
    onChanged: (_) => setState(() {}),
    validator: (value) => (int.tryParse((value ?? '').trim()) ?? 0) < 1
        ? 'Informe uma quantidade válida.'
        : null,
  );

  void _changeQuantity(int delta) {
    setState(() {
      _quantityController.text = max(
        1,
        (int.tryParse(_quantityController.text) ?? 1) + delta,
      ).toString();
    });
  }

  Widget _priceField({required bool isCatalogMode}) => TextFormField(
    controller: _priceController,
    keyboardType: TextInputType.number,
    textInputAction: TextInputAction.done,
    textAlign: TextAlign.right,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      _currencyFormatter,
    ],
    decoration: InputDecoration(
      labelText: isCatalogMode ? 'Valor' : 'Valor unitário',
      hintText: '0,00',
      prefixText: 'R\$ ',
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    onChanged: (_) => setState(() {}),
    validator: (value) {
      final parsed = BrlCurrencyInputFormatter.tryParse(value ?? '');
      return parsed == null || parsed <= 0 ? 'Informe um valor válido.' : null;
    },
    onFieldSubmitted: (_) => _handleLastFieldSubmitted(),
  );

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    final isEditing = widget.existingItem != null;
    final isCatalogMode = widget.mode == ShoppingItemEditorMode.catalogProduct;
    final title = isEditing
        ? (isCatalogMode ? 'Editar produto' : 'Editar item')
        : (isCatalogMode ? 'Novo produto' : 'Novo item');
    final submitLabel = isEditing
        ? (isCatalogMode ? 'Salvar produto' : 'Salvar item')
        : (isCatalogMode ? 'Adicionar produto' : 'Adicionar item');
    final nameLabel = isCatalogMode ? 'Produto' : 'Item';
    final priceInsight = _currentPriceInsight;
    final priceAdvice = _currentPriceAdvice;

    return Theme(
      data: itemEditorTheme(Theme.of(context), refined: true),
      child: Builder(
        builder: (context) => AnimatedPadding(
          duration: (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          padding: EdgeInsets.only(bottom: keyboardInset),
          child: LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              height: max(0, constraints.maxHeight * .94),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 8, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                isCatalogMode
                                    ? 'Salvar no catálogo de produtos'
                                    : 'Busque no catálogo ou preencha manualmente.',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fechar formulário',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, size: 20),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _scanBarcode,
                                icon: const Icon(Icons.qr_code_scanner_rounded),
                                label: const Text('Ler código de barras'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (_loadingPhoto && _photo == null)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      semanticsLabel:
                                          'Buscando foto do produto',
                                    ),
                                  ),
                                ),
                              ),
                            if (_photo != null)
                              Center(
                                child: ProductPhotoView(
                                  photo: _photo!,
                                  productName: _nameController.text,
                                  compact: true,
                                ),
                              ),
                            if (_lookupFeedback != null) ...[
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _lookupFeedback!,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodySmall?.copyWith(fontSize: 13),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(
                              controller: _nameController,
                              focusNode: _nameFocusNode,
                              autofocus: !isEditing && !widget.startBarcodeScan,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: nameLabel,
                                prefixIcon: const Icon(
                                  Icons.local_grocery_store_rounded,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: 'Buscar no catálogo local',
                                  onPressed:
                                      widget.onLookupCatalogByName == null ||
                                          _isLookingUpCatalog
                                      ? null
                                      : () => _lookupCatalogByName(),
                                  icon: _isLookingUpCatalog
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.1,
                                          ),
                                        )
                                      : const Icon(Icons.manage_search_rounded),
                                ),
                              ),
                              validator: (value) {
                                final normalized = normalizeQuery(value ?? '');
                                if (normalized.isEmpty) {
                                  return isCatalogMode
                                      ? 'Digite o nome do produto.'
                                      : 'Digite o nome do item.';
                                }
                                if (_blockedNormalizedNames.contains(
                                  normalized,
                                )) {
                                  return isCatalogMode
                                      ? 'Esse produto já existe no catálogo.'
                                      : 'Esse item já existe na lista.';
                                }
                                return null;
                              },
                              onChanged: (_) => _handleCatalogMatchChanged(),
                              onFieldSubmitted: (_) => _lookupCatalogByName(),
                            ),
                            if (_matchingCatalogSuggestions.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                'Produtos encontrados',
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 6),
                              Column(
                                children: [
                                  for (final suggestion
                                      in _matchingCatalogSuggestions)
                                    CatalogSuggestionTile(
                                      product: suggestion,
                                      onTap: () => unawaited(
                                        _applySuggestion(suggestion),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 12),
                            ItemEditorCategoryPicker(
                              value: _selectedCategory,
                              onChanged: (value) =>
                                  setState(() => _selectedCategory = value),
                            ),
                            const SizedBox(height: 12),
                            if (isCatalogMode)
                              _priceField(isCatalogMode: true)
                            else ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: _quantityField()),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _priceField(isCatalogMode: false),
                                  ),
                                ],
                              ),
                            ],
                            if (_lookupMissingPrice &&
                                _priceController.text.isEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Preço não informado pela fonte. Preencha o valor da compra.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            if (!isCatalogMode) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Subtotal',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyMedium,
                                      ),
                                    ),
                                    Text(
                                      (BrlCurrencyInputFormatter.tryParse(
                                                    _priceController.text,
                                                  ) ??
                                                  0) >
                                              0
                                          ? formatCurrency(
                                              (int.tryParse(
                                                        _quantityController
                                                            .text,
                                                      ) ??
                                                      0) *
                                                  BrlCurrencyInputFormatter.tryParse(
                                                    _priceController.text,
                                                  )!,
                                            )
                                          : 'Informe o preço',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                            ],
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _barcodeController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: 'Código de barras (opcional)',
                                prefixIcon: const Icon(Icons.qr_code_rounded),
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_barcodeController.text.isNotEmpty)
                                      IconButton(
                                        tooltip: 'Limpar código de barras',
                                        onPressed: () {
                                          _barcodeController.clear();
                                          setState(() {
                                            _lookupFeedback = null;
                                            _lookupMissingPrice = false;
                                          });
                                        },
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    IconButton.filledTonal(
                                      tooltip: 'Buscar código',
                                      onPressed:
                                          widget.onLookupBarcode == null ||
                                              _isLookingUpBarcode
                                          ? null
                                          : _lookupBarcode,
                                      icon: _isLookingUpBarcode
                                          ? const SizedBox(
                                              height: 18,
                                              width: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(Icons.search_rounded),
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                ),
                              ),
                              onChanged: (_) => _handleCatalogMatchChanged(),
                              onFieldSubmitted: (_) => _lookupBarcode(),
                            ),
                            const SizedBox(height: 12),
                            if (!isCatalogMode) ...[
                              const SizedBox(height: 12),
                              CheckboxListTile(
                                value: _isPurchased,
                                onChanged: (value) {
                                  setState(() {
                                    _isPurchased = value ?? false;
                                  });
                                },
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(
                                  'Já peguei este item',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                subtitle: Text(
                                  'O item entra como comprado.',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.bodySmall?.copyWith(fontSize: 12),
                                ),
                              ),
                            ],
                            if (priceInsight != null) ...[
                              const SizedBox(height: 10),
                              ItemPriceInsightBanner(insight: priceInsight),
                            ],
                            if (priceAdvice != null) ...[
                              const SizedBox(height: 10),
                              LocalPriceAdviceBanner(advice: priceAdvice),
                            ],
                            if (_catalogMatch != null) ...[
                              const SizedBox(height: 10),
                              CatalogPriceHint(product: _catalogMatch!),
                            ],
                            const SizedBox(height: 20),
                            if (widget.allowMultiple &&
                                _pendingDrafts.isNotEmpty) ...[
                              PendingDraftsPreview(
                                drafts: _pendingDrafts,
                                onReview: _reviewPendingDrafts,
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () {
                                    Navigator.pop(
                                      context,
                                      List<ShoppingItemDraft>.unmodifiable(
                                        _pendingDrafts,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.check_rounded),
                                  label: const Text('Concluir seleção'),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      border: Border(
                        top: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: widget.allowMultiple
                            ? Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _addAndContinue,
                                      icon: const Icon(
                                        Icons.playlist_add_rounded,
                                      ),
                                      label: const Text(
                                        'Adicionar e continuar',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: _submit,
                                      icon: const Icon(Icons.add_rounded),
                                      label: const Text('Adicionar item'),
                                    ),
                                  ),
                                ],
                              )
                            : SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: _submit,
                                  icon: Icon(
                                    isEditing
                                        ? Icons.save_rounded
                                        : Icons.add_rounded,
                                  ),
                                  label: Text(submitLabel),
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

bool _shouldShowPriceAdvice(ProductPriceAdvice advice) {
  return switch (advice.type) {
    ProductPriceAdviceType.bestPrice ||
    ProductPriceAdviceType.goodPrice ||
    ProductPriceAdviceType.highPrice ||
    ProductPriceAdviceType.recordHigh => true,
    ProductPriceAdviceType.noPrice ||
    ProductPriceAdviceType.learning ||
    ProductPriceAdviceType.normalPrice => false,
  };
}
