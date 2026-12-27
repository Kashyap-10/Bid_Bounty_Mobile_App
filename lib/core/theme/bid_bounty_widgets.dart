import 'dart:math' as math;
import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'bid_bounty_theme.dart';

/// Shared Bid Bounty brand mark shown on Splash, Onboarding, and Home.
class BrandLogoMark extends StatelessWidget {
  const BrandLogoMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: t.primary,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
      ),
      child: Icon(
        FlowbiteOutlineIcons.scale_balanced,
        color: t.onPrimary,
        size: size * 0.48,
      ),
    );
  }
}

/// Compact pill badge with explicit background/foreground colors.
class PillTag extends StatelessWidget {
  const PillTag({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
    this.leadingDot = false,
    this.leadingIcon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final bool leadingDot;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Room status badge styled purely from [AppColorTokens].
class RoomStatusBadge extends StatelessWidget {
  const RoomStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    switch (status.toUpperCase()) {
      case 'LIVE':
        return PillTag(
          label: 'LIVE',
          background: t.primarySoft,
          foreground: t.onPrimarySoft,
          borderColor: t.primary,
          leadingDot: true,
        );
      case 'LOBBY':
        return PillTag(
          label: 'LOBBY',
          background: t.catA.background,
          foreground: t.catA.foreground,
        );
      case 'PAUSED':
        return PillTag(
          label: 'PAUSED',
          background: t.catS.background,
          foreground: t.catS.foreground,
        );
      case 'COMPLETED':
        return PillTag(
          label: 'COMPLETED',
          background: t.surfaceMuted,
          foreground: t.textSecondary,
        );
      default:
        return PillTag(
          label: status.toUpperCase(),
          background: t.surfaceMuted,
          foreground: t.textSecondary,
        );
    }
  }
}

/// Circular countdown ring used in the Live Auction Room hero card.
class CountdownRing extends StatelessWidget {
  const CountdownRing({
    super.key,
    required this.secondsLeft,
    required this.totalSeconds,
    this.size = 64,
  });

  final int secondsLeft;
  final int totalSeconds;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = BidBountyTheme.of(context);
    final Color ringColor = secondsLeft <= 3
        ? t.danger
        : secondsLeft <= 5
            ? t.catS.foreground
            : t.primary;

    final progress = totalSeconds <= 0
        ? 0.0
        : (secondsLeft / totalSeconds).clamp(0.0, 1.0);
    final label = '${secondsLeft.toString().padLeft(2, '0')}s';

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress,
          color: ringColor,
          trackColor: t.track,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: size * 0.28,
              fontWeight: FontWeight.w800,
              color: secondsLeft <= 3 ? t.danger : t.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Helper to build 1–2 uppercase initials for [GyAvatar].
String initialsFrom(String value) {
  final parts =
      value.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return 'BB';
  if (parts.length == 1) {
    final s = parts.first.toUpperCase();
    return s.length >= 2 ? s.substring(0, 2) : s;
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
