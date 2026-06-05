import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_card.dart';
import '../../../../shared/domain/entities/app_user.dart';
import '../../../../shared/presentation/widgets/role_aware_nav_bar.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/profile_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileValue = ref.watch(userProfileProvider);
    final mutationState = ref.watch(profileControllerProvider);

    return AppScaffold(
      title: 'Profile',
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: () => ref.invalidate(userProfileProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
      bottomNavigationBar: const RoleAwareNavBar(currentPath: AppRoutes.profile),
      body: profileValue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: ErrorCard(
            message: error.toString(),
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
        ),
        data: (user) {
          if (user.id.isEmpty) {
            return const EmptyState(
              title: 'Profile not found',
              message: 'Your profile data is not available yet.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(userProfileProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ProfileHeader(user: user),
                const SizedBox(height: 16),
                if (mutationState.errorMessage != null) ...[
                  ErrorCard(
                    message: mutationState.errorMessage!,
                    onRetry: () {
                      ref.read(profileControllerProvider.notifier).clearError();
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                _ProfileDetails(user: user),
                const SizedBox(height: 16),
                _ProfileActions(
                  isLoading: mutationState.isLoading,
                  onEdit: () => _openEditProfile(context, ref, user),
                  onDelete: () => _confirmDeleteAccount(context, ref),
                  onLogout: () => _logout(context, ref),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openEditProfile(
    BuildContext context,
    WidgetRef ref,
    AppUser user,
  ) async {
    final formKey = GlobalKey<FormState>();
    final fullNameController = TextEditingController(text: user.fullName);
    final phoneController = TextEditingController(text: user.phone ?? '');
    final avatarUrlController = TextEditingController(text: user.avatarUrl ?? '');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return Consumer(
          builder: (consumerContext, sheetRef, _) {
            final mutationState = sheetRef.watch(profileControllerProvider);

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 8,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              child: Form(
                key: formKey,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Text(
                      'Edit Profile',
                      style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: fullNameController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: _validateFullName,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Phone number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: _validatePhone,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: avatarUrlController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Avatar URL',
                        prefixIcon: Icon(Icons.image_outlined),
                      ),
                      validator: _validateAvatarUrl,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: mutationState.isLoading
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              final result = await sheetRef
                                  .read(profileControllerProvider.notifier)
                                  .updateProfile(
                                    fullName: fullNameController.text,
                                    phone: phoneController.text,
                                    avatarUrl: avatarUrlController.text,
                                  );
                              if (result && sheetContext.mounted) {
                                Navigator.pop(sheetContext, true);
                              }
                            },
                      child: mutationState.isLoading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Changes'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    fullNameController.dispose();
    phoneController.dispose();
    avatarUrlController.dispose();

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
    }
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your account will be archived. Booking history remains stored for records.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'Optional',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final deleted = await ref
          .read(profileControllerProvider.notifier)
          .softDeleteAccount(deletionReason: reasonController.text);
      if (deleted) {
        await ref.read(authControllerProvider.notifier).logout();
        if (context.mounted) context.go(AppRoutes.login);
      }
    }

    reasonController.dispose();
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).logout();
    if (context.mounted) context.go(AppRoutes.login);
  }

  String? _validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.length < 3) return 'Full name must be at least 3 characters.';
    if (trimmed.length > 80) return 'Full name is too long.';
    return null;
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final validCharacters = RegExp(r'^[0-9+\-\s()]+$').hasMatch(trimmed);
    if (!validCharacters || trimmed.length < 8) {
      return 'Enter a valid phone number.';
    }
    if (trimmed.length > 24) return 'Phone number is too long.';
    return null;
  }

  String? _validateAvatarUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty) return 'Enter a valid image URL.';
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return 'Avatar URL must start with http or https.';
    }
    return null;
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _Avatar(user: user),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.fullName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: const TextStyle(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StatusChip(label: _roleLabel(user.role)),
                      _StatusChip(
                        label: user.isVerified ? 'Verified' : 'Unverified',
                        color: user.isVerified
                            ? AppColors.secondary
                            : AppColors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _roleLabel(UserRole role) {
    return switch (role) {
      UserRole.superAdmin => 'Super Admin',
      UserRole.admin => 'Admin',
      UserRole.user => 'User',
    };
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final avatarUrl = user.avatarUrl;

    return CircleAvatar(
      radius: 34,
      backgroundColor: AppColors.surfaceContainerLow,
      backgroundImage: avatarUrl == null || avatarUrl.isEmpty
          ? null
          : NetworkImage(avatarUrl),
      child: avatarUrl == null || avatarUrl.isEmpty
          ? Text(
              user.fullName.isEmpty ? '?' : user.fullName.characters.first.toUpperCase(),
              style: Theme.of(context).textTheme.titleLarge,
            )
          : null,
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          _DetailTile(
            icon: Icons.person_outline,
            label: 'Name',
            value: user.fullName,
          ),
          const Divider(height: 1),
          _DetailTile(
            icon: Icons.email_outlined,
            label: 'Email',
            value: user.email,
          ),
          const Divider(height: 1),
          _DetailTile(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: user.phone?.isNotEmpty == true ? user.phone! : 'Not set',
          ),
          const Divider(height: 1),
          _DetailTile(
            icon: Icons.image_outlined,
            label: 'Avatar URL',
            value: user.avatarUrl?.isNotEmpty == true ? user.avatarUrl! : 'Not set',
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}

class _ProfileActions extends StatelessWidget {
  const _ProfileActions({
    required this.isLoading,
    required this.onEdit,
    required this.onDelete,
    required this.onLogout,
  });

  final bool isLoading;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: AppColors.primary),
            title: const Text('Edit profile'),
            trailing: const Icon(Icons.chevron_right),
            onTap: isLoading ? null : onEdit,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: isLoading ? null : onLogout,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.error),
            title: const Text('Delete account'),
            subtitle: const Text('Soft delete your account data.'),
            onTap: isLoading ? null : onDelete,
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    this.color = AppColors.primary,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
