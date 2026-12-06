import 'package:tmds_app/core/utils/currency_format.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../services/app_data.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/app_filter_chips.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/money_text.dart';
import '../../widgets/page_container.dart';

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

  static ({Color bg, Color fg}) _getCategoryTint(String category) {
    switch (category) {
      case 'Car Detailer':
        return (bg: AppColors.softBurgundy, fg: AppColors.burgundy);
      case 'Master Detailer':
        return (bg: AppColors.infoBg, fg: AppColors.infoText);
      case 'Car Painter':
        return (bg: AppColors.successBg, fg: AppColors.successText);
      case 'Technician':
        return (bg: AppColors.warningBg, fg: AppColors.warningStrongText);
      default:
        return (bg: AppColors.neutralBg, fg: AppColors.mutedWarm);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: isWide ? null : const TmdsDrawer(currentRoute: 'Add Service'),
      appBar: AppBar(
        automaticallyImplyLeading: !isWide,
        leading: isWide
            ? null
            : Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu, color: AppColors.inkWarm),
                  tooltip: 'Open menu',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
        title: Text('Add Service', style: theme.textTheme.titleLarge),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showServiceDialog(context),
        backgroundColor: AppColors.burgundy,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Add service',
          style: theme.textTheme.labelLarge?.copyWith(color: Colors.white),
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

          return PageContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your detailing toolkit',
                        style: theme.textTheme.displayMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Master services & pricing catalog',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                // Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    AppSpacing.sm,
                  ),
                  child: AppSearchBar(
                    controller: _searchController,
                    hintText: 'Search service name or category...',
                    onChanged: (_) => setState(() {}),
                  ),
                ),

                // Category Filter Chips
                AppFilterChips<String>(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  selected: _selectedCategoryFilter,
                  onSelected: (cat) =>
                      setState(() => _selectedCategoryFilter = cat),
                  items: ['All', ..._categories]
                      .map((cat) => AppFilterChipItem(value: cat, label: cat))
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.sm),

              // Service List
              Expanded(
                child: filteredServices.isEmpty
                    ? EmptyState(
                        icon: Icons.miscellaneous_services_outlined,
                        title: query.isEmpty
                            ? 'No services found'
                            : 'No services matching "$query"',
                        hint: 'Add a service to your master catalog to use it in bookings.',
                        action: FilledButton.icon(
                          onPressed: () => _showServiceDialog(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Service Now'),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: filteredServices.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final service = filteredServices[index];
                          final tint = _getCategoryTint(service.category);
                          return _ServiceCard(
                            service: service,
                            categoryBg: tint.bg,
                            categoryFg: tint.fg,
                            onTap: () => _showServiceDialog(context, service: service),
                            onDelete: () => _confirmDelete(context, service),
                          );
                        },
                      ),
              ),
            ],
          ),
          );
        },
      ),
    );
  }

  void _showServiceDialog(BuildContext context, {MasterService? service}) {
    final isEditing = service != null;
    final nameController = TextEditingController(text: service?.name ?? '');
    final priceController = TextEditingController(
      text: service != null ? service.defaultPrice.toCurrency() : '',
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
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.r28),
              ),
              title: Row(
                children: [
                  Icon(
                    isEditing ? Icons.edit_outlined : Icons.add_circle_outline,
                    color: AppColors.burgundy,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit service' : 'Add new service',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Service Name
                      Text(
                        'Service Name *',
                        style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkWarm,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: nameController,
                        decoration: _inputDecoration('e.g. Ceramic Tint, Interior Shampoo'),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        maxLength: 80,
                        buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                        validator: (v) =>
                            AppValidators.catalogName(v, label: 'Service name'),
                      ),
                      const SizedBox(height: 14),

                      // Default Price
                      Text(
                        'Default Price (₱) *',
                        style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkWarm,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: priceController,
                        decoration: _inputDecoration('0.00', prefixText: '₱ '),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        inputFormatters: AppFormatters.decimalMoney(),
                        validator: (v) =>
                            AppValidators.moneyAmount(v, label: 'Price'),
                      ),
                      const SizedBox(height: 14),

                      // Category
                      Text(
                        'Category *',
                        style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkWarm,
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
                        Text(
                          'Specify Other Category *',
                          style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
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
                          textInputAction: TextInputAction.next,
                          maxLength: 60,
                          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                          validator: (v) {
                            if (selectedCategory == 'Other') {
                              return AppValidators.catalogName(
                                v,
                                label: 'Category name',
                              );
                            }
                            return null;
                          },
                        ),
                      ],

                      const SizedBox(height: 14),

                      // Description
                      Text(
                        'Description (Optional)',
                        style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkWarm,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: descController,
                        decoration: _inputDecoration('Scope of work, warranty, details...'),
                        maxLines: 3,
                        maxLength: 200,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        validator: (v) => AppValidators.optionalText(
                          v,
                          maxLength: 200,
                          label: 'Description',
                        ),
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
                          ? AppValidators.collapseSpaces(
                              customCategoryController.text,
                            )
                          : selectedCategory;

                      final newService = MasterService(
                        id: service?.id ??
                            'ms_${DateTime.now().millisecondsSinceEpoch}',
                        name: AppValidators.collapseSpaces(nameController.text),
                        defaultPrice: price,
                        category: finalCategory,
                        description: descController.text.trim(),
                      );

                      if (isEditing) {
                        AppData.instance.updateMasterService(newService);
                      } else {
                        AppData.instance.addMasterService(newService);
                      }

                      AppSnackbar.showSuccess(
                        context,
                        'Service "${newService.name}" saved.',
                      );

                      Navigator.of(ctx).pop();
                    } catch (e) {
                      AppSnackbar.showError(
                        context,
                        'Error saving service: ${e.toString()}',
                      );
                    }
                  },
                  child: Text(isEditing ? 'Save changes' : 'Add service'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MasterService service,
  ) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete service?',
      message:
          'Remove "${service.name}" from master services? This action cannot be undone.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline,
      isDanger: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      AppData.instance.removeMasterService(service);
      AppSnackbar.showError(context, '${service.name} deleted.');
    } catch (e) {
      AppSnackbar.showError(
        context,
        'Error deleting service: ${e.toString()}',
      );
    }
  }

  InputDecoration _inputDecoration(String hint, {String? prefixText}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.r16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.r16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.r16),
        borderSide: const BorderSide(color: AppColors.burgundy, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.categoryBg,
    required this.categoryFg,
    required this.onTap,
    required this.onDelete,
  });

  final MasterService service;
  final Color categoryBg;
  final Color categoryFg;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dismissible(
      key: ValueKey(service.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(AppRadius.r24),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false; // dialog handles the actual deletion
      },
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        onTap: onTap,
        child: Row(
          children: [
            // Service info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.name,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  MoneyText(
                    service.defaultPrice,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
                  if (service.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      service.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Category pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: categoryBg,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                service.category,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: categoryFg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            // Overflow menu with >=48dp tap area
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: PopupMenuButton<String>(
                tooltip: 'Service options',
                icon: const Icon(
                  Icons.more_vert,
                  color: AppColors.mutedWarm,
                  size: 22,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.r16),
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
                          color: AppColors.inkWarm,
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
                          color: AppColors.danger,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Delete',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

