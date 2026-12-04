// =============================================================================
// TASK: ADD / EDIT PRODUCT SCREEN.
//
// One screen does both jobs:
//   ProductFormScreen()                 -> "Add product", empty form
//   ProductFormScreen(product: p)       -> "Edit product", pre-filled form
//
// Which mode it is in is decided by whether a product was passed in, so there
// is only one form to maintain instead of two nearly identical ones.
//
// This completes the CRUD on /products. Before this screen existed, products
// could only be added by hand in the Firebase console - fine for a developer,
// useless for a shop owner.
//
// The five fields match the /products document exactly:
//   name, price, category, imageUrl, description
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'product.dart';
import 'product_service.dart';
import 'app_theme.dart';
import 'app_widgets.dart';

class ProductFormScreen extends StatefulWidget {
  // TASK: null means "adding a new product". A product means "editing it".
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  // TASK: Validates all five fields in one call.
  final _formKey = GlobalKey<FormState>();

  final ProductService _productService = ProductService();

  // TASK: One controller per field.
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _categoryController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _descriptionController = TextEditingController();

  // TASK: True while saving, so the button can show a spinner and a double tap
  // cannot create the same product twice.
  bool _saving = false;

  // TASK: Convenience flag - are we editing or adding?
  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();

    // TASK: When editing, fill every field with the product's current values so
    // the user changes what they want instead of retyping everything.
    final p = widget.product;
    if (p != null) {
      _nameController.text = p.name;
      // TASK: 22000.0 would look odd in a price box, so drop a trailing ".0".
      _priceController.text = p.price == p.price.roundToDouble()
          ? p.price.toInt().toString()
          : p.price.toString();
      _categoryController.text = p.category;
      _imageUrlController.text = p.imageUrl;
      _descriptionController.text = p.description;
    }

