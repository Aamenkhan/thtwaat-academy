import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../constants/app_colors.dart';

class CertificateWidget extends StatelessWidget {
  final String studentName;
  final String courseName;
  final String issuedDate;
  final String verifyCode;

  const CertificateWidget({
    super.key,
    required this.studentName,
    required this.courseName,
    required this.issuedDate,
    required this.verifyCode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD4AF37), width: 8),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Container(
        margin: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          border:
              Border.all(color: const Color(0xFFD4AF37), width: 2),
        ),
        padding: const EdgeInsets.symmetric(
            horizontal: 32, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.school_rounded,
                      color: Colors.white, size: 28),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('THTWAAT ACADEMY',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          letterSpacing: 3,
                        )),
                    Text('Excellence in Education',
                        style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                            letterSpacing: 1.5)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: Color(0xFFD4AF37), thickness: 1.5),
            const SizedBox(height: 16),
            const Text('Certificate of Completion',
                style: TextStyle(
                  fontSize: 14,
                  letterSpacing: 2,
                  color: AppColors.textSecondary,
                )),
            const SizedBox(height: 12),
            const Text('This is to certify that',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textHint)),
            const SizedBox(height: 8),
            Text(
              studentName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text('has successfully completed the course',
                style: TextStyle(
                    fontSize: 12, color: AppColors.textHint)),
            const SizedBox(height: 10),
            Text(
              courseName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFFD4AF37), thickness: 1),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Date of Completion',
                        style: TextStyle(
                            fontSize: 10, color: AppColors.textHint)),
                    Text(issuedDate,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            fontSize: 13)),
                    const SizedBox(height: 12),
                    const Text('Authorized by',
                        style: TextStyle(
                            fontSize: 10, color: AppColors.textHint)),
                    const Text('Thtwaat Academy',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontSize: 13)),
                  ],
                ),
                Column(
                  children: [
                    QrImageView(
                      data:
                          'https://thtwaat.academy/verify/$verifyCode',
                      version: QrVersions.auto,
                      size: 70,
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: 4),
                    Text(verifyCode,
                        style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.textHint,
                            letterSpacing: 1.5)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
