import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/error_reporter.dart';
import '../../../models/app_user.dart';
import '../../auth/data/auth_failure.dart';
import '../../auth/data/auth_repository.dart';
import '../data/user_profile_repository.dart';

part 'profile_state.dart';

/// Завантаження та редагування профілю користувача (ФВ 4).
///
/// Дані профілю надходять із потоку [AuthRepository.userChanges]:
/// після збереження імені чи фото Firebase надсилає оновленого
/// користувача, і стан оновлюється автоматично. Після успішного
/// збереження профіль дублюється в Firestore через [UserProfileRepository]
/// (колекція `users`).
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({
    required AuthRepository repository,
    required UserProfileRepository profiles,
    required AppUser initialUser,
  }) : _repository = repository,
       _profiles = profiles,
       super(ProfileState(user: initialUser)) {
    _subscription = repository.userChanges().listen((user) {
      // null приходить під час виходу — екран профілю тоді вже закривається.
      if (user != null) {
        emit(state.copyWith(user: user, failure: state.failure));
      }
    });
  }

  final AuthRepository _repository;
  final UserProfileRepository _profiles;
  late final StreamSubscription<AppUser?> _subscription;

  /// Зберігає зміни профілю та/або пароля.
  ///
  /// [updateProfile] — чи змінилися ім'я або фото ([photoUrl] = null
  /// видаляє фото). [currentPassword] і [newPassword] передаються, лише
  /// якщо користувач заповнив блок «Зміна пароля».
  Future<void> saveChanges({
    required bool updateProfile,
    required String displayName,
    required String? photoUrl,
    String? currentPassword,
    String? newPassword,
  }) async {
    if (state.isSaving) return;
    final changePassword = currentPassword != null && newPassword != null;

    emit(state.copyWith(status: ProfileStatus.saving));
    try {
      if (updateProfile) {
        await _repository.updateProfile(
          displayName: displayName,
          photoUrl: photoUrl,
        );
        await _syncProfile();
      }
      if (currentPassword != null && newPassword != null) {
        await _repository.changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
      }
      emit(
        state.copyWith(
          user: _repository.currentUser,
          status: ProfileStatus.saved,
          passwordChanged: changePassword,
        ),
      );
    } on AuthFailure catch (failure) {
      emit(state.copyWith(status: ProfileStatus.failure, failure: failure));
    } catch (_) {
      emit(
        state.copyWith(
          status: ProfileStatus.failure,
          failure: AuthFailure.unknown,
        ),
      );
    }
  }

  /// Записує актуальний профіль у Firestore. Помилка не блокує збереження
  /// в Firebase Authentication: вона лише потрапляє в Sentry.
  Future<void> _syncProfile() async {
    final user = _repository.currentUser;
    if (user == null) return;
    try {
      await _profiles.saveProfile(user);
    } catch (error, stackTrace) {
      await ErrorReporter.recordError(
        error,
        stackTrace,
        reason: 'profile_sync',
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
