import 'package:flowbite_icons/flowbite_icons.dart';
import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';
import '../../../../core/theme/bid_bounty_theme.dart';
import '../../../../core/theme/bid_bounty_widgets.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BidBountyTheme.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top header pill matching Stitch screenshot
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: BidBountyTheme.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: BidBountyTheme.hairline),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          FlowbiteOutlineIcons.scale_balanced,
                          size: 15,
                          color: BidBountyTheme.emerald,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Bid Bounty',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: BidBountyTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PillTag(
                    label: 'IPL 2026',
                    background: BidBountyTheme.indigoTint,
                    foreground: BidBountyTheme.indigo,
                  ),
                ],
              ),
              const Spacer(),
              const Text(
                'Real-time cricket\nauctions with friends.',
                style: TextStyle(
                  fontSize: 30,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: BidBountyTheme.ink,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Create a private room, bid live with a shared virtual wallet, and climb the match leaderboard.',
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.45,
                  color: BidBountyTheme.inkSecondary,
                ),
              ),
              const SizedBox(height: 24),
              const _FeatureCard(
                icon: FlowbiteOutlineIcons.clock,
                iconBg: BidBountyTheme.amberTint,
                iconColor: BidBountyTheme.amber,
                title: '10-Second Live Bidding',
                subtitle: 'Outbid friends in real time before the timer hits zero.',
              ),
              const SizedBox(height: 12),
              const _FeatureCard(
                icon: FlowbiteOutlineIcons.users_group,
                iconBg: BidBountyTheme.indigoTint,
                iconColor: BidBountyTheme.indigo,
                title: 'Private Friend Rooms',
                subtitle: 'Invite up to 20 friends with an 8-character room code.',
              ),
              const SizedBox(height: 12),
              const _FeatureCard(
                icon: FlowbiteOutlineIcons.chart,
                iconBg: BidBountyTheme.emeraldTint,
                iconColor: BidBountyTheme.emerald,
                title: 'Live Match Standings',
                subtitle: 'Track fantasy points across every real-world match.',
              ),
              const Spacer(),
              GyButton(
                label: 'Log In with Phone',
                size: GyButtonSize.lg,
                expand: true,
                onPressed: () => Navigator.pushNamed(context, '/login'),
              ),
              const SizedBox(height: 10),
              GyButton(
                label: 'Create New Account (Sign Up)',
                variant: GyButtonVariant.outlined,
                size: GyButtonSize.lg,
                expand: true,
                onPressed: () => Navigator.pushNamed(context, '/login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return GyCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: BidBountyTheme.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: BidBountyTheme.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
