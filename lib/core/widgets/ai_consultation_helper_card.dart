import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../services/ml_api_service.dart';
import 'app_svg_icon.dart';

/// Kartu ringkasan AI untuk Agenda Konsultasi (Mahasiswa) maupun
/// Ringkasan Kesiapan Bimbingan (Dosen).
class AiConsultationHelperCard extends StatelessWidget {
  final AiConsultationHelper helper;
  final String title;
  final String keyPointsLabel;
  final String recommendationPrefix;

  const AiConsultationHelperCard({
    super.key,
    required this.helper,
    required this.title,
    required this.keyPointsLabel,
    required this.recommendationPrefix,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppSvgIcon(AppIcons.magicWand, size: 17, color: AppColors.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  helper.model,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ],
          ),
          if (helper.summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              helper.summary,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.slate800,
                height: 1.45,
              ),
            ),
          ],
          if (helper.keyPoints.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              keyPointsLabel,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.slate700,
              ),
            ),
            const SizedBox(height: 5),
            ...helper.keyPoints.map(
              (point) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        point,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.slate800,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (helper.recommendation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$recommendationPrefix: ${helper.recommendation}',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate700,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
