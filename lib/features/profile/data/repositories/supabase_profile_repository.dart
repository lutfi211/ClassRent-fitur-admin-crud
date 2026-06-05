import 'package:fpdart/fpdart.dart';

import '../../../../core/constants/supabase_tables.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/supabase/supabase_service.dart';
import '../../../../shared/data/dto/app_user_dto.dart';
import '../../../../shared/domain/entities/app_user.dart';
import '../../domain/repositories/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  const SupabaseProfileRepository(this._service);

  final SupabaseService _service;

  @override
  Future<Either<Failure, AppUser>> getCurrentUserProfile() async {
    try {
      final userId = _currentUserId;
      if (userId == null) {
        return left(const AuthFailure('User session is not available.'));
      }

      final row = await _service.requireClient
          .from(SupabaseTables.users)
          .select('id,email,full_name,phone,avatar_url,role,is_verified')
          .eq('id', userId)
          .isFilter('deleted_at', null)
          .single();

      return right(AppUserDto.fromJson(row));
    } catch (error) {
      return left(UnknownFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, AppUser>> updateProfile({
    required String fullName,
    String? phone,
    String? avatarUrl,
  }) async {
    try {
      final userId = _currentUserId;
      if (userId == null) {
        return left(const AuthFailure('User session is not available.'));
      }

      final row = await _service.requireClient
          .from(SupabaseTables.users)
          .update({
            'full_name': fullName.trim(),
            'phone': _emptyToNull(phone),
            'avatar_url': _emptyToNull(avatarUrl),
          })
          .eq('id', userId)
          .isFilter('deleted_at', null)
          .select('id,email,full_name,phone,avatar_url,role,is_verified')
          .single();

      return right(AppUserDto.fromJson(row));
    } catch (error) {
      return left(UnknownFailure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> softDeleteAccount({
    String? deletionReason,
  }) async {
    try {
      final userId = _currentUserId;
      if (userId == null) {
        return left(const AuthFailure('User session is not available.'));
      }

      await _service.requireClient
          .from(SupabaseTables.users)
          .update({
            'deleted_at': DateTime.now().toIso8601String(),
            'deletion_reason': _emptyToNull(deletionReason),
            'fcm_token': null,
          })
          .eq('id', userId)
          .isFilter('deleted_at', null);

      return right(unit);
    } catch (error) {
      return left(UnknownFailure(error.toString()));
    }
  }

  String? get _currentUserId => _service.requireClient.auth.currentUser?.id;

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
