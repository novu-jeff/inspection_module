import 'package:flutter/material.dart';
import 'data_gathering_page.dart';
import 'config_page.dart';
import 'login_page.dart';
import 'reports_page.dart';
import '../services/session.dart';
import '../services/db_helper.dart';
import '../services/sync_service.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _AppDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // TOP LOGOS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset(
                    'assets/images/pelco_logo.png',
                    height: 42,
                  ),
                  Image.asset(
                    'assets/images/novusurge_logo.png',
                    height: 42,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ICON GRID
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 28,
                  crossAxisSpacing: 28,
                  children: [
                    _MenuTile(
                      icon: Icons.electric_meter,
                      label: 'READ',
                      onTap: () {
                        _showComingSoon(context);
                      },
                    ),
                    _MenuTile(
                      icon: Icons.print,
                      label: 'RE-PRINT',
                      onTap: () {
                        _showComingSoon(context);
                      },
                    ),
                    _MenuTile(
                      icon: Icons.search,
                      label: 'SEARCH',
                      onTap: () {
                        _showComingSoon(context);
                      },
                    ),
                    _MenuTile(
                      icon: Icons.sync_alt,
                      label: 'SYNC',
                      onTap: () async {
                        try {
                          _showBlockingDialog(
                            context,
                            'Syncing inspections… Please wait.',
                          );
                          final result =
                              await SyncService.syncMeterInspections();

                          if (!context.mounted) return;
                          Navigator.of(context, rootNavigator: true).pop();

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                result.hasWork
                                    ? 'Sync completed. Inspections: ${result.inspectionsSent}, images uploaded: ${result.imagesUploaded}, failed: ${result.imagesFailed}'
                                    : 'Nothing to sync',
                              ),
                            ),
                          );

                          if (result.imagesFailed > 0 &&
                              result.firstImageError != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Image upload error: ${result.firstImageError}',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (!context.mounted) return;
                          Navigator.of(context, rootNavigator: true).pop();

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Sync failed. Please try again.'),
                            ),
                          );
                        }
                      },
                    ),
                    _MenuTile(
                      icon: Icons.assignment,
                      label: 'REPORTS',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ReportsPage()),
                        );
                      },
                    ),
                    _MenuTile(
                      icon: Icons.fact_check,
                      label: 'INSPECTION',
                      highlight: true,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DataGatheringPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // BOTTOM NAV BAR
            Container(
              height: 56,
              color: Colors.blue.shade800,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Builder(
                    builder: (context) => IconButton(
                      icon: const Icon(Icons.menu, color: Colors.white),
                      onPressed: () {
                        Scaffold.of(context).openDrawer();
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.home, color: Colors.white),
                    onPressed: () {
                      // already on home
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings, color: Colors.white),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ConfigPage()),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // FOOTER
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'Powered by Novulutions',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Feature coming soon')),
    );
  }
}

class _AppDrawer extends StatefulWidget {
  @override
  State<_AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<_AppDrawer> {
  int _unsyncedCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnsynced();
  }

  Future<void> _loadUnsynced() async {
    final count = await DBHelper().getUnsyncedCount();
    if (mounted) {
      setState(() => _unsyncedCount = count);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(16)),
      ),
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Colors.blue.shade700,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/images/novusurge_logo.png',
                  height: 40,
                  color: Colors.white,
                ),
                const SizedBox(height: 10),
                Text(
                  Session.technicianName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  Session.technicianEmail,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          _DrawerItem(
            icon: Icons.home,
            label: 'Home',
            onTap: () => Navigator.pop(context),
          ),
          _DrawerItem(
            icon: Icons.fact_check,
            label: 'Meter Inspection',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DataGatheringPage()),
              );
            },
          ),
          _ListTileWithBadge(
            icon: Icons.sync,
            label: 'Sync Data',
            badgeCount: _unsyncedCount,
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$_unsyncedCount record(s) pending sync'),
                ),
              );
            },
          ),
          _DrawerItem(
            icon: Icons.settings,
            label: 'Configuration',
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ConfigPage()),
              );
            },
          ),
          const Spacer(),
          const Divider(),
          _DrawerItem(
            icon: Icons.logout,
            label: 'Logout',
            textColor: Colors.red,
            onTap: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? textColor;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = textColor ?? Colors.black87;

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      onTap: onTap,
    );
  }
}

class _ListTileWithBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badgeCount;
  final VoidCallback onTap;

  const _ListTileWithBadge({
    required this.icon,
    required this.label,
    required this.badgeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Stack(
        children: [
          Icon(icon),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  badgeCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
      title: Text(label),
      onTap: onTap,
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlight;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = highlight ? Colors.blue.shade700 : Colors.blue.shade400;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              size: 36,
              color: color,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
