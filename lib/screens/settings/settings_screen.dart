import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../widgets/app_drawer.dart';
import '../auth/login_screen.dart';
import '../module/module_screen.dart';
import '../../services/app_data.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {

  // ── Delete all archives ───────────────────────────────
  void _confirmDeleteAllArchives() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever, color: Colors.redAccent, size: 22),
            SizedBox(width: 8),
            Text(
              'Delete All Archives?',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ],
        ),
        content: const Text(
          'This will permanently delete ALL archived records. This action cannot be undone.',
          style: TextStyle(color: AppColors.ink, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              AppData.instance.deleteAllArchives();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All archived records deleted.'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }

  // ── Logout ──────────────────────────────────────────────
  void _confirmLogout() {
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
          'Are you sure you want to log out of TMDS? You will return to the sign in screen.',
          style: TextStyle(color: AppColors.ink, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await Supabase.instance.client.auth.signOut();
              } catch (_) {}
              AppData.instance.clearData();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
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

  // ── Change Password ──────────────────────────────────────
  void _openChangePasswordDialog() {
    final currentPwController  = TextEditingController();
    final newPwController      = TextEditingController();
    final confirmPwController  = TextEditingController();
    bool obscureCurrent  = true;
    bool obscureNew      = true;
    bool obscureConfirm  = true;
    bool isLoading       = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Row(
            children: [
              Icon(Icons.lock_reset, color: AppColors.burgundy, size: 22),
              SizedBox(width: 8),
              Text(
                'Change Password',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Enter your current password, then your new password below.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 16),

                // Current password
                TextField(
                  controller: currentPwController,
                  obscureText: obscureCurrent,
                  decoration: InputDecoration(
                    labelText: 'Current Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(obscureCurrent
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setModal(() => obscureCurrent = !obscureCurrent),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // New password
                TextField(
                  controller: newPwController,
                  obscureText: obscureNew,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: const Icon(Icons.lock_open_outlined),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(obscureNew
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setModal(() => obscureNew = !obscureNew),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Confirm new password
                TextField(
                  controller: confirmPwController,
                  obscureText: obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined),
                      onPressed: () =>
                          setModal(() => obscureConfirm = !obscureConfirm),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.burgundy,
                foregroundColor: Colors.white,
              ),
              onPressed: isLoading
                  ? null
                  : () async {
                      final current = currentPwController.text.trim();
                      final newPw   = newPwController.text.trim();
                      final confirm = confirmPwController.text.trim();
                      // Capture messengers before async gap
                      final messenger = ScaffoldMessenger.of(context);

                      if (current.isEmpty || newPw.isEmpty || confirm.isEmpty) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Please fill in all fields'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }
                      if (newPw.length < 6) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('New password must be at least 6 characters'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }
                      if (newPw != confirm) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('New passwords do not match'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                        return;
                      }

                      setModal(() => isLoading = true);

                      try {
                        // Re-authenticate to verify current password
                        final userEmail = Supabase.instance.client.auth.currentUser?.email ?? '';
                        await Supabase.instance.client.auth.signInWithPassword(
                          email: userEmail,
                          password: current,
                        );

                        // Update to new password
                        await Supabase.instance.client.auth.updateUser(
                          UserAttributes(password: newPw),
                        );

                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('✅ Password changed successfully!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      } catch (e) {
                        setModal(() => isLoading = false);
                        String msg = e.toString();
                        if (msg.contains('Invalid login credentials') ||
                            msg.contains('invalid_credentials')) {
                          msg = 'Current password is incorrect. Please try again.';
                        }
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Error: $msg'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Change Password'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.paper,
    appBar: AppBar(
      backgroundColor: Colors.white,
      elevation: 0.5,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu, color: AppColors.ink),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: const Text(
        'Settings',
        style: TextStyle(
          color: AppColors.ink,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
    ),
    drawer: const TmdsDrawer(currentRoute: 'Settings'),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Preferences',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 14),

        // ── Data & Records ────────────────────────────────
        _sectionLabel('Data & Records'),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Column(
            children: [
              ListTile(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ModuleScreen(
                        module: AppModule.customers,
                        initialFilter: 'Archived',
                      ),
                    ),
                  );
                },
                leading: const Icon(
                  Icons.archive_outlined,
                  color: AppColors.burgundy,
                ),
                title: const Text('View Archives'),
                subtitle: const Text('Access completed and auto-archived records'),
                trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                onTap: _confirmDeleteAllArchives,
                leading: const Icon(
                  Icons.delete_forever,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  'Delete Archives',
                  style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Permanently remove all archived records'),
                trailing: const Icon(Icons.chevron_right, color: Colors.redAccent),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // ── Account ───────────────────────────────────────
        _sectionLabel('Account'),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Column(
            children: [
              ListTile(
                onTap: _openChangePasswordDialog,
                leading: const Icon(
                  Icons.lock_reset,
                  color: AppColors.burgundy,
                ),
                title: const Text(
                  'Change Password',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Update your admin account password'),
                trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                onTap: _confirmLogout,
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text(
                  'Log out',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: const Text('Sign out of your TMDS session'),
                trailing: const Icon(Icons.chevron_right, color: Colors.redAccent),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // ── About ─────────────────────────────────────────
        _sectionLabel('About'),
        const SizedBox(height: 8),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: const ListTile(
            leading: Icon(Icons.info_outline, color: AppColors.burgundy),
            title: Text('About TMDS'),
            subtitle: Text(
              'Tony Marapao Car Detailing Management System\nVersion 1.0.0',
            ),
          ),
        ),
      ],
    ),
  );

  Widget _sectionLabel(String label) => Text(
    label.toUpperCase(),
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppColors.muted,
      letterSpacing: 1.1,
    ),
  );
}
