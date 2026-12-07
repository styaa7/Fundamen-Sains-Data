import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

enum SkripsiFlowLogoVariant {
  /// Ikon utama: latar Deep Editorial Teal (`#0F766E`) dengan simbol putih bersih.
  solid,

  /// Varian terang: latar putih (`#FFFFFF`) berbingkai halus dengan simbol teal.
  light,
}

/// Logo vektor presisi **SkripsiFlow** (Konsep Toga Ribbon Flow).
///
/// Dirender dengan `CustomPainter` berbasis koordinat ternormalisasi `0..100`
/// sehingga selalu tajam pada ukuran 24px hingga 120px+ di Web, Mobile, dan Desktop.
class SkripsiFlowLogo extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final SkripsiFlowLogoVariant variant;

  const SkripsiFlowLogo({
    super.key,
    this.size = 40,
    this.borderRadius,
    this.variant = SkripsiFlowLogoVariant.solid,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.24);
    final isSolid = variant == SkripsiFlowLogoVariant.solid;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isSolid ? AppColors.primary : AppColors.white,
        borderRadius: BorderRadius.circular(radius),
        border: isSolid
            ? null
            : Border.all(
                color: AppColors.border,
                width: (size * 0.025).clamp(1.0, 2.0),
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        size: Size.square(size),
        painter: _TogaRibbonFlowPainter(isSolid: isSolid),
      ),
    );
  }
}

class _TogaRibbonFlowPainter extends CustomPainter {
  final bool isSolid;

  const _TogaRibbonFlowPainter({required this.isSolid});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    Offset pt(double x, double y) => Offset((x / 100.0) * w, (y / 100.0) * h);
    double sc(double v) => (v / 100.0) * w;

    final bgColor = isSolid ? AppColors.primary : AppColors.white;
    final fgColor = isSolid ? AppColors.white : AppColors.primary;
    const amberColor = Color(0xFFF59E0B);
    final sparkFill = isSolid ? const Color(0xFFF0FDFA) : AppColors.primaryLight;
    final sparkDot = isSolid ? AppColors.accent : AppColors.accent;

    // 1. Papan atas topi wisuda (diamond geometris)
    final diamondPath = Path()
      ..moveTo(pt(50, 20).dx, pt(50, 20).dy)
      ..lineTo(pt(78.5, 33.5).dx, pt(78.5, 33.5).dy)
      ..lineTo(pt(50, 47).dx, pt(50, 47).dy)
      ..lineTo(pt(21.5, 33.5).dx, pt(21.5, 33.5).dy)
      ..close();
    canvas.drawPath(diamondPath, Paint()..color = fgColor);

    // 2. Mahkota bawah topi (terpisah celah ruang negatif bersih)
    final crownPath = Path()
      ..moveTo(pt(33.5, 42.6).dx, pt(33.5, 42.6).dy)
      ..lineTo(pt(50, 50.5).dx, pt(50, 50.5).dy)
      ..lineTo(pt(66.5, 42.6).dx, pt(66.5, 42.6).dy)
      ..lineTo(pt(66.5, 53.5).dx, pt(66.5, 53.5).dy)
      ..quadraticBezierTo(
        pt(50, 62.5).dx,
        pt(50, 62.5).dy,
        pt(33.5, 53.5).dx,
        pt(33.5, 53.5).dy,
      )
      ..close();
    canvas.drawPath(crownPath, Paint()..color = fgColor);

    // 3. Celah garis tali di atas topi agar kurva terbaca tegas
    final innerCordCut = Path()
      ..moveTo(pt(50.0, 33.5).dx, pt(50.0, 33.5).dy)
      ..cubicTo(
        pt(34.5, 35.0).dx,
        pt(34.5, 35.0).dy,
        pt(24.5, 40.8).dx,
        pt(24.5, 40.8).dy,
        pt(24.5, 50.0).dx,
        pt(24.5, 50.0).dy,
      );
    canvas.drawPath(
      innerCordCut,
      Paint()
        ..color = bgColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = sc(6.0)
        ..strokeCap = StrokeCap.round,
    );

    // 4. Pita tunggal menyambung utuh: pusat topi -> rumbai -> gelombang naik ke spark AI
    final continuousRibbon = Path()
      ..moveTo(pt(50.0, 33.5).dx, pt(50.0, 33.5).dy)
      ..cubicTo(
        pt(34.5, 35.0).dx,
        pt(34.5, 35.0).dy,
        pt(24.5, 40.8).dx,
        pt(24.5, 40.8).dy,
        pt(24.5, 53.0).dx,
        pt(24.5, 53.0).dy,
      )
      ..cubicTo(
        pt(24.5, 74.0).dx,
        pt(24.5, 74.0).dy,
        pt(36.0, 79.0).dx,
        pt(36.0, 79.0).dy,
        pt(50.0, 77.5).dx,
        pt(50.0, 77.5).dy,
      )
      ..cubicTo(
        pt(64.0, 76.0).dx,
        pt(64.0, 76.0).dy,
        pt(69.5, 67.5).dx,
        pt(69.5, 67.5).dy,
        pt(75.5, 57.5).dx,
        pt(75.5, 57.5).dy,
      );
    canvas.drawPath(
      continuousRibbon,
      Paint()
        ..color = fgColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = sc(3.8)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 5. Kancing pusat topi wisuda (menutup pangkal kurva agar keluar mulus)
    final buttonCenter = pt(50, 33.5);
    canvas.drawOval(
      Rect.fromCenter(
        center: buttonCenter,
        width: sc(8.2),
        height: sc(4.8),
      ),
      Paint()..color = bgColor,
    );

    // 6. Pin rumbai emas (aksen hangat akademik) dengan halo bersih
    final amberCenter = pt(24.5, 55.8);
    canvas.drawCircle(amberCenter, sc(5.1), Paint()..color = bgColor);
    canvas.drawCircle(amberCenter, sc(3.7), Paint()..color = amberColor);

    // 7. Bintang AI 4-sudut cekung (spark) & titik pusat Indigo di ujung kurva naik
    final sparkHalo = _buildSparkPath(pt, 75.5, 57.5, 9.5, 2.1);
    canvas.drawPath(sparkHalo, Paint()..color = bgColor);

    final sparkPath = _buildSparkPath(pt, 75.5, 57.5, 8.0, 1.6);
    canvas.drawPath(sparkPath, Paint()..color = sparkFill);
    canvas.drawCircle(pt(75.5, 57.5), sc(1.8), Paint()..color = sparkDot);
  }

  Path _buildSparkPath(
    Offset Function(double x, double y) pt,
    double sx,
    double sy,
    double r,
    double c,
  ) {
    final top = pt(sx, sy - r);
    final right = pt(sx + r, sy);
    final bottom = pt(sx, sy + r);
    final left = pt(sx - r, sy);

    return Path()
      ..moveTo(top.dx, top.dy)
      ..quadraticBezierTo(
        pt(sx + c, sy - c).dx,
        pt(sx + c, sy - c).dy,
        right.dx,
        right.dy,
      )
      ..quadraticBezierTo(
        pt(sx + c, sy + c).dx,
        pt(sx + c, sy + c).dy,
        bottom.dx,
        bottom.dy,
      )
      ..quadraticBezierTo(
        pt(sx - c, sy + c).dx,
        pt(sx - c, sy + c).dy,
        left.dx,
        left.dy,
      )
      ..quadraticBezierTo(
        pt(sx - c, sy - c).dx,
        pt(sx - c, sy - c).dy,
        top.dx,
        top.dy,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _TogaRibbonFlowPainter oldDelegate) =>
      oldDelegate.isSolid != isSolid;
}
