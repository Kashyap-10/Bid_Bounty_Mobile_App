import 'package:flutter/material.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roomId = ModalRoute.of(context)?.settings.arguments as String? ?? '';
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Standings & Breakdown'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Leaderboard'),
              Tab(text: 'Match Breakdown'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Center(child: Text('Room $roomId Leaderboard (Appwrite standings collection)')),
            Center(child: Text('Room $roomId Match-by-match points breakdown')),
          ],
        ),
      ),
    );
  }
}
