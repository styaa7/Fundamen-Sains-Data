import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../models/user_profile_model.dart';
import '../models/user_role.dart';
import 'app_card.dart';
import 'app_svg_icon.dart';
import 'double_back_exit_scope.dart';
import 'skripsiflow_logo.dart';

class BentoResponsive {
  static const double desktopBreakpoint = 900;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;
}

class BentoNavItem {
  final String label;
  final String shortLabel;
  final String route;
  final IconData icon;
  final String? svgIcon;
  final int? badgeCount;
  final bool showInBottomNav;

  const BentoNavItem({
    required this.label,
    required this.shortLabel,
    required this.route,
    required this.icon,
    this.svgIcon,
    this.badgeCount,
    this.showInBottomNav = true,
  });
}

class BentoShell extends ConsumerWidget {
  final String activeRoute;
  final String title;
  final String? subtitle;
  final Widget? titleBadge;
  final Widget? desktopGreetingHeader;
  final Widget? mobileAppBarTitle;
  final List<Widget>? actions;
  final List<Widget>? mobileActions;
  final PreferredSizeWidget? bottom;
  final Widget child;
  final Future<void> Function()? onRefresh;
  final Widget? floatingActionButton;
  final bool showBottomNav;
  final bool showBackOnMobile;
  final bool useScrollView;
  final double desktopMaxWidth;
  final int pendingBadgeCount;

  const BentoShell({
    super.key,
    required this.activeRoute,
    required this.title,
    this.subtitle,
    this.titleBadge,
    this.desktopGreetingHeader,
    this.mobileAppBarTitle,
    this.actions,
    this.mobileActions,
    this.bottom,
    required this.child,
    this.onRefresh,
    this.floatingActionButton,
    this.showBottomNav = true,
    this.showBackOnMobile = false,
    this.useScrollView = true,
    this.desktopMaxWidth = 1220,
    this.pendingBadgeCount = 0,
  });

  List<BentoNavItem> _itemsForRole(UserRole? role) {
    switch (role) {
      case UserRole.dosen:
        return [
          const BentoNavItem(
            label: 'Dashboard Dosen',
            shortLabel: 'Dashboard',
            route: '/lecturer/dashboard',
            icon: Icons.grid_view_rounded,
          ),
          BentoNavItem(
            label: 'Review Pengajuan Topik',
            shortLabel: 'Review Topik',
            route: '/lecturer/submissions',
            icon: Icons.fact_check_outlined,
            badgeCount: pendingBadgeCount > 0 ? pendingBadgeCount : null,
          ),
          const BentoNavItem(
            label: 'Jadwal Konsultasi',
            shortLabel: 'Konsultasi',
            route: '/lecturer/consultations',
            icon: Icons.calendar_today_outlined,
            svgIcon: AppIcons.calendarCheck,
          ),
          const BentoNavItem(
            label: 'Mahasiswa Bimbingan',
            shortLabel: 'Bimbingan',
            route: '/lecturer/students',
            icon: Icons.groups_outlined,
          ),
          const BentoNavItem(
            label: 'AI Analytics Lab',
            shortLabel: 'AI Lab',
            route: '/analytics',
            icon: Icons.auto_graph_rounded,
            svgIcon: AppIcons.stars,
            showInBottomNav: false,
          ),
        ];
      case UserRole.admin:
        return [
          const BentoNavItem(
            label: 'Dashboard Admin',
            shortLabel: 'Dashboard',
            route: '/admin/dashboard',
            icon: Icons.grid_view_rounded,
          ),
          BentoNavItem(
            label: 'Verifikasi & Pengguna',
            shortLabel: 'Pengguna',
            route: '/admin/users',
            icon: Icons.verified_user_outlined,
            badgeCount: pendingBadgeCount > 0 ? pendingBadgeCount : null,
          ),
          const BentoNavItem(
            label: 'Rekapitulasi Topik',
            shortLabel: 'Topik',
            route: '/admin/topics',
            icon: Icons.topic_outlined,
          ),
          const BentoNavItem(
            label: 'Monitoring Kelulusan',
            shortLabel: 'Kelulusan',
            route: '/admin/theses',
            icon: Icons.insights_outlined,
            svgIcon: AppIcons.flagCheckered,
          ),
          const BentoNavItem(
            label: 'AI Analytics Lab',
            shortLabel: 'AI Lab',
            route: '/analytics',
            icon: Icons.auto_graph_rounded,
            svgIcon: AppIcons.stars,
            showInBottomNav: false,
          ),
        ];
      case UserRole.mahasiswa:
      default:
        return const [
          BentoNavItem(
            label: 'Dashboard',
            shortLabel: 'Dashboard',
            route: '/student/dashboard',
            icon: Icons.grid_view_rounded,
          ),
          BentoNavItem(
            label: 'Topik Skripsi',
            shortLabel: 'Topik',
            route: '/student/topic',
            icon: Icons.folder_copy_outlined,
          ),
          BentoNavItem(
            label: 'Jadwal Bimbingan',
            shortLabel: 'Konsultasi',
            route: '/student/consultation',
            icon: Icons.calendar_today_outlined,
            svgIcon: AppIcons.calendarCheck,
          ),
          BentoNavItem(
            label: 'Roadmap 8 Tahap',
            shortLabel: 'Roadmap',
            route: '/student/progress',
            icon: Icons.route_outlined,
            svgIcon: AppIcons.route,
          ),
          BentoNavItem(
            label: 'AI Analytics',
            shortLabel: 'AI Lab',
            route: '/analytics',
            icon: Icons.auto_graph_rounded,
            svgIcon: AppIcons.stars,
            showInBottomNav: false,
          ),
        ];
    }
  }

