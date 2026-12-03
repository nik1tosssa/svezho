import 'package:flutter/material.dart';
import '../controllers/inventory_controller.dart';
import '../l10n/app_text.dart';
import '../models/product.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

class ZonesScreen extends StatelessWidget {
  final InventoryController controller;
  const ZonesScreen({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: controller.refresh,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Text(T.zonesTitle, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 5),
        const Text(
          T.zonesSubtitle,
          style: TextStyle(color: Palette.muted, fontSize: 16),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .65),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline, color: Palette.primary),
              SizedBox(width: 10),
              Expanded(child: Text(T.zonesHint, style: TextStyle(height: 1.4))),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                T.zoneCount(controller.zones.length),
                style: const TextStyle(color: Palette.primary, fontSize: 13),
              ),
            ),
            TextButton.icon(
              onPressed: controller.saving ? null : () => editZone(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text(T.addZone),
            ),
          ],
        ),
        if (controller.error != null)
          ErrorNotice(controller.error!, retry: controller.refresh),
        if (controller.loading) const LinearProgressIndicator(minHeight: 2),
        if (!controller.loading &&
            controller.zones.isEmpty &&
            controller.error == null)
          const EmptyState(
            icon: Icons.kitchen_outlined,
            title: T.emptyZones,
            subtitle: T.emptyZonesHint,
          ),
        ...controller.zones.map(
          (zone) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _zoneCard(context, zone),
          ),
        ),
        if (controller.zoneProducts.any((p) => p.zoneId == null))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: WhiteCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    T.noZone,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _chips(
                    context,
                    controller.zoneProducts
                        .where((p) => p.zoneId == null)
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  Widget _zoneCard(BuildContext context, StorageZone zone) => WhiteCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 56,
              decoration: BoxDecoration(
                color: Palette.blue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.kitchen_outlined,
                color: Palette.navy,
                size: 29,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    zone.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    T.productCount(zone.productCount),
                    style: const TextStyle(color: Palette.muted),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: T.edit,
              onSelected: (value) async {
                if (value == 'edit') {
                  await editZone(context, zone);
                } else if (await confirmAction(
                  context,
                  T.deleteZone,
                  T.deleteZoneQuestion,
                )) {
                  await controller.removeZone(zone.id);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text(T.rename)),
                const PopupMenuItem(value: 'delete', child: Text(T.delete)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        _chips(
          context,
          controller.zoneProducts.where((p) => p.zoneId == zone.id).toList(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: controller.saving
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductFormScreen(
                        inventory: controller,
                        initialZone: zone.id,
                      ),
                    ),
                  ),
            icon: const Icon(Icons.add, size: 18),
            label: const Text(T.add),
          ),
        ),
      ],
    ),
  );

  Widget _chips(BuildContext context, List<Product> products) =>
      products.isEmpty
      ? const Text(T.emptyZone, style: TextStyle(color: Palette.muted))
      : Wrap(
          spacing: 7,
          runSpacing: 7,
          children: products
              .map(
                (p) => ActionChip(
                  backgroundColor: Palette.mint,
                  side: BorderSide.none,
                  label: Text(
                    '${p.name} (${T.amount(p.quantity)} ${T.units[p.unit]})',
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProductDetailScreen(id: p.id, inventory: controller),
                    ),
                  ),
                ),
              )
              .toList(),
        );

  Future<void> editZone(BuildContext context, [StorageZone? zone]) async {
    final name = TextEditingController(text: zone?.name);
    final key = GlobalKey<FormState>();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(zone == null ? T.addZone : T.renameZone),
        content: Form(
          key: key,
          child: TextFormField(
            controller: name,
            autofocus: true,
            maxLength: 100,
            decoration: const InputDecoration(labelText: T.zoneName),
            validator: (v) =>
                v == null || v.trim().isEmpty ? T.requiredError : null,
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
                Navigator.pop(context, name.text.trim());
              }
            },
            child: const Text(T.save),
          ),
        ],
      ),
    );
    // Dialog exit animations can still reference the controller, so dispose next frame.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
    if (value != null) await controller.saveZone(value, id: zone?.id);
  }
}
