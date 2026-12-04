// =============================================================================
// TASK: APP ENTRY POINT.
//
// Three jobs happen in this file, in order:
//   1. Connect the app to Firebase.
//   2. Put CartProvider above the whole widget tree so every screen can read
//      the cart.
//   3. Show the main shell: a bottom navigation bar with
//      Shop / Cart / Orders.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'cart_provider.dart';
import 'app_theme.dart';
import 'catalog_screen.dart';
import 'cart_screen.dart';
import 'order_history_screen.dart';

// -----------------------------------------------------------------------------
// TASK: main() - the very first function Dart runs.
// It must be async because Firebase initialisation is a network call.
// -----------------------------------------------------------------------------
Future<void> main() async {
  // TASK: Make sure the Flutter engine is ready before calling native plugin
  // code. Without this line Firebase.initializeApp throws.
  WidgetsFlutterBinding.ensureInitialized();

  // TASK: CONNECT TO FIREBASE using the credentials in firebase_options.dart.
  // Everything Firestore-related in the app depends on this completing first.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // TASK: Start the app.
  runApp(const EcommerceApp());
}

// -----------------------------------------------------------------------------
// TASK: Root widget - installs the state providers and the app theme.
// -----------------------------------------------------------------------------
class EcommerceApp extends StatelessWidget {
  const EcommerceApp({super.key});

  @override
  Widget build(BuildContext context) {
    // TASK: MultiProvider places CartProvider ABOVE MaterialApp, so the cart
    // survives navigation between screens and is reachable from anywhere via
    // context.watch<CartProvider>().
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: MaterialApp(
        title: 'Mini Cart',
        debugShowCheckedModeBanner: false,

        // TASK: Apply the shared theme defined in app_theme.dart.
        theme: AppTheme.light,

        // TASK: The first screen the user sees.
        home: const MainShell(),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// TASK: The bottom-navigation shell that holds the three main sections.
// Stateful because it has to remember which tab is currently selected.
// -----------------------------------------------------------------------------
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  // ---------------------------------------------------------------------------
  // TASK: Let any screen switch the bottom-navigation tab.
  //
  // WHY THIS EXISTS:
  //   The "VIEW CART" shortcut on the add-to-cart snackbar used to call
  //   Navigator.push(CartScreen()). Two things were wrong with that.
  //
  //   First, it pushed a SECOND cart screen on top of the stack instead of
  //   switching to the Cart tab - so the bottom bar still highlighted "Shop"
  //   and pressing back landed somewhere unexpected.
  //
  //   Second, and this is the bug the customer actually hit: a snackbar is
  //   owned by the ScaffoldMessenger, which lives ABOVE the routes, so it
  //   outlives the screen that showed it. Add one product, go back, add a
  //   different product - and the older snackbar is still on screen holding a
  //   BuildContext whose route has already been popped. Tapping VIEW CART on it
  //   did nothing at all. Adding the SAME product repeatedly never triggered it,
  //   because the details screen was never left.
  //
  //   A ValueNotifier has no BuildContext, so it cannot go stale.
  // ---------------------------------------------------------------------------
  static final ValueNotifier<int> tabIndex = ValueNotifier<int>(0);

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // TASK: Which tab is active. 0 = Shop, 1 = Cart, 2 = Orders.
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // TASK: React whenever another screen asks for a different tab.
    MainShell.tabIndex.addListener(_onTabRequested);
  }

  @override
  void dispose() {
    // TASK: tabIndex is static and outlives this widget, so the listener has to
    // be removed or it would keep calling setState on a dead State object.
    MainShell.tabIndex.removeListener(_onTabRequested);
    super.dispose();
  }

  // TASK: Apply a tab change requested from elsewhere in the app.
  void _onTabRequested() {
    if (!mounted) return;
    setState(() => _currentIndex = MainShell.tabIndex.value);
  }

  // TASK: The three top-level screens, one per tab.
  final List<Widget> _screens = const [
    CatalogScreen(),       // PRODUCT CATALOG
    CartScreen(),          // CART
    OrderHistoryScreen(),  // ORDER MANAGEMENT
  ];

  @override
  Widget build(BuildContext context) {
    // TASK: Watch the cart so the badge number on the Cart tab updates live
    // whenever an item is added or removed anywhere in the app.
    final cart = context.watch<CartProvider>();

    return Scaffold(
      // TASK: IndexedStack keeps all three screens alive and simply shows one.
      // This preserves scroll position when the user switches tabs.
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),

      // TASK: Bottom navigation bar.
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.mintSoft,
        height: 68,

        // TASK: Switching tabs. The notifier is updated too so it always
        // matches what is actually on screen.
        onDestinationSelected: (index) {
          MainShell.tabIndex.value = index;
          setState(() => _currentIndex = index);
        },

        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront, color: AppColors.mint),
            label: 'Shop',
          ),

          // TASK: Cart tab with a live item-count badge.
          NavigationDestination(
            icon: Badge(
              // TASK: Hide the badge completely when the cart is empty.
              isLabelVisible: cart.totalQuantity > 0,
              label: Text('${cart.totalQuantity}'),
              backgroundColor: AppColors.danger,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cart.totalQuantity > 0,
              label: Text('${cart.totalQuantity}'),
              backgroundColor: AppColors.danger,
              child: const Icon(Icons.shopping_bag, color: AppColors.mint),
            ),
            label: 'Cart',
          ),

          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long, color: AppColors.mint),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
