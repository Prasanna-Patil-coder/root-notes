import 'package:flutter/material.dart';

import '../Utils/app_analytics.dart';
import '../Utils/app_logger.dart';

class AnalyticsSettingsPage extends StatefulWidget {
  const AnalyticsSettingsPage({super.key});

  @override
  State<AnalyticsSettingsPage> createState() => _AnalyticsSettingsPageState();
}

class _AnalyticsSettingsPageState extends State<AnalyticsSettingsPage> {
  final AppAnalytics _analytics = AppAnalytics();
  AnalyticsSummary? _summary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() => _isLoading = true);

    try {
      final summary = await _analytics.getSummary();
      if (mounted) {
        setState(() {
          _summary = summary;
          _isLoading = false;
        });
      }
    } catch (e) {
      AppLogger.error('Failed to load analytics summary', error: e);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usage Statistics')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _summary == null
          ? const Center(child: Text('No data available'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Info card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Theme.of(context).primaryColor,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'About Analytics',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'This app collects anonymous usage data locally on your device to help improve your experience. No personal information is sent to external servers.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Session statistics
                const Text(
                  'Session Statistics',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildStatCard(
                  'Total Sessions',
                  _summary!.sessionCount.toString(),
                  Icons.touch_app,
                  Colors.blue,
                ),
                _buildStatCard(
                  'First Launch',
                  _summary!.formattedFirstLaunch,
                  Icons.calendar_today,
                  Colors.green,
                ),
                _buildStatCard(
                  'Last Launch',
                  _summary!.formattedLastLaunch,
                  Icons.access_time,
                  Colors.orange,
                ),
                _buildStatCard(
                  'Days Active',
                  _summary!.daysSinceFirstLaunch.toString(),
                  Icons.trending_up,
                  Colors.purple,
                ),
                const SizedBox(height: 16),

                // Content statistics
                const Text(
                  'Content Statistics',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _buildStatCard(
                  'Total Collections',
                  _summary!.totalCollections.toString(),
                  Icons.folder,
                  Colors.amber,
                ),
                _buildStatCard(
                  'Total Files',
                  _summary!.totalFiles.toString(),
                  Icons.insert_drive_file,
                  Colors.red,
                ),
              ],
            ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(label),
        trailing: Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
