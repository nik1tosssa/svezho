import 'package:flutter/material.dart';
import '../controllers/inventory_controller.dart';
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

class ProductsScreen extends StatelessWidget {
  final InventoryController controller;
  const ProductsScreen({super.key, required this.controller});
  void add(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ProductFormScreen(inventory: controller)),
  );
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: controller.refresh,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Text(T.myProducts, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 5),
        Text(
          controller.loading && controller.zoneProducts.isEmpty
              ? T.inventorySubtitle
              : T.productCount(
                  controller.zoneProducts.where((p) => p.quantity > 0).length,
                ),
          style: const TextStyle(color: Palette.muted, fontSize: 16),
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  hintText: T.searchHint,
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: controller.setSearch,
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                minimumSize: const Size(54, 57),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              tooltip: T.filters,
              onPressed: () => _filters(context),
              icon: const Icon(Icons.tune, color: Palette.primary),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: controller.saving ? null : () => add(context),
          icon: const Icon(Icons.add),
          label: const Text(T.addProduct),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                T.sortLabel,
                style: TextStyle(fontSize: 12, color: Palette.muted),
              ),
            ),
            Flexible(
              child: Text(
                T.sorts[controller.sort] ?? T.expiresFirst,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: Palette.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (controller.error != null)
          ErrorNotice(controller.error!, retry: controller.refresh),
        if (controller.loading)
          const Padding(
            padding: EdgeInsets.all(10),
            child: LinearProgressIndicator(minHeight: 2),
          ),
        if (!controller.loading &&
            controller.products.isEmpty &&
            controller.error == null)
          EmptyState(
            icon: Icons.shopping_basket_outlined,
            title: controller.zoneProducts.isEmpty
                ? T.emptyProducts
                : T.nothingFound,
            subtitle: controller.zoneProducts.isEmpty
                ? T.emptyProductsHint
                : T.nothingFoundHint,
          ),
        ...controller.products.map(
          (product) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ProductCard(
              product: product,
              zoneName: controller.zoneName(product.zoneId),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(
                    id: product.id,
                    inventory: controller,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _filters(BuildContext context) async {
    var status = controller.status,
        zone = controller.zones.any((z) => z.id == controller.zoneId)
            ? controller.zoneId
            : null;
    var sort = controller.sort, includeEmpty = controller.includeEmpty;
    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(T.filters, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 24),
                DropdownButtonFormField<String>(
                  initialValue: status ?? '',
                  decoration: const InputDecoration(labelText: T.statusLabel),
                  items: [
                    const DropdownMenuItem(value: '', child: Text(T.all)),
                    ...T.statuses.entries.map(
                      (e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ),
                  ],
                  onChanged: (v) => status = v == '' ? null : v,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: zone ?? '',
                  decoration: const InputDecoration(labelText: T.zone),
                  items: [
                    const DropdownMenuItem(value: '', child: Text(T.all)),
                    ...controller.zones.map(
                      (z) => DropdownMenuItem(value: z.id, child: Text(z.name)),
                    ),
                  ],
                  onChanged: (v) => zone = v == '' ? null : v,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: sort,
                  decoration: const InputDecoration(labelText: T.sortLabel),
                  items: T.sorts.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => sort = v!,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(T.showEmpty),
                  value: includeEmpty,
                  onChanged: (v) => setState(() => includeEmpty = v),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(T.done),
                ),
                TextButton(
                  onPressed: () {
                    status = null;
                    zone = null;
                    sort = 'expires_at';
                    includeEmpty = false;
                    Navigator.pop(context, true);
                  },
                  child: const Text(T.reset),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (apply == true) {
      controller.status = status;
      controller.zoneId = zone;
      controller.sort = sort;
      controller.includeEmpty = includeEmpty;
      await controller.refresh();
    }
  }
}
