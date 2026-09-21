import 'package:d2_touch/modules/auth/entities/user.entity.dart';
import '../models/profile_model.dart';

ProfileModel mapD2UserToProfile(User user) {
  final fullName = '${user.firstName} ${user.surname ?? ''}'.trim();
  final displayName = fullName.isNotEmpty
      ? fullName
      : (user.name != null && user.name!.trim().isNotEmpty
          ? user.name!.trim()
          : 'User');
  return ProfileModel(
    id: user.id ?? '',
    fullName: displayName,
    phone: user.phoneNumber,
  );
}

