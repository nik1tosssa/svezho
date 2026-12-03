import 'package:flutter/material.dart';
import '../controllers/inventory_controller.dart';
import '../l10n/app_text.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'product_form_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final String id;
  final InventoryController inventory;
  const ProductDetailScreen({
    super.key,
    required this.id,
    required this.inventory,
  });
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<List<ProductOperation>> history;
  @override
  void initState() {
    super.initState();
    reloadHistory();
  }

  void reloadHistory() {
    history = widget.inventory.operations(widget.id);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.inventory,
    builder: (context, _) {
      final inventory = widget.inventory;
      final product = inventory.zoneProducts
          .where((p) => p.id == widget.id)
          .firstOrNull;
      return Scaffold(
        appBar: AppBar(title: Text(product?.name ?? T.products)),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (inventory.error != null)
                  ErrorNotice(inventory.error!, retry: inventory.refresh),
                if (product == null)
                  const Text(T.notFound)
                else ...[
                  WhiteCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '${T.amount(product.quantity)} ${T.units[product.unit]}',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: Palette.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '${T.zone}: ${inventory.zoneName(product.zoneId)}',
                        ),
                        const SizedBox(height: 8),
                        Text('${T.expiry}: ${T.until(product.expiresAt)}'),
                        const SizedBox(height: 8),
                        Text(
                          T.statuses[product.status]!,
                          style: const TextStyle(color: Palette.primary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: inventory.saving || product.quantity <= 0
                        ? null
                        : () => quantityAction(product, 'consume'),
                    icon: const Icon(Icons.restaurant_outlined),
                    label: const Text(T.consume),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: inventory.saving || product.quantity <= 0
                        ? null
                        : () => quantityAction(product, 'write-off'),
                    icon: const Icon(Icons.remove_circle_outline),
                    label: const Text(T.writeOff),
                  ),
                  TextButton.icon(
                    onPressed: inventory.saving
                        ? null
                        : () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProductFormScreen(
                                  inventory: inventory,
                                  product: product,
                                ),
                              ),
                            );
                            if (mounted) setState(reloadHistory);
                          },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text(T.edit),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    T.history,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<List<ProductOperation>>(
                    future: history,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return ErrorNotice(
                          T.networkError,
                          retry: () => setState(reloadHistory),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.data!.isEmpty) {
                        return const Text(T.noHistory);
                      }
                      return WhiteCard(
                        child: Column(
                          children: snapshot.data!
                              .map(
                                (op) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(T.operations[op.type]!),
                                  subtitle: Text(
                                    '${T.amount(op.before)} → ${T.amount(op.after)} ${T.units[product.unit]}${op.note == null ? '' : '\n${op.note}'}',
                                  ),
                                  trailing: Text(
                                    T.date(op.createdAt.toLocal()),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Palette.muted,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                    onPressed: inventory.saving
                        ? null
                        : () async {
                            if (!await confirmAction(
                              context,
                              T.deleteProduct,
                              T.deleteProductQuestion,
                            )) {
                              return;
                            }
                            final ok = await inventory.removeProduct(
                              product.id,
                            );
                            if (ok && context.mounted) Navigator.pop(context);
                          },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text(T.deleteProduct),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );

  Future<void> quantityAction(Product product, String action) async {
    final key = GlobalKey<FormState>();
    final amount = TextEditingController(text: '1');
    final note = TextEditingController();
    final title = action == 'consume' ? T.consume : T.writeOff;
    final data = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${T.stock}: ${T.amount(product.quantity)} ${T.units[product.unit]}',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: T.quantity,
                  suffixText: T.units[product.unit],
                ),
                validator: (v) {
                  final normalized = (v ?? '').replaceAll(',', '.');
                  final n = double.tryParse(normalized);
                  if (n == null ||
                      !n.isFinite ||
                      n <= 0 ||
                      n > product.quantity ||
                      !RegExp(r'^\d+(\.\d{1,3})?$').hasMatch(normalized)) {
                    return T.quantityError;
                  }
                  return product.unit == 'pcs' && n != n.roundToDouble()
                      ? T.wholePieces
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: note,
                maxLength: 500,
                decoration: const InputDecoration(labelText: T.note),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(T.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(context, (
                  amount.text.replaceAll(',', '.'),
                  note.text,
                ));
              }
            },
            child: const Text(T.done),
          ),
        ],
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    amount.dispose();
    note.dispose();
    if (data != null) {
      final ok = await widget.inventory.changeQuantity(
        product.id,
        action,
        data.$1,
        data.$2,
      );
      if (ok && mounted) setState(reloadHistory);
    }
  }
}
