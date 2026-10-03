import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/app_data.dart';
import '../../widgets/app_drawer.dart';

class AddServiceScreen extends StatefulWidget {
  const AddServiceScreen({super.key});

  @override
  State<AddServiceScreen> createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategoryFilter = 'All';

  static const List<String> _categories = [
    'Car Detailer',
    'Master Detailer',
    'Car Painter',
    'Technician',
    'Other',
  ];

  static const Map<String, Color> _categoryColors = {
    'Car Detailer': AppColors.burgundy,
    'Master Detailer': AppColors.burgundyDark,
    'Car Painter': AppColors.success,
    'Technician': AppColors.warning,
    'Other': AppColors.muted,
  };

  Color _getColorForCategory(String category) {
    return _categoryColors[category] ?? AppColors.burgundy;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      drawer: const TmdsDrawer(currentRoute: 'Add Service'),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: AppColors.ink),
            tooltip: 'Open menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add Service',
              style: TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            Text(
              'Master Services & Pricing Catalog',
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w500,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showServiceDialog(context),
        backgroundColor: AppColors.burgundy,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Service',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: AppData.instance,
        builder: (context, _) {
          final allServices = AppData.instance.masterServices;
          final query = _searchController.text.trim().toLowerCase();

          final filteredServices = allServices.where((service) {
            final matchesQuery = query.isEmpty ||
                service.name.toLowerCase().contains(query) ||
                service.category.toLowerCase().contains(query) ||
                service.description.toLowerCase().contains(query);

            if (!matchesQuery) return false;

            if (_selectedCategoryFilter == 'All') return true;
            if (_selectedCategoryFilter == 'Other') {
              return !_categories.sublist(0, 4).contains(service.category);
            }
            return service.category == _selectedCategoryFilter;
          }).toList();

          return Column(
            children: [
              // Search & Filter Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Column(
                  children: [
                    // Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                          hintText: 'Search service name or category...',
                          hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Category Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          'All',
                          ..._categories,
                        ].map((cat) {
                          final isSelected = _selectedCategoryFilter == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat),
                              selected: isSelected,
                              onSelected: (val) {
                                if (val) {
                                  setState(() => _selectedCategoryFilter = cat);
                                }
                              },
                              selectedColor: AppColors.burgundy,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : AppColors.ink,
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              ),
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: isSelected ? AppColors.burgundy : AppColors.border,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),

              // Service List
              Expanded(
                child: filteredServices.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.miscellaneous_services_outlined,
                              size: 56,
                              color: AppColors.muted,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              query.isEmpty
                                  ? 'No services found'
                                  : 'No services matching "$query"',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: () => _showServiceDialog(context),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add Service Now'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.burgundy,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: filteredServices.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final service = filteredServices[index];
                          return _ServiceCard(
                            service: service,
                            categoryColor: _getColorForCategory(service.category),
                            onTap: () => _showServiceDialog(context, service: service),
                            onDelete: () => _confirmDelete(context, service),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showServiceDialog(BuildContext context, {MasterService? service}) {
    final isEditing = service != null;
    final nameController = TextEditingController(text: service?.name ?? '');
    final priceController = TextEditingController(
      text: service != null ? service.defaultPrice.toStringAsFixed(2) : '',
    );
    final descController = TextEditingController(
      text: service?.description ?? '',
    );

    // If editing a service whose category is not in standard list, set to 'Other'
    String selectedCategory = 'Car Detailer';
    final customCategoryController = TextEditingController();

    if (service != null) {
      if (_categories.sublist(0, 4).contains(service.category)) {
        selectedCategory = service.category;
      } else {
        selectedCategory = 'Other';
        customCategoryController.text = service.category;
      }
    }

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    isEditing ? Icons.edit_outlined : Icons.add_circle_outline,
                    color: AppColors.burgundy,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isEditing ? 'Edit Service' : 'Add New Service',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Service Name
                      const Text(
                        'Service Name *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: nameController,
                        decoration: _inputDecoration('e.g. Ceramic Tint, Interior Shampoo'),
                        textCapitalization: TextCapitalization.words,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Service name is required';
                          }
                          if (v.trim().length < 2) {
                            return 'Enter at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Default Price
                      const Text(
                        'Default Price (₱) *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: priceController,
                        decoration: _inputDecoration('0.00', prefixText: '₱ '),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Price is required';
                          }
                          final parsed = double.tryParse(v.trim().replaceAll(',', ''));
                          if (parsed == null) {
                            return 'Enter a valid numeric price';
                          }
                          if (parsed <= 0) {
                            return 'Price must be greater than ₱0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Category
                      const Text(
                        'Category *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        decoration: _inputDecoration('Select category'),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => selectedCategory = v);
                          }
                        },
                      ),

                      // Box where user can type custom category when "Other" is clicked
                      if (selectedCategory == 'Other') ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Specify Other Category *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.burgundy,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: customCategoryController,
                          autofocus: true,
                          decoration: _inputDecoration('Enter custom category name (e.g. Tinting)'),
                          textCapitalization: TextCapitalization.words,
                          validator: (v) {
                            if (selectedCategory == 'Other' &&
                                (v == null || v.trim().isEmpty)) {
                              return 'Please type the category name';
                            }
                            return null;
                          },
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Description
                      const Text(
                        'Description (Optional)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: descController,
                        decoration: _inputDecoration('Scope of work, warranty, details...'),
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
                FilledButton(
                  onPressed: () {
                    try {
                      if (!formKey.currentState!.validate()) return;

                      final price = double.parse(
                        priceController.text.trim().replaceAll(',', ''),
                      );

                      final finalCategory = (selectedCategory == 'Other' &&
                              customCategoryController.text.trim().isNotEmpty)
                          ? customCategoryController.text.trim()
                          : selectedCategory;

                      final newService = MasterService(
                        id: service?.id ??
                            'ms_${DateTime.now().millisecondsSinceEpoch}',
                        name: nameController.text.trim(),
                        defaultPrice: price,
                        category: finalCategory,
                        description: descController.text.trim(),
                      );

                      if (isEditing) {
                        AppData.instance.updateMasterService(newService);
                      } else {
                        AppData.instance.addMasterService(newService);
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Service "${newService.name}" saved successfully!',
                          ),
                          backgroundColor: AppColors.success,
                        ),
                      );

                      Navigator.of(ctx).pop();
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error saving service: ${e.toString()}'),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.burgundy,
                  ),
                  child: Text(isEditing ? 'Save Changes' : 'Add Service'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, MasterService service) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Service',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          content: Text(
            'Remove "${service.name}" from master services? This action cannot be undone.',
            style: const TextStyle(color: AppColors.ink, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
            ),
            FilledButton(
              onPressed: () {
                try {
                  AppData.instance.removeMasterService(service);
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${service.name} deleted successfully.'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error deleting service: ${e.toString()}'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  InputDecoration _inputDecoration(String hint, {String? prefixText}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.burgundy, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.categoryColor,
    required this.onTap,
    required this.onDelete,
  });

  final MasterService service;
  final Color categoryColor;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(service.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false; // dialog handles the actual deletion
      },
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Service info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.name,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₱${service.defaultPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppColors.burgundy,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      if (service.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          service.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Category badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    service.category,
                    style: TextStyle(
                      color: categoryColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),

                const SizedBox(width: 4),

                // Overflow menu
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: AppColors.muted, size: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onTap();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: AppColors.ink,
                          ),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.redAccent,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Delete',
                            style: TextStyle(color: Colors.redAccent),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
