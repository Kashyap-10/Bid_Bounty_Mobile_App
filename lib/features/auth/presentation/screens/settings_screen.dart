import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await ServiceLocator.authRepository.logout();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    await ServiceLocator.authRepository.deleteAccount();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final env = ServiceLocator.env;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('Environment'),
            subtitle: Text('${env.name.toUpperCase()} • ${env.apiBaseUrl}'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log Out'),
            onTap: () => _logout(context),
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
            title: const Text('Delete Account'),
            subtitle: const Text('Sign out and anonymize your account'),
            onTap: () => _deleteAccount(context),
          ),
        ],
      ),
    );
  }
}