  String _rolePanelSubtitle(UserRole? role) {
    switch (role) {
      case UserRole.dosen:
        return 'Panel Dosen';
      case UserRole.admin:
        return 'Panel Admin';
      default:
        return 'Portal Bimbingan Skripsi';
    }
  }

  String? _profileRoute(UserRole? role) {
    switch (role) {
      case UserRole.dosen:
        return '/lecturer/profile';
      case UserRole.mahasiswa:
        return '/student/profile';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final user = auth.userProfile;
    final role = user?.role ?? auth.role;
    final navItems = _itemsForRole(role);
    final isDesktop = BentoResponsive.isDesktop(context);

    final bottomItems = navItems.where((i) => i.showInBottomNav).toList();
    final activeBottomIndex =
        bottomItems.indexWhere((i) => i.route == activeRoute);

    final Widget scaffold = isDesktop
        ? Scaffold(
        backgroundColor: AppColors.slate50,
        floatingActionButton: floatingActionButton,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DesktopSidebar(
              navItems: navItems,
              activeRoute: activeRoute,
              panelSubtitle: _rolePanelSubtitle(role),
              user: user,
              profileRoute: _profileRoute(role),
              onLogout: () async {
                await ref.read(authControllerProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DesktopTopBar(
                    title: title,
                    subtitle: subtitle,
                    titleBadge: titleBadge,
                    customGreeting: desktopGreetingHeader,
                    actions: actions,
                    bottom: bottom,
                  ),
                  Expanded(
                    child: _buildBodyContainer(
                      context,
                      isDesktop: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      )
        : Scaffold(
      backgroundColor: AppColors.slate50,
      floatingActionButton: floatingActionButton,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: showBackOnMobile,
        leadingWidth: !showBackOnMobile && mobileAppBarTitle == null ? 46 : null,
        titleSpacing: !showBackOnMobile && mobileAppBarTitle == null ? 10 : null,
        leading: showBackOnMobile
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    context.go(navItems.first.route);
                  }
                },
              )
            : (mobileAppBarTitle == null
                ? const Padding(
                    padding: EdgeInsets.only(left: 14),
                    child: Center(
                      child: SkripsiFlowLogo(size: 30, borderRadius: 9),
                    ),
                  )
                : null),
        title: mobileAppBarTitle ??
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.displayFont(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.slate500,
                    ),
                  ),
              ],
            ),
        actions: mobileActions ?? actions,
        bottom: bottom ??
            const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1, color: AppColors.border),
            ),
      ),
      body: _buildBodyContainer(context, isDesktop: false),
      bottomNavigationBar: showBottomNav && bottomItems.length >= 2
          ? _MobileBottomBar(
              items: bottomItems,
              currentIndex: activeBottomIndex,
              onTap: (index) {
                final target = bottomItems[index].route;
                if (target != activeRoute) {
                  context.go(target);
                }
              },
            )
          : null,
    );

    final dashboardRoute = navItems.first.route;
    if (activeRoute == dashboardRoute) {
      return DoubleBackExitScope(child: scaffold);
    }

    final canRoutePop = ModalRoute.of(context)?.canPop ?? false;
    return PopScope(
      canPop: canRoutePop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !context.mounted) return;
        GoRouter.maybeOf(context)?.go(dashboardRoute);
      },
      child: scaffold,
    );
  }

  Widget _buildBodyContainer(BuildContext context, {required bool isDesktop}) {
    final content = isDesktop
        ? Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktopMaxWidth),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: child,
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          );

    if (!useScrollView) {
      return isDesktop
          ? Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: desktopMaxWidth),
                child: child,
              ),
            )
          : child;
    }

    final scrollView = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: content,
    );

    if (onRefresh != null) {
      return RefreshIndicator(
        onRefresh: onRefresh!,
        color: AppColors.primary,
        child: scrollView,
      );
    }

    return scrollView;
  }
}

