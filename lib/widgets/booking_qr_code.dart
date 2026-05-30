import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_colors.dart';

class BookingQrCode extends StatelessWidget {
  final String qrData;

  const BookingQrCode({super.key, required this.qrData});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.courtLine),
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, 4),
            blurRadius: 12,
            color: Colors.black.withValues(alpha: 0.06),
          ),
        ],
      ),
      child: Column(
        children: [
          QrImageView(
            data: qrData,
            version: QrVersions.auto,
            size: 200,
            errorCorrectionLevel: QrErrorCorrectLevel.H,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: AppColors.courtGreen,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: AppColors.courtGreen,
            ),
            backgroundColor: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            'Scan at check-in',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.courtShadow,
                  fontStyle: FontStyle.italic,
                ),
          ),
        ],
      ),
    );
  }
}
