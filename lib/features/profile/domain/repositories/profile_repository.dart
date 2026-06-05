import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failure.dart';
import '../../../../shared/domain/entities/app_user.dart';

abstract interface class ProfileRepository {
  Future<Either<Failure, AppUser>> getCurrentUserProfile();

  Future<Either<Failure, AppUser>> updateProfile({
    required String fullName,
    String? phone,
    String? avatarUrl,
  });

  Future<Either<Failure, Unit>> softDeleteAccount({
    String? deletionReason,
  });
}