class _DesktopSidebar extends StatelessWidget {
  final List<BentoNavItem> navItems;
  final String activeRoute;
  final String panelSubtitle;
  final UserProfile? user;
  final String? profileRoute;
  final VoidCallback onLogout;

  const _DesktopSidebar({
    required this.navItems,
    required this.activeRoute,
    required this.panelSubtitle,
    required this.user,
    required this.profileRoute,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final initials = (user?.fullName ?? 'SF')
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    final identityMeta = user == null
        ? 'Akademik Kampus'
        : (user!.identifierNumber.isNotEmpty
            ? '${user!.role == UserRole.dosen ? 'NIDN' : 'NIM'}: ${user!.identifierNumber}'
            : user!.email);

    return Container(
      width: 260,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(right: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Column(
        children: [
          // Brand Lockup
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
            child: Row(
              children: [
                const SkripsiFlowLogo(size: 38, borderRadius: 11),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SkripsiFlow',
                        style: AppTheme.displayFont(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      Text(
                        panelSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),

          // Navigation Links
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: navItems.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final item = navItems[index];
                final isActive = item.route == activeRoute;

                return _SidebarNavTile(
                  item: item,
                  isActive: isActive,
                  onTap: () {
                    if (!isActive) context.go(item.route);
                  },
                );
              },
            ),
          ),

          // Bottom Account Card
          Padding(
            padding: const EdgeInsets.all(14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      initials.isEmpty ? 'U' : initials,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'Pengguna',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          identityMeta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.slate500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (profileRoute != null)
                    IconButton(
                      tooltip: 'Profil',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: const AppSvgIcon(
                        AppIcons.user,
                        size: 18,
                        color: AppColors.slate600,
                      ),
                      onPressed: () => context.push(profileRoute!),
                    ),
                  IconButton(
                    tooltip: 'Keluar',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    icon: const Icon(
                      Icons.logout_rounded,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    onPressed: onLogout,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? titleBadge;
  final Widget? customGreeting;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  const _DesktopTopBar({
    required this.title,
    this.subtitle,
    this.titleBadge,
    this.customGreeting,
    this.actions,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: customGreeting ??
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.displayFont(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.slate900,
                                  ),
                                ),
                              ),
                              if (titleBadge != null) ...[
                                const SizedBox(width: 10),
                                titleBadge!,
                              ],
                            ],
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.slate500,
                              ),
                            ),
                          ],
                        ],
                      ),
                ),
                if (actions != null && actions!.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < actions!.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        actions![i],
                      ],
                    ],
                  ),
              ],
            ),
          ),
          if (bottom != null) bottom!,
        ],
      ),
    );
  }
}

