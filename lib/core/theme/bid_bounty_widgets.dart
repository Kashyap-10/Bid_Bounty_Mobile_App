import 'dart:math' as math;
import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import 'bid_bounty_theme.dart';

/// Shared Bid Bounty brand mark shown on Splash, Onboarding, and Home.
class BrandLogoMark extends StatelessWidget {
  const BrandLogoMark({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: BidBountyTheme.emerald,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
      ),
      child: Icon(
        FlowbiteOutlineIcons.scale_balanced,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

/// Compact pill badge with custom background/foreground colors.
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

/// Room status badge matching the Stitch screenshots (`LIVE`, `LOBBY`, `PAUSED`, etc.).
class RoomStatusBadge extends StatelessWidget {
  const RoomStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    switch (status.toUpperCase()) {
      case 'LIVE':
        return const PillTag(
          label: 'LIVE',
          background: BidBountyTheme.emeraldTint,
          foreground: BidBountyTheme.emerald,
          borderColor: BidBountyTheme.emeraldBorder,
          leadingDot: true,
        );
      case 'LOBBY':
        return const PillTag(
          label: 'LOBBY',
          background: BidBountyTheme.indigoTint,
          foreground: BidBountyTheme.indigo,
        );
      case 'PAUSED':
        return const PillTag(
          label: 'PAUSED',
          background: BidBountyTheme.amberTint,
          foreground: BidBountyTheme.amber,
        );
      case 'COMPLETED':
        return const PillTag(
          label: 'COMPLETED',
          background: BidBountyTheme.raised,
          foreground: BidBountyTheme.inkSecondary,
        );
      default:
        return PillTag(
          label: status.toUpperCase(),
          background: BidBountyTheme.raised,
          foreground: BidBountyTheme.inkFaint,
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

  Color get _ringColor {
    if (secondsLeft <= 3) return BidBountyTheme.crimson;
    if (secondsLeft <= 5) return BidBountyTheme.amber;
    return BidBountyTheme.emerald;
  }

  @override
  Widget build(BuildContext context) {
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
          color: _ringColor,
          trackColor: BidBountyTheme.hairline,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: size * 0.28,
              fontWeight: FontWeight.w800,
              color: secondsLeft <= 3 ? BidBountyTheme.crimson : BidBountyTheme.ink,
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
  final parts = value.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return 'BB';
  if (parts.length == 1) {
    final s = parts.first.toUpperCase();
    return s.length >= 2 ? s.substring(0, 2) : s;
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
