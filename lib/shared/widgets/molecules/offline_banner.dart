import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/network/connectivity_service.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) {
      final connectivity = context.watch<ConnectivityService>();
      if (connectivity.isOnline) return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.warningYellow.withValues(alpha: 0.15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            message != null ? Icons.info_outline : Icons.wifi_off,
            size: 16,
            color: AppColors.warningYellow,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message ?? 'You are offline. Changes will sync when connected.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.deepSlate,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
