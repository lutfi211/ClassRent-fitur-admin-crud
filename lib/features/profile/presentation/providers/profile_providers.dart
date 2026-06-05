import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_client_provider.dart';
import '../../../../core/supabase/supabase_service.dart';
import '../../../../shared/domain/entities/app_user.dart';
import '../../data/repositories/supabase_profile_repository.dart';
import '../../domain/repositories/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return SupabaseProfileRepository(
    SupabaseService(ref.watch(supabaseClientProvider)),
  );
});

final userProfileProvider = FutureProvider<AppUser>((ref) async {
  final result = await ref.watch(profileRepositoryProvider).getCurrentUserProfile();
  return result.match((failure) => throw failure, (user) => user);
});

final profileControllerProvider =
    StateNotifierProvider<ProfileController, ProfileMutationState>((ref) {
  return ProfileController(ref);
});

class ProfileController extends StateNotifier<ProfileMutationState> {
  ProfileController(this._ref) : super(const ProfileMutationState());

  final Ref _ref;

  Future<bool> updateProfile({
    required String fullName,
    String? phone,
    String? avatarUrl,
  }) async {
    state = const ProfileMutationState(isLoading: true);
    final result = await _ref.read(profileRepositoryProvider).updateProfile(
          fullName: fullName,
          phone: phone,
          avatarUrl: avatarUrl,
        );

    return result.match(
      (failure) {
        state = ProfileMutationState(errorMessage: failure.message);
        return false;
      },
      (_) {
        state = const ProfileMutationState();
        _ref.invalidate(userProfileProvider);
        return true;
      },
    );
  }

  Future<bool> softDeleteAccount({String? deletionReason}) async {
    state = const ProfileMutationState(isLoading: true);
    final result = await _ref.read(profileRepositoryProvider).softDeleteAccount(
          deletionReason: deletionReason,
        );

    return result.match(
      (failure) {
        state = ProfileMutationState(errorMessage: failure.message);
        return false;
      },
      (_) {
        state = const ProfileMutationState();
        _ref.invalidate(userProfileProvider);
        return true;
      },
    );
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = const ProfileMutationState();
    }
  }
}

class ProfileMutationState {
  const ProfileMutationState({
    this.isLoading = false,
    this.errorMessage,
  });

  final bool isLoading;
  final String? errorMessage;
}