    // TASK: Redraw the live preview as the URL is typed.
    _imageUrlController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    // TASK: Release the controllers so they do not leak.
    _nameController.dispose();
    _priceController.dispose();
    _categoryController.dispose();
    _imageUrlController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // TASK: SAVE - create a new product, or update the existing one.
  // ---------------------------------------------------------------------------
  Future<void> _save() async {
    // TASK: Stop if any field is invalid.
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    // TASK: Build a Product from the form. When editing, keep the existing
    // document ID; when adding, the ID is empty because Firestore has not
    // generated one yet.
    final product = Product(
      id: widget.product?.id ?? '',
      name: _nameController.text.trim(),
      // TASK: The text box gives a String; Firestore needs a number, because
      // the cart multiplies it. A price stored as a string would throw the
      // moment the catalog loaded.
      price: double.parse(_priceController.text.trim()),
      category: _categoryController.text.trim(),
      imageUrl: _imageUrlController.text.trim(),
      description: _descriptionController.text.trim(),
    );

    try {
      if (_isEditing) {
        await _productService.updateProduct(product);
      } else {
        await _productService.addProduct(product);
      }

      if (!mounted) return;

      // TASK: Close the form and tell the catalog it changed, so it can reload
      // its category chips.
      Navigator.pop(context, true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Product updated' : 'Product added'),
        ),
      );
    } catch (error) {
      // TASK: The write failed. Keep the form filled in so nothing is retyped.
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save: $error'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // TASK: DELETE - remove this product, after confirming.
  // ---------------------------------------------------------------------------
  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          '"${widget.product!.name}" will be removed from the catalog. '
          'Past orders keep their own copy of the name and price, so order '
          'history is not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    // TASK: showDialog returns null if dismissed by tapping outside, so check
    // for true specifically rather than just "not null".
    if (confirmed != true) return;

    setState(() => _saving = true);

    try {
      await _productService.deleteProduct(widget.product!.id);
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete: $error'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit product' : 'Add product'),
        actions: [
          // TASK: Delete is only offered when editing - there is nothing to
          // delete on a product that has not been created yet.
          if (_isEditing)
            IconButton(
              tooltip: 'Delete product',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: _saving ? null : _confirmDelete,
            ),
        ],
      ),

      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            // -----------------------------------------------------------------
            // TASK: LIVE IMAGE PREVIEW.
            //
            // The image comes from a URL, so the only way to know whether it
            // works is to try loading it. Showing the result as the user types
            // catches a broken link now rather than after saving.
            // -----------------------------------------------------------------
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 170,
                child: ProductImage(imageUrl: _imageUrlController.text.trim()),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Preview updates as you type the image link',
                style: TextStyle(fontSize: 11.5, color: AppColors.muted),
              ),
            ),
            const SizedBox(height: 22),

            // -----------------------------------------------------------------
            // TASK: NAME.
            // -----------------------------------------------------------------
            _label('Product name'),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'e.g. Nexus 1TB Portable SSD',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a product name';
                }
                if (value.trim().length < 3) return 'Name is too short';
                return null;
              },
            ),
            const SizedBox(height: 18),

            // -----------------------------------------------------------------
            // TASK: PRICE.
            // -----------------------------------------------------------------
            _label('Price (Taka)'),
            TextFormField(
              controller: _priceController,
              // TASK: Numeric keypad, decimals allowed for prices like 79.50.
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              // TASK: Digits and at most one dot. This blocks letters at the
              // keyboard, so double.parse below cannot be handed nonsense.
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(
                hintText: '22000',
                prefixText: 'Tk  ',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a price';
                }
                // TASK: tryParse returns null instead of throwing, which is
                // what makes it safe to use inside a validator.
                final parsed = double.tryParse(value.trim());
                if (parsed == null) return 'Enter a valid number';
                if (parsed <= 0) return 'Price must be more than zero';
                return null;
              },
            ),
            const SizedBox(height: 18),

            // -----------------------------------------------------------------
            // TASK: CATEGORY.
            //
            // Free text, but existing categories are offered as chips below,
            // because "Computing" and "computing" would become two separate
            // filter chips on the catalog screen.
            // -----------------------------------------------------------------
            _label('Category'),
            TextFormField(
              controller: _categoryController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'e.g. Computing'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter a category'
                  : null,
            ),
            const SizedBox(height: 10),

            // TASK: Tap an existing category rather than retyping it.
            FutureBuilder<List<String>>(
              future: _productService.getCategories(),
              builder: (context, snapshot) {
                final categories = snapshot.data ?? [];
                if (categories.isEmpty) return const SizedBox.shrink();

                return Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: categories
                      .map((c) => ActionChip(
                            label: Text(c,
                                style: const TextStyle(fontSize: 12)),
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: AppColors.line),
                            onPressed: () =>
                                setState(() => _categoryController.text = c),
                          ))
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 18),

            // -----------------------------------------------------------------
            // TASK: IMAGE URL.
            //
            // The product image is a link, not an upload. This project stores
            // no files - only Firestore documents - so the picture lives on
            // whatever site hosts it and the app just points at it.
            // -----------------------------------------------------------------
            _label('Image link'),
            TextFormField(
              controller: _imageUrlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'https://images.unsplash.com/...',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Paste an image link';
                }
                // TASK: Catch the common mistakes - a missing scheme, or a
                // stray leading space from pasting.
                final url = value.trim();
                if (!url.startsWith('http://') && !url.startsWith('https://')) {
                  return 'Link must start with https://';
                }
                if (value != url) return 'Remove the spaces around the link';
                return null;
              },
            ),
            const SizedBox(height: 18),

            // -----------------------------------------------------------------
            // TASK: DESCRIPTION.
            // -----------------------------------------------------------------
            _label('Description'),
            TextFormField(
              controller: _descriptionController,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'What is it, what does it do, why buy it',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a description';
                }
                if (value.trim().length < 20) {
                  return 'Give a bit more detail';
                }
                return null;
              },
            ),

            const SizedBox(height: 28),

            // -----------------------------------------------------------------
            // TASK: SAVE.
            // -----------------------------------------------------------------
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: Colors.white),
                    )
                  : Text(_isEditing ? 'Save changes' : 'Add to catalog'),
            ),
          ],
        ),
      ),
    );
  }

  // TASK: Small bold label above each field.
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
