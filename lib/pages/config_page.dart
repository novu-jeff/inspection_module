import 'package:flutter/material.dart';
import '../services/db_helper.dart';

class ConfigPage extends StatelessWidget {
  const ConfigPage({super.key});

  void _showBlockingDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          content: Row(
            children: [
              const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmReimport(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Re-import Concessionaires'),
        content: Text(
          'This will DELETE and RELOAD all concessionaire data from the remote JSON file.\n\n'
          'Meter readings and inspection data will NOT be affected.\n\n'
          'Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              _showBlockingDialog(
                context,
                'Importing concessionaires… Please wait.',
              );
              final messenger = ScaffoldMessenger.of(context);
              try {
                final imported = await DBHelper().reimportConcessionaires();
                if (!context.mounted) return;
                Navigator.of(context, rootNavigator: true).pop();
                messenger.showSnackBar(
                  SnackBar(
                    content:
                        Text('Concessionaires re-imported ($imported records)'),
                  ),
                );
              } catch (_) {
                if (!context.mounted) return;
                Navigator.of(context, rootNavigator: true).pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content:
                        Text('Re-import failed. Check connection and URL.'),
                  ),
                );
              }
            },
            child: Text('Re-import'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuration'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'System Configuration',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Text('Database Tools',
                style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.refresh, color: Colors.orange),
              title: Text('Re-import Concessionaires'),
              subtitle:
                  Text('Reload customer master list from remote JSON file'),
              onTap: () => _confirmReimport(context),
            ),
            Divider(),
            ListTile(
              leading: const Icon(Icons.cloud),
              title: const Text('API Endpoint'),
              subtitle: const Text('Not configured'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('API config coming soon')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.phone_android),
              title: const Text('Device ID'),
              subtitle: const Text('Auto-generated'),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('App Version'),
              subtitle: const Text('v1.0.0'),
            ),
            const Spacer(),
            Text(
              'Configuration options will be enabled by administrator',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
