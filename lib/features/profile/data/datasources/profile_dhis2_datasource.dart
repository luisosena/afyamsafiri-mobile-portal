import '../../../../core/services/dhis2_service.dart';
import '../mappers/profile_mappers.dart';
import '../models/profile_model.dart';
import 'profile_datasource.dart';

class ProfileDhis2DataSource implements ProfileDataSource {
  ProfileDhis2DataSource({required this.dhis2Service});

  final DHIS2Service dhis2Service;

  @override
  Future<ProfileModel> getProfile() async {
    final user = await dhis2Service.getCurrentUser();
    if (user == null) {
      throw Exception('No authenticated DHIS2 user found');
    }

    return mapD2UserToProfile(user);
  }

  @override
  Future<ProfileModel> updateProfile({
    String? fullName,
    String? phone,
    String? nationality,
    String? passportNumber,
  }) async {
    throw UnimplementedError('DHIS2 user profile update is not supported');
  }
}
