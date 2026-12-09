import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../../services/app_data.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/page_container.dart';
import '../admin/user_management_screen.dart';
import '../auth/login_screen.dart';
import '../help/help_screen.dart';
import '../module/module_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';
import '../service/add_service_screen.dart';
import '../settings/settings_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'You will be signed out of TMDS on this device.',
      confirmLabel: 'Log out',
      icon: Icons.logout,
      isDanger: true,
    );
    if (!confirmed || !context.mounted) return;
    await Supabase.instance.client.auth.signOut();
    AppData.instance.clearData();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = AppData.instance;
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        final theme = Theme.of(context);
        final operationRows = <Widget>[
          if (data.canView(AppModuleKey.employees))
            _MoreRow(
              icon: Icons.badge_outlined,
              title: 'Employees',
              subtitle: 'Manage crew, cash advances & payouts',
              onTap: () => _push(
                context,
                const ModuleScreen(module: AppModule.employees),
              ),
            ),
          if (data.canView(AppModuleKey.materials))
            _MoreRow(
              icon: Icons.inventory_2_outlined,
              title: 'Material Records',
              subtitle: 'Track supplies & receipt photos',
              onTap: () => _push(
                context,
                const ModuleScreen(module: AppModule.materials),
              ),
            ),
          if (data.canView(AppModuleKey.archives))
            _MoreRow(
              icon: Icons.archive_outlined,
              title: 'Archives',
              subtitle: 'View, restore, or remove old records',
              onTap: () => _push(
                context,
                const ModuleScreen(module: AppModule.archives),
              ),
            ),
          if (data.canView(AppModuleKey.reports))
            _MoreRow(
              icon: Icons.bar_chart_rounded,
              title: 'Reports',
              subtitle: 'Revenue, balances & date summaries',
              onTap: () => _push(context, const ReportsScreen()),
            ),
          if (data.canView(AppModuleKey.services))
            _MoreRow(
              icon: Icons.miscellaneous_services_outlined,
              title: 'Service catalog',
              subtitle: 'Add or edit standard detailing services',
              onTap: () => _push(context, const AddServiceScreen()),
            ),
          if (data.isAdmin)
            _MoreRow(
              icon: Icons.manage_accounts_outlined,
              title: 'User Management',
              subtitle: 'Add users and choose what they can open',
              onTap: () => _push(context, const UserManagementScreen()),
            ),
        ];

        return PageContainer(
          maxWidth: 600,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            children: [
              if (operationRows.isNotEmpty) ...[
                Text(
                  'OPERATIONS',
                  style: theme.textTheme.labelMedium?.copyWith(
                    letterSpacing: 0.8,
                    color: AppColors.mutedWarm,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (int i = 0; i < operationRows.length; i++) ...[
                        if (i > 0) const _RowDivider(),
                        operationRows[i],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
              Text(
                'ACCOUNT & APP',
                style: theme.textTheme.labelMedium?.copyWith(
                  letterSpacing: 0.8,
                  color: AppColors.mutedWarm,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MoreRow(
                      icon: Icons.person_outline_rounded,
                      title: 'Profile',
                      subtitle: 'View or edit your admin details',
                      onTap: () => _push(context, const ProfileScreen()),
                    ),
                    const _RowDivider(),
                    _MoreRow(
                      icon: Icons.settings_outlined,
                      title: 'Settings',
                      subtitle: 'Text size, password & app preferences',
                      onTap: () => _push(context, const SettingsScreen()),
                    ),
                    const _RowDivider(),
                    _MoreRow(
                      icon: Icons.help_outline_rounded,
                      title: 'Help & User Guide',
                      subtitle: 'Step-by-step manual & FAQs',
                      onTap: () => _push(context, const HelpScreen()),
                    ),
                    const _RowDivider(),
                    _MoreRow(
                      icon: Icons.logout_rounded,
                      title: 'Log out',
                      subtitle: 'Sign out of your TMDS session',
                      isDanger: true,
                      onTap: () => _confirmLogout(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDanger ? AppColors.danger : AppColors.burgundy;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: ListTile(
        minTileHeight: 64,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isDanger ? AppColors.dangerBg : AppColors.softBurgundy,
            borderRadius: BorderRadius.circular(AppRadius.r12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: isDanger ? AppColors.danger : AppColors.inkWarm,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isDanger ? AppColors.danger : AppColors.mutedWarm,
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      indent: AppSpacing.lg,
      endIndent: AppSpacing.lg,
      color: AppColors.border,
    );
  }
}
