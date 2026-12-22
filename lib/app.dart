import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/network/connectivity_service.dart';
import 'core/providers/sync_provider.dart';
import 'core/router/app_router.dart';
import 'core/services/dhis2_service.dart';
import 'core/services/mediator_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/datasources/auth_dhis2_datasource.dart';
import 'features/auth/data/datasources/auth_mock_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/notifications/data/datasources/notification_mock_datasource.dart';
import 'features/notifications/data/repositories/notification_repository_impl.dart';
import 'features/notifications/presentation/providers/notification_provider.dart';
import 'features/profile/data/datasources/profile_dhis2_datasource.dart';
import 'features/profile/data/datasources/profile_mock_datasource.dart';
import 'features/profile/data/repositories/profile_repository_impl.dart';
import 'features/profile/presentation/providers/profile_provider.dart';
import 'features/booking/data/datasources/booking_dhis2_datasource.dart';
import 'features/booking/data/datasources/booking_mock_datasource.dart';
import 'features/booking/data/repositories/booking_repository_impl.dart';
import 'features/booking/presentation/providers/booking_provider.dart';

class AfyaMsafiriApp extends StatelessWidget {
  const AfyaMsafiriApp({
    super.key,
    this.dhis2Service,
    this.mediatorService,
  });

  final DHIS2Service? dhis2Service;
  final MediatorService? mediatorService;

  @override
  Widget build(BuildContext context) {
    final service = dhis2Service;
    return MultiProvider(
      providers: [
        Provider<bool>.value(
          value: service == null,
        ),
        ChangeNotifierProvider(
          create: (_) => ConnectivityService()..checkConnectivity()..startMonitoring(),
        ),
        if (service != null) ...[
          Provider<DHIS2Service>.value(value: service),
          ChangeNotifierProvider(
            create: (_) => SyncProvider(dhis2Service: service),
          ),
        ],
        if (mediatorService != null)
          Provider<MediatorService>.value(value: mediatorService!),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            authRepository: AuthRepositoryImpl(
              remoteDataSource: service != null
                  ? AuthDhis2DataSource(dhis2Service: service)
                  : AuthMockDataSource(),
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationProvider(
            notificationRepository: NotificationRepositoryImpl(
              remoteDataSource: NotificationMockDataSource(),
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileProvider(
            profileRepository: ProfileRepositoryImpl(
              remoteDataSource: service != null
                  ? ProfileDhis2DataSource(dhis2Service: service)
                  : ProfileMockDataSource(),
            ),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => BookingProvider(
            bookingRepository: BookingRepositoryImpl(
              remoteDataSource: service != null
                  ? BookingDhis2DataSource(
                      dhis2Service: service,
                      mediatorService: mediatorService,
                    )
                  : BookingMockDataSource(),
            ),
          ),
        ),
      ],
      child: MaterialApp.router(
        title: 'AfyaMsafiri',
        theme: AppTheme.light,
        routerConfig: AppRouter.router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}