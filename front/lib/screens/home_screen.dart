import 'package:flutter/material.dart';
import '../controllers/auth_controller.dart';
import '../controllers/inventory_controller.dart';
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'products_screen.dart';
import 'zones_screen.dart';

class HomeScreen extends StatefulWidget {
  final AuthController auth;
  final InventoryController inventory;
  const HomeScreen({super.key, required this.auth, required this.inventory});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  @override
  void initState() {
    super.initState();
    widget.inventory.refresh();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.inventory,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: const Brand(),
        actions: [
          IconButton(
            tooltip: T.signOut,
            onPressed: widget.auth.busy ? null : widget.auth.signOut,
            icon: const CircleAvatar(
              backgroundColor: Palette.mint,
              child: Icon(Icons.person_outline, color: Palette.primary),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: IndexedStack(
            index: tab,
            children: [
              ProductsScreen(controller: widget.inventory),
              ZonesScreen(controller: widget.inventory),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.shopping_basket_outlined),
            selectedIcon: Icon(Icons.shopping_basket, color: Palette.primary),
            label: T.products,
          ),
          NavigationDestination(
            icon: Icon(Icons.kitchen_outlined),
            selectedIcon: Icon(Icons.kitchen, color: Palette.primary),
            label: T.shelves,
          ),
        ],
      ),
    ),
  );
}
