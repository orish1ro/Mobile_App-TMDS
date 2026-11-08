import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../models/material.dart';
import '../../services/app_data.dart';

class AddMaterialScreen extends StatefulWidget {
  const AddMaterialScreen({super.key, this.material});

  final MaterialItem? material;

  @override
  State<AddMaterialScreen> createState() => _AddMaterialScreenState();
}

class _AddMaterialScreenState extends State<AddMaterialScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _receiptNameCtrl;
  late final TextEditingController _overallPriceCtrl;
  late final TextEditingController _supplierCtrl;

  String? receiptPath;
  List<MaterialProduct> _products = [];

  @override
  void initState() {
    super.initState();
    _receiptNameCtrl = TextEditingController(text: widget.material?.name ?? '');
    _overallPriceCtrl = TextEditingController(
      text:
          widget.material?.totalSpend.toString() ??
          widget.material?.price.toString() ??
          '',
    );
    _supplierCtrl = TextEditingController(
      text: widget.material?.supplier ?? '',
    );
    receiptPath = widget.material?.receiptPath;

    if (widget.material != null) {
      if (widget.material!.items.isNotEmpty) {
        _products = List.from(widget.material!.items);
      } else {
        // legacy material item, convert to a product item
        _products = [
          MaterialProduct(
            name: widget.material!.name,
            quantity: widget.material!.quantity,
            price: widget.material!.price,
          ),
        ];
      }
    } else {
      _products = [MaterialProduct(name: '', quantity: 1)];
    }
  }

  @override
  void dispose() {
    _receiptNameCtrl.dispose();
    _overallPriceCtrl.dispose();
    _supplierCtrl.dispose();
    super.dispose();
  }

  void _addProduct() {
    setState(() {
      _products.add(MaterialProduct(name: '', quantity: 1));
    });
  }

  void _removeProduct(int index) {
    if (_products.length > 1) {
      setState(() {
        _products.removeAt(index);
      });
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final data = AppData.instance;
    final overallPrice =
        double.tryParse(_overallPriceCtrl.text.trim().replaceAll(',', '')) ??
        0.0;

    // Distribute total quantity (if needed by legacy fields)
    int totalQty = _products.fold(0, (sum, item) => sum + item.quantity);

    if (widget.material == null) {
      data.addMaterial(
        MaterialItem(
          name: _receiptNameCtrl.text.trim(),
          supplier: _supplierCtrl.text.trim(),
          price: 0.0, // We use totalSpend instead
          totalSpend: overallPrice,
          quantity: totalQty,
          receiptPath: receiptPath,
          items: _products,
        ),
      );
    } else {
      final material = widget.material!;
      material.name = _receiptNameCtrl.text.trim();
      material.supplier = _supplierCtrl.text.trim();
      material.totalSpend = overallPrice;
      material.quantity = totalQty;
      material.receiptPath = receiptPath;
      material.items = _products;
      data.updateMaterial(material);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_receiptNameCtrl.text.trim()} saved successfully!'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        title: Text(
          widget.material != null
              ? 'Edit Material Record'
              : 'Add Material Record',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            TextFormField(
              controller: _receiptNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Receipt / Record Name *',
                hintText: 'e.g. Hardware Store Supplies',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _supplierCtrl,
              decoration: const InputDecoration(
                labelText: 'Supplier (Optional)',
                hintText: 'e.g. Ace Hardware',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _overallPriceCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Overall Price (₱) *',
                hintText: 'e.g. 1500',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Required';
                if (double.tryParse(v.trim().replaceAll(',', '')) == null) {
                  return 'Invalid number';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picker = ImagePicker();
                      final image = await picker.pickImage(
                        source: ImageSource.gallery,
                      );
                      if (image != null && mounted) {
                        setState(() => receiptPath = image.path);
                      }
                    },
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(
                      receiptPath == null
                          ? 'Attach Photo (Optional)'
                          : 'Photo Attached',
                    ),
                  ),
                ),
                if (receiptPath != null) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => Dialog(
                          child: Stack(
                            children: [
                              Image.file(File(receiptPath!)),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: IconButton(
                                  icon: const CircleAvatar(
                                    backgroundColor: Colors.black54,
                                    child: Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  onPressed: () => Navigator.pop(ctx),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.file(
                        File(receiptPath!),
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    tooltip: 'Remove photo',
                    onPressed: () => setState(() => receiptPath = null),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Products Included',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width - 36,
                ),
                child: DataTable(
                  columnSpacing: 16,
                  headingRowHeight: 40,
                  dataRowMinHeight: 60,
                  dataRowMaxHeight: 60,
                  columns: const [
                    DataColumn(label: Text('Product Name *')),
                    DataColumn(label: Text('Qty *')),
                    DataColumn(label: Text('Action')),
                  ],
                  rows: List.generate(_products.length, (index) {
                    final p = _products[index];
                    return DataRow(
                      cells: [
                        DataCell(
                          SizedBox(
                            width: 180,
                            child: TextFormField(
                              initialValue: p.name,
                              decoration: const InputDecoration(
                                hintText: 'Item name',
                              ),
                              onChanged: (val) => p.name = val,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 80,
                            child: TextFormField(
                              initialValue: p.quantity.toString(),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: 'Qty',
                              ),
                              onChanged: (val) =>
                                  p.quantity = int.tryParse(val) ?? 1,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Req';
                                if (int.tryParse(v) == null) return 'Inv';
                                return null;
                              },
                            ),
                          ),
                        ),
                        DataCell(
                          _products.length > 1
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: Colors.redAccent,
                                  ),
                                  onPressed: () => _removeProduct(index),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addProduct,
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.burgundy,
                ),
                onPressed: _save,
                child: const Text('Save Material Record'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
