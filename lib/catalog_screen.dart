// =============================================================================
// TASK: PRODUCT CATALOG SCREEN.
//
// Requirements covered here:
//   - Load products from Firestore (/products)
//   - Show name, price, category, imageUrl for each product
//   - Filter the grid by category
//   - Tap a product to open Product Details
// =============================================================================

import 'package:flutter/material.dart';

import 'product.dart';
import 'product_service.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'product_details_screen.dart';
import 'product_form_screen.dart';
import 'seed_data.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  // TASK: The service that talks to the /products collection.
  final ProductService _productService = ProductService();

  // TASK: Which category chip is selected. "All" means no filter.
  String _selectedCategory = 'All';

  // TASK: The list of category chips, loaded once from Firestore.
  List<String> _categories = ['All'];

  // TASK: Free-text search typed by the user (filtered on the client).
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // TASK: As soon as the screen is created, fetch the distinct categories.
    _loadCategories();
  }

  // ---------------------------------------------------------------------------
  // TASK: Read all distinct category values so the filter chips can be built.
  // ---------------------------------------------------------------------------
  Future<void> _loadCategories() async {
    final categories = await _productService.getCategories();
    // TASK: Guard against setState firing after the widget is disposed.
    if (!mounted) return;
    setState(() {
      // TASK: "All" always sits first, then the categories from the database.
      _categories = ['All', ...categories];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mini Cart'),
        actions: [
          // TASK: DEV-ONLY button. Uploads the demo products to Firestore so
          // the catalog is not empty on a brand-new Firebase project.
          // Remove this before shipping to real users.
          IconButton(
            tooltip: 'Upload demo products',
            icon: const Icon(Icons.cloud_upload_outlined),
            onPressed: () async {
              await SeedData.uploadDemoProducts();
              // TASK: After an await the widget may be gone. Check the
              // CONTEXT itself, not just State.mounted - the context is what
              // gets used on the next line, so it is what must still be valid.
              if (!context.mounted) return;
              // TASK: Refresh the chips, since new categories may now exist.
              _loadCategories();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Demo products uploaded')),
              );
            },
          ),
        ],

        // TASK: Search field pinned under the title.
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              // TASK: Every keystroke updates the filter and rebuilds the grid.
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: const InputDecoration(
                hintText: 'Search products',
                prefixIcon: Icon(Icons.search, color: AppColors.muted),
                isDense: true,
              ),
            ),
          ),
        ),
      ),

      // -----------------------------------------------------------------------
      // TASK: ADD PRODUCT - opens the empty form.
      // This plus long-pressing a tile to edit gives the catalog its full CRUD.
      // -----------------------------------------------------------------------
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Add product'),
        onPressed: () async {
          // TASK: Wait for the form to close, then refresh the category chips
          // in case the new product introduced a category.
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const ProductFormScreen()),
          );
          if (changed == true) _loadCategories();
        },
      ),

      body: Column(
        children: [
          // -------------------------------------------------------------------
          // TASK: CATEGORY FILTER - a horizontal row of choice chips.
          // -------------------------------------------------------------------
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;

                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  // TASK: Tapping a chip changes the active category filter.
                  onSelected: (_) =>
                      setState(() => _selectedCategory = category),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.line),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.ink,
                  ),
                );
              },
            ),
          ),

          // -------------------------------------------------------------------
          // TASK: LOAD PRODUCTS FROM FIRESTORE and draw the grid.
          //
          // StreamBuilder listens to the Firestore stream and rebuilds the grid
          // automatically whenever the database changes.
          // -------------------------------------------------------------------
          Expanded(
            child: StreamBuilder<List<Product>>(
              // TASK: Choose the query based on the selected chip.
              stream: _selectedCategory == 'All'
                  ? _productService.streamProducts()
                  : _productService.streamProductsByCategory(_selectedCategory),

              builder: (context, snapshot) {
                // TASK: STATE 1 - the query failed (rules, network, index).
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off,
                    title: 'Could not load products',
                    message: 'Check your Firestore rules and internet '
                        'connection, then try again.\n\n${snapshot.error}',
                  );
                }

                // TASK: STATE 2 - still waiting for the first batch of data.
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // TASK: Apply the search filter on top of the Firestore result.
                final products = (snapshot.data ?? []).where((p) {
                  if (_searchQuery.trim().isEmpty) return true;
                  final q = _searchQuery.toLowerCase();
                  return p.name.toLowerCase().contains(q) ||
                      p.category.toLowerCase().contains(q);
                }).toList();

                // TASK: STATE 3 - the query worked but returned nothing.
                if (products.isEmpty) {
                  return const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'No products found',
                    message:
                        'Tap "Add product" below to create one, or the upload '
                        'icon above to load the demo catalog.',
                  );
                }

                // TASK: STATE 4 - draw the product grid, two columns wide.
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    // TASK: Taller cells than the default. Product names run to
                    // two lines and the price sits under them, so a squarer
                    // cell leaves the text nowhere to go.
                    childAspectRatio: 0.62,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];

                    return ProductCard(
                      product: product,
                      // TASK: OPEN PRODUCT DETAILS for the tapped product.
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailsScreen(product: product),
                          ),
                        );
                      },
                      // TASK: LONG-PRESS to edit or delete this product.
                      // Kept on a long press so a normal tap still shops -
                      // an edit button on every tile would clutter the grid.
                      onLongPress: () async {
                        final changed = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProductFormScreen(product: product),
                          ),
                        );
                        if (changed == true) _loadCategories();
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
