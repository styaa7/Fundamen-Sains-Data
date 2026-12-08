import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../services/ml_api_service.dart';
import 'app_svg_icon.dart';
import 'bento_shell.dart';

/// Kartu hasil ulasan kualitatif & alternatif judul dari Gemini AI Advisor.
class AiTopicReviewCard extends StatelessWidget {
  final AiTopicReview review;
  final ValueChanged<String>? onApplyTitle;

  const AiTopicReviewCard({
    super.key,
    required this.review,
    this.onApplyTitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const AppSvgIcon(
                  AppIcons.stars,
                  size: 17,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ulasan & Saran AI',
                  style: AppTheme.displayFont(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                ),
              ),
              BentoPillBadge(
                label: review.model,
                color: AppColors.accent,
                backgroundColor: AppColors.accentLight,
              ),
            ],
          ),
          if (review.summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              review.summary,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.slate700,
                height: 1.45,
              ),
            ),
          ],
          if (review.strengths.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildBulletSection(
              title: 'Kelebihan Usulan',
              items: review.strengths,
              dotColor: AppColors.success,
              icon: Icons.check_circle_outline_rounded,
            ),
          ],
          if (review.improvements.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildBulletSection(
              title: 'Saran Perbaikan',
              items: review.improvements,
              dotColor: AppColors.warning,
              icon: Icons.tips_and_updates_outlined,
            ),
          ],
          if (review.titleSuggestions.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            const Text(
              'Alternatif Judul Akademik',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.slate800,
              ),
            ),
            const SizedBox(height: 8),
            ...review.titleSuggestions.map(
              (suggested) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.slate50,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          suggested,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slate800,
                            height: 1.35,
                          ),
                        ),
                      ),
                      if (onApplyTitle != null) ...[
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => onApplyTitle!(suggested),
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.accentLight,
                            foregroundColor: AppColors.accent,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Pakai',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBulletSection({
    required String title,
    required List<String> items,
    required Color dotColor,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: dotColor),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.slate800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.slate700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
