import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/qr_utils.dart';

class QrCodeWidget extends StatelessWidget {
  const QrCodeWidget({
    super.key,
    required this.bookingID,
    this.arrivalDate,
    this.portOfEntryUid,
    this.size = 140,
    this.showLabel = true,
  });

  final String bookingID;
  final DateTime? arrivalDate;
  final String? portOfEntryUid;
  final double size;
  final bool showLabel;

  /// Builds the encoded QR payload for the border-control contract:
  /// `{"bookingID":...,"arrivalDate":"yyyy-MM-ddTHH:mm:ss.mmm","portOfEntry":"<ouUid>"}`
  ///
  /// Exposed so tests can assert the exact bytes the QR renders.
  static String buildQrData({
    required String bookingID,
    DateTime? arrivalDate,
    String? portOfEntryUid,
  }) {
    return QrUtils.generateQRData(
      bookingID: bookingID,
      arrivalDate:
          arrivalDate != null ? QrUtils.formatArrivalDate(arrivalDate) : '',
      portOfEntry: portOfEntryUid ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final qrData = buildQrData(
      bookingID: bookingID,
      arrivalDate: arrivalDate,
      portOfEntryUid: portOfEntryUid,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: AppColors.deepSlate.withValues(alpha: 0.1),
            ),
          ),
          padding: const EdgeInsets.all(8),
          child: QrImageView(
            data: qrData,
            version: QrVersions.auto,
            backgroundColor: AppColors.white,
            eyeStyle: QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: AppColors.deepSlate,
            ),
            dataModuleStyle: QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: AppColors.deepSlate,
            ),
          ),
        ),
        if (showLabel && bookingID.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            bookingID,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.deepSlate,
              letterSpacing: 1,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            'Scan to verify',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}