class _MobileBottomBar extends StatelessWidget {
  final List<BentoNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _MobileBottomBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isSelected = i == currentIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: EdgeInsets.symmetric(
                            horizontal: isSelected ? 16 : 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryLight
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: AnimatedScale(
                            scale: isSelected ? 1.06 : 1.0,
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            child: item.svgIcon != null
                                ? AppSvgIcon(
                                    item.svgIcon!,
                                    size: 20,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.slate400,
                                  )
                                : Icon(
                                    item.icon,
                                    size: 20,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.slate400,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 160),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.slate500,
                          ),
                          child: Text(
                            item.shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatefulWidget {
  final BentoNavItem item;
  final bool isActive;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_SidebarNavTile> createState() => _SidebarNavTileState();
}

class _SidebarNavTileState extends State<_SidebarNavTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isActive
        ? AppColors.primaryLight
        : (_isHovered ? AppColors.slate100 : Colors.transparent);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  if (widget.item.svgIcon != null)
                    AppSvgIcon(
                      widget.item.svgIcon!,
                      size: 19,
                      color: widget.isActive
                          ? AppColors.primary
                          : (_isHovered ? AppColors.slate800 : AppColors.slate500),
                    )
                  else
                    Icon(
                      widget.item.icon,
                      size: 19,
                      color: widget.isActive
                          ? AppColors.primary
                          : (_isHovered ? AppColors.slate800 : AppColors.slate500),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.item.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            widget.isActive ? FontWeight.w700 : FontWeight.w500,
                        color: widget.isActive
                            ? AppColors.primary
                            : AppColors.slate700,
                      ),
                    ),
                  ),
                  if (widget.item.badgeCount != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${widget.item.badgeCount}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BentoKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String? caption;
  final IconData icon;
  final String? svgIcon;
  final Color? accentColor;
  final Color? accentBackground;
  final Widget? trailingBadge;
  final VoidCallback? onTap;

  const BentoKpiCard({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    required this.icon,
    this.svgIcon,
    this.accentColor,
    this.accentBackground,
    this.trailingBadge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = accentColor ?? AppColors.primary;
    final bg = accentBackground ?? AppColors.primaryLight;

    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppColors.slate500,
                  ),
                ),
              ),
              if (trailingBadge != null)
                trailingBadge!
              else
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: svgIcon != null
                      ? AppSvgIcon(svgIcon!, size: 15, color: fg)
                      : Icon(icon, size: 15, color: fg),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.displayFont(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
            ),
          ),
          if (caption != null && caption!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BentoProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color color;
  final Color backgroundColor;

  const BentoProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color = AppColors.primary,
    this.backgroundColor = AppColors.slate100,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: double.infinity,
            height: height,
            color: backgroundColor,
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: animatedValue <= 0 ? 0.0 : animatedValue.clamp(0.02, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class BentoCountUpText extends StatelessWidget {
  final double value;
  final int decimals;
  final String prefix;
  final String suffix;
  final TextStyle? style;

  const BentoCountUpText({
    super.key,
    required this.value,
    this.decimals = 0,
    this.prefix = '',
    this.suffix = '',
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return Text(
          '$prefix${animatedValue.toStringAsFixed(decimals)}$suffix',
          style: style,
        );
      },
    );
  }
}

class BentoResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final int desktopColumns;
  final double spacing;
  final double runSpacing;
  final bool equalRowHeight;

  const BentoResponsiveGrid({
    super.key,
    required this.children,
    this.desktopColumns = 2,
    this.spacing = 14,
    this.runSpacing = 14,
    this.equalRowHeight = true,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final isDesktop = BentoResponsive.isDesktop(context);
    if (!isDesktop || desktopColumns <= 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: runSpacing),
            children[i],
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < children.length; i += desktopColumns) {
      final rowItems = <Widget>[];
      for (int c = 0; c < desktopColumns; c++) {
        if (c > 0) rowItems.add(SizedBox(width: spacing));
        final idx = i + c;
        rowItems.add(
          Expanded(
            child: idx < children.length ? children[idx] : const SizedBox.shrink(),
          ),
        );
      }
      final row = Row(
        crossAxisAlignment: equalRowHeight
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.start,
        children: rowItems,
      );
      if (rows.isNotEmpty) rows.add(SizedBox(height: runSpacing));
      rows.add(equalRowHeight ? IntrinsicHeight(child: row) : row);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class BentoPillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final IconData? icon;
  final String? svgIcon;

  const BentoPillBadge({
    super.key,
    required this.label,
    this.color = AppColors.primary,
    this.backgroundColor = AppColors.primaryLight,
    this.icon,
    this.svgIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (svgIcon != null) ...[
            AppSvgIcon(svgIcon!, size: 13, color: color),
            const SizedBox(width: 5),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
