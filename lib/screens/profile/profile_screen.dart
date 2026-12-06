import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../services/app_data.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/page_container.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({this.embedded = false, super.key});

  final bool embedded;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _adminName = 'Administrator';
  String _adminEmail = 'admin@tmds.com';
  String _adminPhone = '0917 888 0000';

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: _adminName);
    final emailController = TextEditingController(text: _adminEmail);
    final phoneController = TextEditingController(text: _adminPhone);
    final formKey = GlobalKey<FormState>();

    showAppDialog<void>(
      context: context,
      title: 'Edit profile',
      icon: Icons.edit_outlined,
      content: (ctx) => Form(
        key: formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                labelText: 'Full Name *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  AppValidators.personName(v, label: 'Full Name'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email Address *',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: AppValidators.email,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: AppFormatters.phMobile(),
              decoration: const InputDecoration(
                labelText: 'Phone Number (Optional)',
                helperText: 'Format: 0912 345 6789 (or clear)',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) => AppValidators.phMobile(
                v,
                required: false,
                optionalHint: ' (or clear to leave blank)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.mutedWarm),
          ),
        ),
        FilledButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            setState(() {
              _adminName =
                  AppValidators.normalizePersonName(nameController.text);
              _adminEmail =
                  AppValidators.normalizeEmail(emailController.text);
              final phoneNorm =
                  AppValidators.normalizePhMobile(phoneController.text);
              _adminPhone = phoneNorm.isEmpty
                  ? ''
                  : AppValidators.formatPhMobileDisplay(phoneNorm);
            });
            Navigator.pop(context);
            AppSnackbar.showSuccess(context, 'Profile updated successfully.');
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Log out',
      message:
          'Are you sure you want to log out of TMDS? You will return to the sign in screen.',
      confirmLabel: 'Log out',
      icon: Icons.logout,
      isDanger: true,
    );
    if (!confirmed) return;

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
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = PageContainer(
      maxWidth: 600,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        AppCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 42,
                backgroundColor: AppColors.softBurgundy,
                child: Icon(
                  Icons.person,
                  size: 42,
                  color: AppColors.burgundy,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _adminName,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                _adminEmail,
                style: theme.textTheme.bodySmall,
              ),
              if (_adminPhone.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  _adminPhone,
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _showEditProfileDialog,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit profile'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.softBurgundy,
                  foregroundColor: AppColors.burgundy,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.business_outlined, color: AppColors.burgundy),
                title: Text('Business'),
                subtitle: Text('Tony Marapao Car Detailing Services'),
              ),
              Divider(height: 1, color: AppColors.border),
              ListTile(
                leading: Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.burgundy,
                ),
                title: Text('Account type'),
                subtitle: Text('Administrator'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _confirmLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Log out of TMDS'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.softBurgundy,
            foregroundColor: AppColors.burgundy,
          ),
        ),
      ],
    ),
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back, color: AppColors.inkWarm),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Profile',
          style: theme.textTheme.titleLarge,
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout, color: AppColors.danger),
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: body,
    );
  }
}
