import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../application/finance_integration.dart';
import '../../../core/utils/format_utils.dart';
import '../../../domain/models_and_utils.dart';
import '../payment_balances_editor_dialog.dart';
import 'brl_currency_input_formatter.dart';

class FundingCardsSection extends StatefulWidget {
  const FundingCardsSection({
    super.key,
    required this.balances,
    required this.repository,
    required this.onChanged,
  });
  final List<PaymentBalance> balances;
  final FinanceIntegrationRepository repository;
  final ValueChanged<List<PaymentBalance>> onChanged;
  @override
  State<FundingCardsSection> createState() => _FundingCardsSectionState();
}

class _FundingCardsSectionState extends State<FundingCardsSection> {
  FinanceWorkspace? _workspace;
  bool _loading = true;
  bool _connected = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final connected = await widget.repository.isConnected().timeout(
        const Duration(seconds: 15),
      );
      final workspace = connected
          ? await widget.repository.loadWorkspace().timeout(
              const Duration(seconds: 15),
            )
          : null;
      if (!mounted) return;
      setState(() {
        _connected = connected;
        _workspace = workspace;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _workspace = null;
          _error = 'Não foi possível atualizar os saldos. Tente novamente.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<FinancePaymentSource> get _sources =>
      _workspace?.availablePaymentSources ?? const [];

  void _toggle(FinancePaymentSource source, bool selected) {
    final values = List<PaymentBalance>.of(widget.balances);
    if (selected) {
      values.add(
        PaymentBalance(
          id: uniqueId(),
          name: source.name,
          type: source.kind == FinancePaymentSourceKind.credit
              ? PaymentBalanceType.card
              : PaymentBalanceTypeParser.fromKey(source.kind.wireValue),
          amount: source.availableCents / 100,
          financeSourceId: source.id,
          financeSourceKind: source.kind.wireValue,
        ),
      );
    } else {
      values.removeWhere((balance) => balance.financeSourceId == source.id);
    }
    widget.onChanged(values);
  }

  void _amount(PaymentBalance balance, String text) {
    final amount = BrlCurrencyInputFormatter.tryParse(text) ?? 0;
    widget.onChanged(
      widget.balances
          .map(
            (entry) =>
                entry.id == balance.id ? entry.copyWith(amount: amount) : entry,
          )
          .toList(),
    );
  }

  Future<void> _manual([PaymentBalance? balance]) async {
    final result = await showPaymentBalanceEntryDialog(
      context,
      initialValue: balance,
    );
    if (!mounted || result == null) return;
    widget.onChanged(
      balance == null
          ? [...widget.balances, result]
          : widget.balances
                .map((entry) => entry.id == balance.id ? result : entry)
                .toList(),
    );
  }

  Widget _amountField(
    PaymentBalance balance,
    FinancePaymentSource? source,
  ) => TextFormField(
    key: Key(
      'finance_amount_${balance.financeSourceId ?? balance.id}${widget.balances.where((entry) => entry.financeSourceId != null && entry.financeSourceId == balance.financeSourceId).length > 1 ? '_${balance.id}' : ''}',
    ),
    initialValue: BrlCurrencyInputFormatter().formatValue(balance.amount),
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      BrlCurrencyInputFormatter(),
    ],
    decoration: const InputDecoration(labelText: 'Usar nesta compra'),
    onChanged: (value) => _amount(balance, value),
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (value) {
      final amount = BrlCurrencyInputFormatter.tryParse(value ?? '');
      if (amount == null || !amount.isFinite || amount <= 0) {
        return 'Informe um valor maior que zero.';
      }
      if (balance.financeSourceId != null && _loading) {
        return 'Aguarde a consulta dos saldos.';
      }
      if (balance.financeSourceId != null &&
          _workspace != null &&
          source == null) {
        return 'Meio indisponível. Remova ou escolha outro.';
      }
      final otherCents = widget.balances
          .where(
            (entry) =>
                entry.id != balance.id &&
                entry.financeSourceId == balance.financeSourceId,
          )
          .fold<int>(0, (sum, entry) => sum + (entry.amount * 100).round());
      if (source != null &&
          (amount * 100).round() + otherCents > source.availableCents) {
        return 'O valor supera o saldo disponível.';
      }
      return null;
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedIds = widget.balances
        .map((balance) => balance.financeSourceId)
        .whereType<String>()
        .toSet();
    final missing = widget.balances.where(
      (balance) =>
          balance.financeSourceId != null &&
          !_sources.any((source) => source.id == balance.financeSourceId),
    );
    final date = _workspace?.asOf.toLocal();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text(
          'Cartões e saldos para esta compra',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh, size: 20),
            label: const Text('Atualizar saldos'),
          ),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: LinearProgressIndicator(),
          ),
        if (!_loading && _error != null)
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        if (!_loading && _error == null && !_connected)
          const Text(
            'Conecte o Minhas Finanças nas opções do app para consultar seus cartões. Você pode definir o orçamento e saldos manuais.',
          ),
        if (!_loading && _connected && _sources.isEmpty && _error == null)
          const Text('Nenhum meio de pagamento disponível no Minhas Finanças.'),
        if (date != null)
          Text(
            'Consultado em ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} às ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
            style: theme.textTheme.bodySmall,
          ),
        for (final source in _sources)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CheckboxListTile(
                  key: Key('finance_source_${source.id}'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: selectedIds.contains(source.id),
                  onChanged:
                      _loading ||
                          (source.availableCents <= 0 &&
                              !selectedIds.contains(source.id))
                      ? null
                      : (value) => _toggle(source, value ?? false),
                  title: Text(source.name),
                  subtitle: Text(
                    '${source.kind.label} · Disponível ${formatCurrency(source.availableCents / 100)}',
                  ),
                ),
                for (final balance in widget.balances.where(
                  (balance) => balance.financeSourceId == source.id,
                ))
                  _amountField(balance, source),
                const SizedBox(height: 8),
                const Divider(height: 1),
              ],
            ),
          ),
        for (final balance in missing)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(balance.name)),
                    IconButton(
                      tooltip: 'Remover ${balance.name}',
                      onPressed: () => widget.onChanged(
                        widget.balances
                            .where((entry) => entry.id != balance.id)
                            .toList(),
                      ),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(
                  _workspace == null
                      ? 'Saldo não consultado nesta sessão.'
                      : 'Meio indisponível no Finanças.',
                  style: theme.textTheme.bodySmall,
                ),
                _amountField(balance, null),
              ],
            ),
          ),
        for (final balance in widget.balances.where(
          (balance) => balance.financeSourceId == null,
        ))
          Row(
            children: [
              Expanded(
                child: Text(
                  '${balance.name} · ${formatCurrency(balance.amount)}',
                ),
              ),
              IconButton(
                tooltip: 'Editar ${balance.name}',
                onPressed: () => _manual(balance),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Remover ${balance.name}',
                onPressed: () => widget.onChanged(
                  widget.balances
                      .where((entry) => entry.id != balance.id)
                      .toList(),
                ),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        TextButton.icon(
          onPressed: () => _manual(),
          icon: const Icon(Icons.add),
          label: const Text('Adicionar saldo manual'),
        ),
      ],
    );
  }
}
