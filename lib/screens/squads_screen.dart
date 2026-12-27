import 'package:flutter/material.dart';

class SquadsScreen extends StatelessWidget {
  const SquadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roomId = ModalRoute.of(context)?.settings.arguments as String? ?? '';
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Squads'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'My Squad'),
              Tab(text: 'All Squads'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Center(child: Text('My Squad for room $roomId (loaded from Appwrite lots)')),
            Center(child: Text('All Squads in room $roomId (loaded from Appwrite members & lots)')),
          ],
        ),
      ),
    );
  }
}
