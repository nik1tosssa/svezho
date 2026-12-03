import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/inventory_controller.dart';
import '../controllers/product_form_controller.dart';
import '../l10n/app_text.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class ProductFormScreen extends StatefulWidget {
  final InventoryController inventory;
  final Product? product;
  final String? initialZone;
  const ProductFormScreen({
    super.key,
    required this.inventory,
    this.product,
    this.initialZone,
  });
  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  late final ProductFormController form;
  late final TextEditingController name, quantity;
  final _key = GlobalKey<FormState>();
  @override
  void initState() {
    super.initState();
    form = ProductFormController(
      widget.inventory,
      product: widget.product,
      initialZone: widget.initialZone,
    );
    name = TextEditingController(text: form.name);
    quantity = TextEditingController(text: form.quantity);
  }

  @override
  void dispose() {
    form.dispose();
    name.dispose();
    quantity.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!_key.currentState!.validate()) return;
    form.name = name.text;
    form.quantity = quantity.text;
    final ok = await form.save();
    if (ok && mounted) Navigator.pop(context);
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: form.expiresAt ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: T.expiry,
      cancelText: T.cancel,
      confirmText: T.done,
    );
    if (value != null && mounted) form.setDate(value);
  }

  void increase(double delta) {
    final value = double.tryParse(quantity.text.replaceAll(',', '.')) ?? 0;
    quantity.text = T.amount((value + delta).clamp(0, 999999999));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: form,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? T.newProduct : T.editProduct),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Form(
            key: _key,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  T.formSubtitle,
                  style: TextStyle(color: Palette.muted, height: 1.5),
                ),
                const SizedBox(height: 24),
                if (form.error != null) ErrorNotice(form.error!),
                WhiteCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              T.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const Text(
                            T.required,
                            style: TextStyle(
                              fontSize: 12,
                              color: Palette.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: name,
                        maxLength: 200,
                        decoration: const InputDecoration(
                          hintText: T.nameHint,
                          prefixIcon: Icon(Icons.search),
                          counterText: '',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? T.requiredError
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 7,
                        runSpacing: 4,
                        children: T.suggestions
                            .map(
                              (text) => ActionChip(
                                label: Text(text),
                                backgroundColor: Palette.mint,
                                side: BorderSide.none,
                                onPressed: form.busy
                                    ? null
                                    : () => name.text = text,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                WhiteCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        T.quantity,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Palette.mint,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          children: T.units.entries
                              .map(
                                (entry) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        backgroundColor: form.unit == entry.key
                                            ? Palette.primary
                                            : Colors.transparent,
                                        foregroundColor: form.unit == entry.key
                                            ? Colors.white
                                            : Palette.ink,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      onPressed:
                                          widget.product != null || form.busy
                                          ? null
                                          : () => form.setUnit(entry.key),
                                      child: Text(entry.value),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton.filledTonal(
                            tooltip: T.consume,
                            onPressed: form.busy ? null : () => increase(-1),
                            icon: const Icon(Icons.remove),
                          ),
                          Expanded(
                            child: TextFormField(
                              controller: quantity,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
                              decoration: InputDecoration(
                                suffixText: T.units[form.unit],
                                fillColor: Palette.mint,
                              ),
                              validator: form.validateQuantity,
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: T.add,
                            onPressed: form.busy ? null : () => increase(1),
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      if (form.unit != 'pcs')
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [100, 250, 500]
                                .map(
                                  (n) => ActionChip(
                                    label: Text('+$n ${T.units[form.unit]}'),
                                    onPressed: form.busy
                                        ? null
                                        : () => increase(n.toDouble()),
                                    backgroundColor: Palette.mint,
                                    side: BorderSide.none,
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                WhiteCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.expiry,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.calendar_today_outlined,
                          color: Palette.primary,
                        ),
                        title: Text(
                          form.expiresAt == null
                              ? T.chooseDate
                              : T.date(form.expiresAt!),
                        ),
                        trailing: const Icon(Icons.expand_more),
                        onTap: form.busy ? null : pickDate,
                      ),
                      if (form.expiresAt != null)
                        TextButton(
                          onPressed: form.busy
                              ? null
                              : () => form.setDate(null),
                          child: const Text(T.noExpiry),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                WhiteCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        T.zone,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: form.zoneId ?? '',
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text(T.noZone),
                          ),
                          ...widget.inventory.zones.map(
                            (zone) => DropdownMenuItem(
                              value: zone.id,
                              child: Text(zone.name),
                            ),
                          ),
                        ],
                        onChanged: form.busy
                            ? null
                            : (v) => form.setZone(v == '' ? null : v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: form.busy ? null : save,
                  icon: form.busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: const Text(T.save),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
