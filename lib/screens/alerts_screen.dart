import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../models/models.dart';
import '../widgets/shared_widgets.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().fetchAlerts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          _AlertsHeader(filter: _filter, onFilter: (f) => setState(() => _filter = f)),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Consumer<AppState>(
                  builder: (_, state, __) {
                    var alerts = state.alerts;
                    if (_filter != 'all') {
                      alerts = alerts.where((a) {
                        return switch (_filter) {
                          'critical' => a.severity == AlertSeverity.critical,
                          'warning'  => a.severity == AlertSeverity.warning,
                          'info'     => a.severity == AlertSeverity.info,
                          'ok'       => a.severity == AlertSeverity.ok,
                          _          => true,
                        };
                      }).toList();
                    }

                    if (alerts.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: () => state.fetchAlerts(),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Container(
                            height: 400,
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(AppIcons.alerts,
                                    size: 48,
                                    color: AppTheme.g500.withValues(alpha: 0.3)),
                                const SizedBox(height: 12),
                                Text('No Alerts',
                                    style: GoogleFonts.nunito(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.g900,
                                    )),
                                const SizedBox(height: 6),
                                Text(
                                  'All your garden conditions look good!',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () => state.fetchAlerts(),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(18),
                        itemCount: alerts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final alert = alerts[i];
                          final realIdx = state.alerts.indexOf(alert);
                          return Dismissible(
                            key: ValueKey(alert.id ?? alert.title + i.toString()),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => state.removeAlert(realIdx),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppTheme.red.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.delete_outline, color: AppTheme.red, size: 22),
                            ),
                            child: _AlertItem(alert: alert),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertsHeader extends StatelessWidget {
  final String filter;
  final ValueChanged<String> onFilter;
  const _AlertsHeader({required this.filter, required this.onFilter});

  static const _filters = [
    ('all', 'All'),
    ('critical', '🔴 Critical'),
    ('warning', '⚠️ Warning'),
    ('info', 'ℹ️ Info'),
    ('ok', '✅ OK'),
  ];

  @override
  Widget build(BuildContext context) {
    return GradientHeader(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('GARDEN ALERTS',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.6),
                  letterSpacing: 0.8,
                )),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Notifications',
                    style: GoogleFonts.nunito(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    )),
                Consumer<AppState>(
                  builder: (_, state, __) {
                    final critical = state.alerts
                        .where((a) => a.severity == AlertSeverity.critical)
                        .length;
                    if (critical == 0) return const SizedBox();
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.red.withValues(alpha: 0.4)),
                      ),
                      child: Text('$critical Critical',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.red,
                          )),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Filter chips
            SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 7),
                itemBuilder: (_, i) {
                  final f = _filters[i];
                  final active = f.$1 == filter;
                  return GestureDetector(
                    onTap: () => onFilter(f.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? Colors.white : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: active ? 0 : 0.2)),
                      ),
                      child: Text(f.$2,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active ? AppTheme.g800 : Colors.white.withValues(alpha: 0.85),
                          )),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertItem extends StatelessWidget {
  final AppAlert alert;
  const _AlertItem({required this.alert});

  @override
  Widget build(BuildContext context) {
    final (dotColor, icon, bgColor) = switch (alert.severity) {
      AlertSeverity.critical => (AppTheme.red,   AppIcons.error,   const Color(0xFFFFF1F0)),
      AlertSeverity.warning  => (AppTheme.amber,  AppIcons.warning, const Color(0xFFFFFBEB)),
      AlertSeverity.info     => (AppTheme.sky,    AppIcons.info,    const Color(0xFFEFF6FF)),
      AlertSeverity.ok       => (AppTheme.g500,   AppIcons.check,   AppTheme.g50),
    };

    final timeStr = _formatTime(alert.time);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dotColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.g900.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: dotColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alert.title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    )),
                const SizedBox(height: 4),
                Text(alert.message,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppTheme.mid,
                      height: 1.45,
                    )),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(timeStr,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: AppTheme.muted,
              )),
        ],
      ),
    );
  }

  String _formatTime(DateTime t) {
    final now = DateTime.now();
    final diff = now.difference(t);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(t);
  }
}
