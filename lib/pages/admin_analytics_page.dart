import 'package:flutter/material.dart';

import '../services/resort_api.dart';
import '../theme/app_theme.dart';

class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({
    required this.api,
    required this.admin,
    required this.onLogout,
    this.embedded = false,
    super.key,
  });
  final ResortApi api;
  final AdminProfile admin;
  final VoidCallback onLogout;
  final bool embedded;

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  late Future<Map<String, dynamic>> _data;
  @override
  void initState() {
    super.initState();
    _data = widget.api.fetchAdminAnalytics(widget.admin.token);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.embedded
        ? null
        : AppBar(
            title: const Text('AuraLux · Admin Analytics'),
            actions: [
              TextButton.icon(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
              const SizedBox(width: 12),
            ],
          ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(snapshot.error.toString()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        final totals = data['totals'] as Map<String, dynamic>;
        final recent = (data['recentActivity'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        final daily = (data['dailyActivity'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        return RefreshIndicator(
          onRefresh: () async => setState(
            () => _data = widget.api.fetchAdminAnalytics(widget.admin.token),
          ),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome, ${widget.admin.fullName}',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Guest account activity and sign-in analytics',
                      style: TextStyle(color: Theme.of(context).hintColor),
                    ),
                    const SizedBox(height: 22),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth > 720
                            ? (constraints.maxWidth - 36) / 4
                            : (constraints.maxWidth - 12) / 2;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _AnalyticCard(
                              width: width,
                              label: 'Guest accounts',
                              value: '${totals['total_guests'] ?? 0}',
                              icon: Icons.groups_outlined,
                              color: AppTheme.blue,
                            ),
                            _AnalyticCard(
                              width: width,
                              label: 'Joined today',
                              value: '${totals['guests_today'] ?? 0}',
                              icon: Icons.person_add_alt_1_outlined,
                              color: const Color(0xFF0FAF83),
                            ),
                            _AnalyticCard(
                              width: width,
                              label: 'Sign-ups · 30 days',
                              value: '${totals['registrations_30d'] ?? 0}',
                              icon: Icons.trending_up_rounded,
                              color: const Color(0xFF7657E8),
                            ),
                            _AnalyticCard(
                              width: width,
                              label: 'Guest sign-ins · 30 days',
                              value: '${totals['logins_30d'] ?? 0}',
                              icon: Icons.login_rounded,
                              color: const Color(0xFFE39425),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Last 7 days',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Guest registrations and sign-ins',
                              style: TextStyle(
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 190,
                              child: _DailyChart(rows: daily),
                            ),
                            const SizedBox(height: 12),
                            const Wrap(
                              spacing: 18,
                              children: [
                                _Legend(
                                  color: AppTheme.blue,
                                  label: 'Sign-ups',
                                ),
                                _Legend(
                                  color: Color(0xFF10B981),
                                  label: 'Sign-ins',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Recent guest activity',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (recent.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Wala pang guest account activity.'),
                        ),
                      )
                    else
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (final row in recent)
                              ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.blue.withValues(
                                    alpha: .1,
                                  ),
                                  foregroundColor: AppTheme.blue,
                                  child: Icon(
                                    row['event'] == 'guest_registered'
                                        ? Icons.person_add_alt_1
                                        : Icons.login,
                                    size: 19,
                                  ),
                                ),
                                title: Text(
                                  row['email']?.toString() ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${row['event'] == 'guest_registered' ? 'Created guest account' : 'Guest sign-in'} · ${row['ipAddress'] ?? 'IP unavailable'}',
                                ),
                                trailing: Text(
                                  _formatDate(
                                    row['createdAt']?.toString() ?? '',
                                  ),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

String _formatDate(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return value;
  return '${date.month}/${date.day} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class _AnalyticCard extends StatelessWidget {
  const _AnalyticCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 16),
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DailyChart extends StatelessWidget {
  const _DailyChart({required this.rows});
  final List<Map<String, dynamic>> rows;
  @override
  Widget build(BuildContext context) {
    final values = {for (final row in rows) row['day'].toString(): row};
    final today = DateTime.now().toUtc();
    final days = List.generate(
      7,
      (i) => DateTime.utc(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: 6 - i)),
    );
    final maxValue = days.fold<int>(1, (max, day) {
      final item = values[_dateKey(day)];
      return [
        max,
        (item?['registrations'] as num?)?.toInt() ?? 0,
        (item?['logins'] as num?)?.toInt() ?? 0,
      ].reduce((a, b) => a > b ? a : b);
    });
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final day in days)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Bar(
                          value:
                              (values[_dateKey(day)]?['registrations'] as num?)
                                  ?.toDouble() ??
                              0,
                          maxValue: maxValue.toDouble(),
                          color: AppTheme.blue,
                        ),
                        const SizedBox(width: 4),
                        _Bar(
                          value:
                              (values[_dateKey(day)]?['logins'] as num?)
                                  ?.toDouble() ??
                              0,
                          maxValue: maxValue.toDouble(),
                          color: const Color(0xFF10B981),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${day.month}/${day.day}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.value,
    required this.maxValue,
    required this.color,
  });
  final double value;
  final double maxValue;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: value == 0 ? 3 : (value / maxValue * 125).clamp(3, 125),
    decoration: BoxDecoration(
      color: color.withValues(alpha: value == 0 ? .15 : .9),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 7),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}
