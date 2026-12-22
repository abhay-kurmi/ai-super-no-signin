import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Screen #20: Separately protected Admin Dashboard (X-Admin-Key header; never gates normal app).
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key, required this.state});
  final AppState state;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _keyCtrl = TextEditingController();
  Map<String, dynamic>? _analytics;
  Map<String, dynamic>? _health;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final key = _keyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() => _error = 'Enter your server ADMIN_API_KEY to query /api/v1/admin/*.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final a = await widget.state.api.fetchAdminAnalytics(key);
      final h = await widget.state.api.fetchAdminHealth(key);
      setState(() {
        _analytics = a;
        _health = h;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusPill(
                  label: 'Isolated Admin Console · Public app stays No-Sign-In',
                  color: AiSuperColors.royalPurple,
                  icon: Icons.admin_panel_settings_rounded,
                ),
                const SizedBox(height: 12),
                Text('Server Admin Key (X-Admin-Key)', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _keyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    hintText: 'Enter ADMIN_API_KEY configured on FastAPI server',
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.analytics_outlined),
                  label: Text(_loading ? 'Loading...' : 'Fetch System Telemetry'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: AiSuperColors.error, fontSize: 12.5)),
                ],
              ],
            ),
          ),
        ),
        if (_analytics != null) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Usage Analytics', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 10),
                  ..._analytics!.entries.map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(child: Text(e.key)),
                            Text(e.value.toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ),
        ],
        if (_health != null) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('System Health & Rate Limits', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text('Status: ${_health!['status']}'),
                  Text('Storage bytes: ${_health!['storage_bytes']}'),
                  Text('Rate Limits: ${_health!['rate_limits']}'),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
