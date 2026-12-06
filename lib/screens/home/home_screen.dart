import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/floating_nav_bar.dart';
import '../customer/add_customer_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../module/module_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({this.initialIndex = 0, super.key});
  final int initialIndex;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int selectedIndex;
  bool _isRailCollapsed = true;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.initialIndex.clamp(0, 3);
  }

  void openDrawerModule(AppModule module) {
    Navigator.pop(context);
    if (module == AppModule.customers || module == AppModule.services) {
      setState(() => selectedIndex = 1);
    } else if (module == AppModule.payments) {
      setState(() => selectedIndex = 2);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ModuleScreen(module: module)),
      );
    }
  }

  Future<void> _openAddCustomer() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
    );
    if (added == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Dashboard',
      'Customers & Services',
      'Payments',
      'Profile',
    ];
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final bottomInset = isWide ? 0.0 : 100.0;

        final pages = [
          DashboardScreen(
            onNavigateToCustomers: () => setState(() => selectedIndex = 1),
            onNavigateToPayments: () => setState(() => selectedIndex = 2),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: const ModuleScreen(
              module: AppModule.customers,
              embedded: true,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: const ModuleScreen(
              module: AppModule.payments,
              embedded: true,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: const ProfileScreen(embedded: true),
          ),
        ];

        final content = IndexedStack(index: selectedIndex, children: pages);

        if (isWide) {
          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: AppColors.background,
            body: Row(
              children: [
                TmdsSideMenu(
                  currentRoute: titles[selectedIndex],
                  isCollapsed: _isRailCollapsed,
                  onToggleCollapse: () =>
                      setState(() => _isRailCollapsed = !_isRailCollapsed),
                ),
                Expanded(
                  child: Scaffold(
                    backgroundColor: AppColors.background,
                    appBar: AppBar(
                      automaticallyImplyLeading: false,
                      title: Text(
                        titles[selectedIndex],
                        style: theme.textTheme.titleLarge,
                      ),
                      actions: [
                        Padding(
                          padding: const EdgeInsets.only(
                            right: AppSpacing.lg,
                          ),
                          child: FilledButton.icon(
                            onPressed: _openAddCustomer,
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: const Text('New booking'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                          ),
                        ),
                      ],
                    ),
                    body: content,
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          key: _scaffoldKey,
          extendBody: true,
          backgroundColor: AppColors.background,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.menu, color: AppColors.inkWarm),
              tooltip: 'Open menu',
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            title: Text(
              titles[selectedIndex],
              style: theme.textTheme.titleLarge,
            ),
            actions: const [],
          ),
          drawer: TmdsDrawer(currentRoute: titles[selectedIndex]),
          body: content,
          bottomNavigationBar: FloatingNavBar(
            selectedIndex: selectedIndex,
            onSelectTab: (index) => setState(() => selectedIndex = index),
            onAddPressed: _openAddCustomer,
          ),
        );
      },
    );
  }
}
