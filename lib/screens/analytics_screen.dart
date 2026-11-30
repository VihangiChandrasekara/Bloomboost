// ============================================================
//  Analytics Screen
//  lib/screens/analytics_screen.dart
//
//  Detailed sensor charts & historical data for humidity,
//  moisture, temperature, and light levels matching BloomBoost
//  standard app template and theme with back arrow navigation.
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../models/models.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _selectedMetric = 0; // 0=Moisture, 1=Humidity, 2=Temperature, 3=Light

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Consumer<AppState>(
        builder: (_, state, __) {
          final history = state.sensorHistory;
          final current = state.currentReading;

          return Column(
            children: [
              const _AnalyticsHeader(),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1000),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Realtime Summary Cards (Matching Screenshot 1)
                          _SummaryCardsRow(current: current),
                          const SizedBox(height: 24),

                          // ── Trend Chart Container
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.g900.withValues(alpha: 0.06),
                                  blurRadius: 15,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Metric Trends',
                                      style: GoogleFonts.nunito(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.ink,
                                      ),
                                    ),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: [
                                          _MetricChip(
                                            label: 'Moisture',
                                            active: _selectedMetric == 0,
                                            color: AppTheme.sky,
                                            onTap: () => setState(() => _selectedMetric = 0),
                                          ),
                                          const SizedBox(width: 6),
                                          _MetricChip(
                                            label: 'Humidity',
                                            active: _selectedMetric == 1,
                                            color: AppTheme.g500,
                                            onTap: () => setState(() => _selectedMetric = 1),
                                          ),
                                          const SizedBox(width: 6),
                                          _MetricChip(
                                            label: 'Temp',
                                            active: _selectedMetric == 2,
                                            color: AppTheme.amber,
                                            onTap: () => setState(() => _selectedMetric = 2),
                                          ),
                                          const SizedBox(width: 6),
                                          _MetricChip(
                                            label: 'Light',
                                            active: _selectedMetric == 3,
                                            color: const Color(0xFFfbbf24),
                                            onTap: () => setState(() => _selectedMetric = 3),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 220,
                                  child: _buildChart(history),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),

                          // ── History Data Table Header
                          Text(
                            'Historical Reading Logs',
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _HistoryTable(history: history),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildChart(List<SensorReading> history) {
    if (history.isEmpty) {
      return const Center(child: Text('No historical data available.'));
    }

    Color lineColor;
    double minY = 0;
    double maxY = 100;

    switch (_selectedMetric) {
      case 0:
        lineColor = AppTheme.sky;
        minY = 0; maxY = 100;
        break;
      case 1:
        lineColor = AppTheme.g500;
        minY = 0; maxY = 100;
        break;
      case 2:
        lineColor = AppTheme.amber;
        minY = 10; maxY = 45;
        break;
      case 3:
        lineColor = const Color(0xFFfbbf24);
        minY = 0; maxY = 60;
        break;
      default:
        lineColor = AppTheme.g500;
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: AppTheme.faint,
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}',
                style: GoogleFonts.inter(fontSize: 10, color: AppTheme.muted),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx < 0 || idx >= history.length) return const SizedBox();
                final t = history[idx].timestamp;
                return Text(
                  DateFormat('HH:mm').format(t),
                  style: GoogleFonts.inter(fontSize: 10, color: AppTheme.muted),
                );
              },
              interval: 1,
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        minY: minY,
        maxY: maxY,
        lineBarsData: [
          LineChartBarData(
            spots: history.asMap().entries.map((e) {
              double val;
              switch (_selectedMetric) {
                case 0: val = e.value.moisture; break;
                case 1: val = e.value.humidity; break;
                case 2: val = e.value.temperature; break;
                case 3: val = e.value.light / 1000; break;
                default: val = 0;
              }
              return FlSpot(e.key.toDouble(), val);
            }).toList(),
            isCurved: true,
            color: lineColor,
            barWidth: 3,
            dotData: FlDotData(
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 4,
                color: lineColor,
                strokeWidth: 2,
                strokeColor: Colors.white,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: lineColor.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Gradient Header matching app template with Back Arrow
class _AnalyticsHeader extends StatelessWidget {
  const _AnalyticsHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 50, 22, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F2D1E), Color(0xFF1B4D36)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                    ),
                    child: const Center(
                      child: Icon(AppIcons.back, color: Colors.white, size: 18),
                    ),
                  ),
                ),
                Text(
                  'Sensor Analytics',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                GestureDetector(
                  onTap: () => context.read<AppState>().fetchSensorHistory(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                    ),
                    child: const Center(
                      child: Icon(Icons.refresh, color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'LIVE & HISTORICAL METRICS',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.6),
                letterSpacing: 0.8,
              ),
            ),
            Text(
              'Garden Analytics',
              style: GoogleFonts.nunito(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCardsRow extends StatelessWidget {
  final SensorReading current;

  const _SummaryCardsRow({required this.current});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final wide = constraints.maxWidth >= 600;
        final children = [
          _LiveSensorCard(
            title: 'Humidity',
            value: '${current.humidity.toStringAsFixed(1)}%',
            icon: Icons.cloud_queue_outlined,
            bgImageAsset: 'assets/images/humidity_bg.png',
            gradientColors: const [Color(0xFF0D3B2E), Color(0xFF1B5E40)],
          ),
          _LiveSensorCard(
            title: 'Moisture',
            value: '${current.moisture.toStringAsFixed(1)}%',
            icon: Icons.water_drop_outlined,
            bgImageAsset: 'assets/images/moisture_bg.png',
            gradientColors: const [Color(0xFF0D2B3E), Color(0xFF1565C0)],
          ),
          _LiveSensorCard(
            title: 'Temperature',
            value: '${current.temperature.toStringAsFixed(1)}°C',
            icon: Icons.thermostat_outlined,
            bgImageAsset: 'assets/images/temperature_bg.png',
            gradientColors: const [Color(0xFF5C1E0A), Color(0xFFBF360C)],
          ),
        ];

        if (wide) {
          final rowChildren = <Widget>[];
          for (var i = 0; i < children.length; i++) {
            rowChildren.add(Expanded(child: children[i]));
            if (i < children.length - 1) rowChildren.add(const SizedBox(width: 12));
          }
          return Row(children: rowChildren);
        }
        // On narrow screens: stacked vertically
        final colChildren = <Widget>[];
        for (var i = 0; i < children.length; i++) {
          colChildren.add(SizedBox(height: 130, child: children[i]));
          if (i < children.length - 1) colChildren.add(const SizedBox(height: 12));
        }
        return Column(children: colChildren);
      },
    );
  }
}

class _LiveSensorCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final String bgImageAsset;
  final List<Color> gradientColors;

  const _LiveSensorCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.bgImageAsset,
    required this.gradientColors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 130,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background photo
            Positioned.fill(
              child: Image.asset(
                bgImageAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradientColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
            ),
            // Dark gradient overlay for readability
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      gradientColors.first.withValues(alpha: 0.78),
                      gradientColors.last.withValues(alpha: 0.62),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            // Content: icon top-left, value bottom-left
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top: icon + LIVE badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(icon, color: Colors.white, size: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          'LIVE',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Bottom: label + value
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value,
                        style: GoogleFonts.nunito(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _MetricChip({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? color : AppTheme.faint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppTheme.mid,
          ),
        ),
      ),
    );
  }
}

class _HistoryTable extends StatelessWidget {
  final List<SensorReading> history;

  const _HistoryTable({required this.history});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.g900.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.g50,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('TIME', style: _hdr())),
                Expanded(flex: 2, child: Text('MOISTURE', style: _hdr(), textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text('HUMIDITY', style: _hdr(), textAlign: TextAlign.center)),
                Expanded(flex: 2, child: Text('TEMP', style: _hdr(), textAlign: TextAlign.center)),
              ],
            ),
          ),
          if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No historical logs found.'),
            )
          else
            ...history.asMap().entries.map((entry) {
              final idx = entry.key;
              final r = entry.value;
              final isLast = idx == history.length - 1;

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: isLast ? null : const Border(bottom: BorderSide(color: AppTheme.faint)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        DateFormat('MMM d, HH:mm').format(r.timestamp),
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.ink),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '${r.moisture.toStringAsFixed(1)}%',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.sky),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '${r.humidity.toStringAsFixed(1)}%',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.g500),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '${r.temperature.toStringAsFixed(1)}°C',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.amber),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  TextStyle _hdr() => GoogleFonts.inter(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: AppTheme.muted,
        letterSpacing: 0.6,
      );
}
