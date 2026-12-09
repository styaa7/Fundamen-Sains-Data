import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/services/server_health_service.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bento_shell.dart';

class ServerStatusMonitorCard extends StatelessWidget {
  final ServerHealthReport? report;
  final bool isChecking;
  final VoidCallback onRefresh;

  const ServerStatusMonitorCard({
    super.key,
    required this.report,
    required this.isChecking,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktop = BentoResponsive.isDesktop(context);
    final items = report?.items ?? _placeholderItems();

    final summaryBadge = _buildSummaryBadge(items);
    final lastCheckedLabel = report != null
        ? 'Dicek ${DateFormat('HH:mm:ss').format(report!.checkedAt)}'
        : (isChecking ? 'Memeriksa koneksi server...' : 'Belum diperiksa');

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.dns_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Status Server & Layanan',
                          style: AppTheme.displayFont(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                        summaryBadge,
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      lastCheckedLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.slate500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: isChecking ? null : onRefresh,
                icon: isChecking
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(isChecking ? 'Mengecek...' : 'Cek Ulang'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: const Size(0, 36),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isDesktop && items.length >= 4)
            Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _ServerItemTile(item: items[0], isChecking: isChecking && report == null)),
                      const SizedBox(width: 12),
                      Expanded(child: _ServerItemTile(item: items[1], isChecking: isChecking && report == null)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _ServerItemTile(item: items[2], isChecking: isChecking && report == null)),
                      const SizedBox(width: 12),
                      Expanded(child: _ServerItemTile(item: items[3], isChecking: isChecking && report == null)),
                    ],
                  ),
                ),
              ],
            )
          else
            Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _ServerItemTile(
                    item: items[i],
                    isChecking: isChecking && report == null,
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryBadge(List<ServerHealthItem> items) {
    if (report == null && isChecking) {
      return const BentoPillBadge(
        label: 'Memeriksa...',
        color: AppColors.info,
        backgroundColor: AppColors.infoLight,
      );
    }

    final total = items.length;
    final active = items.where((i) => i.status == ServerStatusState.active).length;
    final inactive = items.where((i) => i.status == ServerStatusState.inactive).length;

    if (active == total) {
      return BentoPillBadge(
        label: '$active/$total Aktif',
        color: AppColors.success,
        backgroundColor: AppColors.successLight,
      );
    }
    if (inactive == total) {
      return BentoPillBadge(
        label: '0/$total Aktif',
        color: AppColors.danger,
        backgroundColor: AppColors.dangerLight,
      );
    }
    return BentoPillBadge(
      label: '$active/$total Aktif',
      color: AppColors.warning,
      backgroundColor: AppColors.warningLight,
    );
  }

  List<ServerHealthItem> _placeholderItems() {
    final now = DateTime.now();
    return [
      ServerHealthItem(
        id: 'supabase',
        name: 'Supabase DB & Auth',
        endpointLabel: 'Memeriksa host...',
        status: ServerStatusState.checking,
        latencyMs: null,
        summary: 'Mengecek koneksi database & autentikasi...',
        checkedAt: now,
      ),
      ServerHealthItem(
        id: 'ml_api',
        name: 'ML API Server (FastAPI)',
        endpointLabel: 'Memeriksa host...',
        status: ServerStatusState.checking,
        latencyMs: null,
        summary: 'Mengecek layanan ML & model .joblib...',
        checkedAt: now,
      ),
      ServerHealthItem(
        id: 'ai_advisor',
        name: 'AI Advisor Provider (LLM)',
        endpointLabel: 'Memeriksa provider...',
        status: ServerStatusState.checking,
        latencyMs: null,
        summary: 'Mengecek kesiapan API provider AI...',
        checkedAt: now,
      ),
      ServerHealthItem(
        id: 'edge_functions',
        name: 'Supabase Edge Functions',
        endpointLabel: 'Memeriksa fungsi...',
        status: ServerStatusState.checking,
        latencyMs: null,
        summary: 'Mengecek 3 fungsi serverless...',
        checkedAt: now,
      ),
    ];
  }
}

class _ServerItemTile extends StatelessWidget {
  final ServerHealthItem item;
  final bool isChecking;

  const _ServerItemTile({
    required this.item,
    required this.isChecking,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStatus = isChecking ? ServerStatusState.checking : item.status;
    final palette = _statusPalette(effectiveStatus);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: effectiveStatus == ServerStatusState.inactive
              ? AppColors.danger.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: palette.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  palette.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: palette.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  item.endpointLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.slate500,
                  ),
                ),
              ),
              if (item.latencyMs != null) ...[
                const SizedBox(width: 8),
                Text(
                  '${item.latencyMs} ms',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate600,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.summary,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.slate700,
              height: 1.35,
            ),
          ),
          if (item.subItems.isNotEmpty) ...[
            const SizedBox(height: 9),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.subItems.map((sub) {
                final Color subColor;
                final Color subBg;
                final Color borderColor;
                final Color labelColor;
                if (sub.isOnline) {
                  subColor = AppColors.success;
                  subBg = AppColors.successLight;
                  borderColor = AppColors.success.withValues(alpha: 0.35);
                  labelColor = AppColors.slate700;
                } else if (sub.isOptionalUnconfigured) {
                  subColor = AppColors.slate500;
                  subBg = AppColors.slate100;
                  borderColor = AppColors.slate300;
                  labelColor = AppColors.slate600;
                } else {
                  subColor = AppColors.danger;
                  subBg = AppColors.dangerLight;
                  borderColor = AppColors.danger.withValues(alpha: 0.35);
                  labelColor = AppColors.danger;
                }
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: borderColor,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: subColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        sub.name,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: labelColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: subBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          sub.detail,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: subColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  _StatusPalette _statusPalette(ServerStatusState state) {
    switch (state) {
      case ServerStatusState.checking:
        return const _StatusPalette(
          label: 'Mengecek',
          color: AppColors.info,
          background: AppColors.infoLight,
        );
      case ServerStatusState.active:
        return const _StatusPalette(
          label: 'Aktif',
          color: AppColors.success,
          background: AppColors.successLight,
        );
      case ServerStatusState.degraded:
        return const _StatusPalette(
          label: 'Terbatas',
          color: AppColors.warning,
          background: AppColors.warningLight,
        );
      case ServerStatusState.inactive:
        return const _StatusPalette(
          label: 'Tidak Aktif',
          color: AppColors.danger,
          background: AppColors.dangerLight,
        );
    }
  }
}

class _StatusPalette {
  final String label;
  final Color color;
  final Color background;

  const _StatusPalette({
    required this.label,
    required this.color,
    required this.background,
  });
}
