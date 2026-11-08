import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme/app_colors.dart';
import '../screens/auth/login_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/module/module_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/service/add_service_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../services/app_data.dart';

class TmdsDrawer extends StatelessWidget {
  const TmdsDrawer({this.currentRoute = '', super.key});

  final String currentRoute;

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout, color: AppColors.burgundy, size: 22),
            SizedBox(width: 8),
            Text(
              'Log out',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ],
        ),
        content: const Text(
          'Are you sure you want to log out of TMDS? You will return to the login screen.',
          style: TextStyle(color: AppColors.ink, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await Supabase.instance.client.auth.signOut();
              } catch (_) {}
              AppData.instance.clearData();
              if (!context.mounted) return;
              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: AppColors.burgundy,
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image(
                    image: AssetImage('lib/assets/logo.jpg'),
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'TMDS',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Tony Marapao Car Detailing',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'admin@tmds.com',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            _drawerItem(
              icon: Icons.dashboard_outlined,
              label: 'Dashboard',
              isSelected: currentRoute == 'Dashboard',
              onTap: () {
                Navigator.pop(context);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HomeScreen(initialIndex: 0),
                  ),
                  (route) => false,
                );
              },
            ),
            _drawerItem(
              icon: Icons.people_outline,
              label: 'Customers & Services',
              isSelected: currentRoute == 'Customers & Services',
              onTap: () {
                Navigator.pop(context);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HomeScreen(initialIndex: 1),
                  ),
                  (route) => false,
                );
              },
            ),
            _drawerItem(
              icon: Icons.build_outlined,
              label: 'Add Service',
              isSelected:
                  currentRoute == 'Add Service' ||
                  currentRoute == 'Add Service (Catalog)',
              onTap: () {
                Navigator.pop(context);
                if (currentRoute == 'Add Service' ||
                    currentRoute == 'Add Service (Catalog)') {
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddServiceScreen()),
                );
              },
            ),
            _drawerItem(
              icon: Icons.payments_outlined,
              label: 'Payments',
              isSelected: currentRoute == 'Payments',
              onTap: () {
                Navigator.pop(context);
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HomeScreen(initialIndex: 2),
                  ),
                  (route) => false,
                );
              },
            ),
            _drawerItem(
              icon: Icons.archive_outlined,
              label: 'Archives',
              isSelected: currentRoute == 'Archives',
              onTap: () {
                Navigator.pop(context);
                if (currentRoute == 'Archives') return;
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const ModuleScreen(module: AppModule.archives),
                  ),
                );
              },
            ),
            _drawerItem(
              icon: Icons.badge_outlined,
              label: 'Employees',
              isSelected: currentRoute == 'Employees',
              onTap: () {
                Navigator.pop(context);
                if (currentRoute == 'Employees') return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const ModuleScreen(module: AppModule.employees),
                  ),
                );
              },
            ),
            _drawerItem(
              icon: Icons.inventory_2_outlined,
              label: 'Material Records',
              isSelected: currentRoute == 'Material Records',
              onTap: () {
                Navigator.pop(context);
                if (currentRoute == 'Material Records') return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const ModuleScreen(module: AppModule.materials),
                  ),
                );
              },
            ),
            _drawerItem(
              icon: Icons.bar_chart_outlined,
              label: 'Reports',
              isSelected: currentRoute == 'Reports',
              onTap: () {
                Navigator.pop(context);
                if (currentRoute == 'Reports') return;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportsScreen()),
                );
              },
            ),
            const Divider(height: 24),
            _drawerItem(
              icon: Icons.person_outline,
              label: 'Profile',
              isSelected: currentRoute == 'Profile',
              onTap: () {
                Navigator.pop(context);
                if (currentRoute == 'Profile') return;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
            ),
            _drawerItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              isSelected: currentRoute == 'Settings',
              onTap: () {
                Navigator.pop(context);
                if (currentRoute == 'Settings') return;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
            _drawerItem(
              icon: Icons.logout,
              label: 'Log out',
              isSelected: false,
              onTap: () => _confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      selected: isSelected,
      selectedTileColor: AppColors.burgundy.withValues(alpha: 0.08),
      selectedColor: AppColors.burgundy,
      leading: Icon(
        icon,
        color: isSelected ? AppColors.burgundy : AppColors.ink,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
          fontSize: 14,
        ),
      ),
      onTap: onTap,
    );
  }
}
