import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/molecules/summary_row.dart';
import '../providers/booking_provider.dart';
import '../widgets/qr_code_widget.dart';

class BookingConfirmedScreen extends StatelessWidget {
  const BookingConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BookingProvider>();
    final booking = provider.booking;
    final bookingId = booking.effectiveBookingId;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.containerPadding,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppColors.successGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: AppColors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Booking Confirmed',
                style: AppTextStyles.heading1.copyWith(fontSize: 22),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Your traveler surveillance form has been submitted successfully.',
                style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),

              // QR Code block
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.lightAccent,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                ),
                child: Column(
                  children: [
                    QrCodeWidget(
                      bookingID: bookingId,
                      arrivalDate: booking.arrivalDate,
                      portOfEntryUid: booking.portOfEntryUid,
                      size: 160,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Present this QR code at the point of entry',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textMuted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Booking ID / Reference Code
              if (bookingId.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.lightAccent,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Booking ID',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        bookingId,
                        style: AppTextStyles.heading1.copyWith(
                          fontSize: 20,
                          color: AppColors.primaryBlue,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              // Traveler details summary
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  border: Border.all(
                    color: AppColors.deepSlate.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Traveler Details',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepSlate,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SummaryRow(
                      label: 'Traveler Name',
                      value: '${booking.firstName} '
                          '${booking.middleName.isNotEmpty ? '${booking.middleName} ' : ''}'
                          '${booking.surname}',
                    ),
                    const Divider(height: 1),
                    SummaryRow(
                      label: 'Passport Number',
                      value: booking.passportNumber,
                    ),
                    const Divider(height: 1),
                    SummaryRow(
                      label: 'Arrival Date',
                      value: booking.arrivalDate != null
                          ? DateFormatter.formatDate(booking.arrivalDate!)
                          : '---',
                    ),
                    const Divider(height: 1),
                    SummaryRow(
                      label: 'Port of Entry',
                      value: booking.portOfEntry,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // View in My Bookings
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    provider.reset();
                    context.go('/bookings');
                  },
                  child: const Text('View in My Bookings'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Back to Home
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () {
                    provider.reset();
                    context.go('/home');
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                  ),
                  child: const Text('Back to Home'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
