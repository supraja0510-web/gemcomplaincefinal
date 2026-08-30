import 'package:flutter/material.dart';
import '../models/verification_status.dart';
import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  final VerificationStatus status;
  final String? overrideLabel;

  const StatusChip({super.key, required this.status, this.overrideLabel});

  ({Color fg, Color bg, IconData icon, String label}) _visuals() {
    switch (status) {
      case VerificationStatus.verified:
        return (fg: AppColors.verified, bg: AppColors.verifiedBg, icon: Icons.check_circle, label: 'Verified');
      case VerificationStatus.review:
        return (fg: AppColors.review, bg: AppColors.reviewBg, icon: Icons.error_outline, label: 'Review Required');
      case VerificationStatus.invalid:
        return (fg: AppColors.invalid, bg: AppColors.invalidBg, icon: Icons.cancel, label: 'Invalid');
      case VerificationStatus.processing:
        return (fg: AppColors.processing, bg: AppColors.processingBg, icon: Icons.autorenew, label: 'Processing');
      case VerificationStatus.notUploaded:
        return (fg: AppColors.pending, bg: AppColors.pendingBg, icon: Icons.upload_file, label: 'Not Uploaded');
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _visuals();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: v.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == VerificationStatus.processing)
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2, color: v.fg),
            )
          else
            Icon(v.icon, size: 14, color: v.fg),
          const SizedBox(width: 5),
          Text(
            overrideLabel ?? v.label,
            style: TextStyle(color: v.fg, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
