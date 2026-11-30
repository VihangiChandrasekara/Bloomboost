import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../models/models.dart';
import '../widgets/shared_widgets.dart';
import 'main_shell.dart';
import 'plant_health_screen.dart';
import 'analytics_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          _DashHero(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: const SingleChildScrollView(
                  padding: EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _SensorGrid(),
                      SizedBox(height: 18),
                      _AlertStrip(),
                      SizedBox(height: 18),
                      _SensorChart(),
                      SizedBox(height: 18),
                      _PlantDataTable(),
                      SizedBox(height: 18),
                      _GardenQuickView(),
                      SizedBox(height: 18),
                      _QuickButtons(),
                      SizedBox(height: 24),
                    ],
                  ),
                ),

              ),
            ),
          ),
        ],
      ),
    );
  }
}


// ── Hero header
class _DashHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';

    return GradientHeader(
      bgAsset: 'assets/images/hands_header.png',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(AppIcons.garden,
                        color: Colors.white, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text('BloomBoost',
                      style: GoogleFonts.nunito(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      )),
                ]),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Suggestions / Recommendations icon button near alert icon
                    Tooltip(
                      message: 'Plant Suggestions',
                      child: GestureDetector(
                        onTap: () => ShellNavigator.of(context)?.navigateTo(5),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.auto_awesome,
                                  color: Color(0xFFfef08a), size: 14),
                              const SizedBox(width: 5),
                              Text(
                                'Suggest',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Alerts Notification Icon with Unread Badge
                    Consumer<AppState>(
                      builder: (_, s, __) {
                        final alertCount = s.alerts
                            .where((a) =>
                                a.severity == AlertSeverity.critical ||
                                a.severity == AlertSeverity.warning)
                            .length;
                        return Tooltip(
                          message: 'Alerts & Notifications',
                          child: GestureDetector(
                            onTap: () =>
                                ShellNavigator.of(context)?.navigateTo(6),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.25)),
                                  ),
                                  child: const Icon(AppIcons.alerts,
                                      color: Colors.white, size: 16),
                                ),
                                if (alertCount > 0)
                                  Positioned(
                                    top: -3,
                                    right: -3,
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFef4444),
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                          minWidth: 14, minHeight: 14),
                                      child: Text(
                                        '$alertCount',
                                        style: GoogleFonts.inter(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    // LIVE IoT badge
                    Consumer<AppState>(
                      builder: (_, state, __) {
                        final isIot = state.isSupabaseRealtime;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          decoration: BoxDecoration(
                            color: isIot
                                ? Colors.greenAccent.withValues(alpha: 0.2)
                                : Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(16),
                            border: isIot
                                ? Border.all(
                                    color: Colors.greenAccent
                                        .withValues(alpha: 0.4))
                                : null,
                          ),
                          child: Row(children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isIot
                                    ? Colors.greenAccent
                                    : Colors.greenAccent.withValues(alpha: 0.7),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isIot ? 'IoT LIVE' : 'LIVE',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isIot
                                    ? Colors.greenAccent
                                    : AppTheme.g300,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ]),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(greeting.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.6),
                          letterSpacing: 0.8,
                        )),
                    Text(state.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        )),
                    Row(
                      children: [
                        const Icon(AppIcons.location,
                            color: Colors.white70, size: 14),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(state.userLocation,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.55),
                              )),
                        ),
                      ],
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Consumer<AppState>(
                          builder: (_, s, __) => Text(
                            '${s.currentReading.temperature.toStringAsFixed(1)}°C',
                            style: GoogleFonts.inter(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        Text('Tropical Warm',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.65),
                            )),
                      ]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2x2 Sensor grid
class _SensorGrid extends StatelessWidget {
  const _SensorGrid();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        final r = state.currentReading;
        return LayoutBuilder(
          builder: (_, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 1000
                ? 4
                : width >= 720
                    ? 3
                    : 2;
            return GridView.count(
              crossAxisCount: crossAxisCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: width >= 1000 ? 1.15 : 1.05,
              children: [
                SensorCard(
                  icon: AppIcons.moisture,
                  label: 'SOIL MOISTURE',
                  value: r.moisture.toStringAsFixed(1),
                  unit: '%',
                  fillFraction: r.moisture / 100,
                  fillColor: const Color.fromARGB(255, 25, 59, 74),
                  status: r.moisture < 40 ? 'Low - water soon' : 'Optimal',
                  isWarn: r.moisture < 40,
                ),
                SensorCard(
                  icon: AppIcons.humidity,
                  label: 'HUMIDITY',
                  value: r.humidity.toStringAsFixed(1),
                  unit: '%',
                  fillFraction: r.humidity / 100,
                  fillColor: AppTheme.g400,
                  status: r.humidity > 90 ? 'High - ventilate' : 'Good',
                  isWarn: r.humidity > 90,
                ),
                SensorCard(
                  icon: AppIcons.temperature,
                  label: 'TEMPERATURE',
                  value: r.temperature.toStringAsFixed(1),
                  unit: '°C',
                  fillFraction: (r.temperature - 15) / 30,
                  fillColor: AppTheme.amber,
                  status: r.temperature > 35 ? 'Hot' : 'Comfortable',
                  isWarn: r.temperature > 35,
                ),
                SensorCard(
                  icon: AppIcons.light,
                  label: 'LIGHT',
                  value: (r.light / 1000).toStringAsFixed(1),
                  unit: 'klux',
                  fillFraction: r.light / 60000,
                  fillColor: const Color(0xFFfbbf24),
                  status: r.light < 5000 ? 'Low light' : 'Sufficient',
                  isWarn: r.light < 5000,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

// ── Alert strip
class _AlertStrip extends StatelessWidget {
  const _AlertStrip();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        final r = state.currentReading;
        final lowMoist = r.moisture < 40;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFFfff8ed), Color(0xFFfff3e0)]),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFfde68a), width: 1.5),
          ),
          child: Row(
            children: [
              Icon(
                lowMoist ? AppIcons.warning : AppIcons.check,
                color: lowMoist ? AppTheme.amber : AppTheme.g500,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lowMoist ? 'Moisture Below Optimal' : 'All Systems Normal',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  Text(
                    lowMoist
                        ? 'Soil moisture at ${r.moisture.toStringAsFixed(0)}% — consider watering'
                        : 'Your garden sensors are reporting healthy readings.',
                    style: GoogleFonts.inter(
                        fontSize: 11, color: AppTheme.mid),
                  ),
                ],
              )),
              Text('View',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.amberD,
                  )),
            ],
          ),
        );
      },
    );
  }
}

// ── Line chart for moisture & humidity history
class _SensorChart extends StatefulWidget {
  const _SensorChart();
  @override
  State<_SensorChart> createState() => _SensorChartState();
}

class _SensorChartState extends State<_SensorChart> {
  int _tab = 0; // 0=moisture, 1=humidity

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        final history = state.sensorHistory;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.g900.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 3),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Sensor History (7 readings)',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.muted,
                        letterSpacing: 0.6,
                      )),
                  Row(children: [
                    _ChartTab(
                        label: 'Moisture',
                        active: _tab == 0,
                        onTap: () => setState(() => _tab = 0)),
                    const SizedBox(width: 6),
                    _ChartTab(
                        label: 'Humidity',
                        active: _tab == 1,
                        onTap: () => setState(() => _tab = 1)),
                  ]),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 160,
                child: LineChart(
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
                          reservedSize: 32,
                          getTitlesWidget: (v, _) => Text('${v.toInt()}',
                              style: GoogleFonts.inter(
                                fontSize: 9,
                                color: AppTheme.muted,
                              )),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 22,
                          getTitlesWidget: (v, _) {
                            final idx = v.toInt();
                            if (idx < 0 || idx >= history.length) {
                              return const SizedBox();
                            }
                            final t = history[idx].timestamp;
                            return Text(DateFormat('HH:mm').format(t),
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  color: AppTheme.muted,
                                ));
                          },
                          interval: 1,
                        ),
                      ),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    minY: 0,
                    maxY: 100,
                    lineBarsData: [
                      LineChartBarData(
                        spots: history
                            .asMap()
                            .entries
                            .map((e) => FlSpot(
                                  e.key.toDouble(),
                                  _tab == 0
                                      ? e.value.moisture
                                      : e.value.humidity,
                                ))
                            .toList(),
                        isCurved: true,
                        color: _tab == 0 ? AppTheme.sky : AppTheme.g500,
                        barWidth: 2.5,
                        dotData: FlDotData(
                          getDotPainter: (_, __, ___, ____) =>
                              FlDotCirclePainter(
                            radius: 3,
                            color: _tab == 0 ? AppTheme.sky : AppTheme.g500,
                            strokeWidth: 1.5,
                            strokeColor: Colors.white,
                          ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          color: (_tab == 0 ? AppTheme.sky : AppTheme.g500)
                              .withValues(alpha: 0.1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChartTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ChartTab(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppTheme.g700 : AppTheme.faint,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppTheme.mid,
            )),
      ),
    );
  }
}

// ── Plant-wise sensor data table
class _PlantDataTable extends StatelessWidget {
  const _PlantDataTable();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        if (state.myGarden.isEmpty) return const SizedBox.shrink();
        final r = state.currentReading;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Plant-wise Readings'),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.g900.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  )
                ],
              ),
              child: Column(
                children: [
                  // Header row
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: const BoxDecoration(
                      color: AppTheme.g50,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: Row(children: [
                      Expanded(flex: 3, child: Text('PLANT', style: _hdr())),
                      Expanded(
                          flex: 2,
                          child: Text('MOISTURE',
                              style: _hdr(), textAlign: TextAlign.center)),
                      Expanded(
                          flex: 2,
                          child: Text('HUMIDITY',
                              style: _hdr(), textAlign: TextAlign.center)),
                      Expanded(
                          flex: 2,
                          child: Text('TEMP',
                              style: _hdr(), textAlign: TextAlign.center)),
                      Expanded(
                          flex: 2,
                          child: Text('STATUS',
                              style: _hdr(), textAlign: TextAlign.right)),
                    ]),
                  ),
                  ...state.myGarden.asMap().entries.map((entry) {
                    final i = entry.key;
                    final gp = entry.value;
                    final pred = gp.lastPrediction;
                    final isLast = i == state.myGarden.length - 1;
                    final (statusColor, statusIcon) = pred == null
                        ? (AppTheme.muted, '–')
                        : pred.status == HealthStatus.healthy
                            ? (AppTheme.g500, '✓')
                            : pred.status == HealthStatus.warning
                                ? (AppTheme.amber, '!')
                                : (AppTheme.red, '✗');

                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        border: isLast
                            ? null
                            : const Border(
                                bottom: BorderSide(color: AppTheme.faint),
                              ),
                      ),
                      child: Row(children: [
                        Expanded(
                            flex: 3,
                            child: Row(children: [
                              AppPlantImage(
                                imageUrl: gp.plant.imageUrl,
                                width: 30,
                                height: 30,
                                borderRadius: BorderRadius.circular(8),
                                fallbackIcon: gp.plant.icon,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                  child: Text(
                                gp.nickname.isEmpty
                                    ? gp.plant.name
                                    : gp.nickname,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.ink,
                                ),
                                overflow: TextOverflow.ellipsis,
                              )),
                            ])),
                        Expanded(
                            flex: 2,
                            child: _Val('${r.moisture.toStringAsFixed(0)}%',
                                AppTheme.sky)),
                        Expanded(
                            flex: 2,
                            child: _Val('${r.humidity.toStringAsFixed(0)}%',
                                AppTheme.g400)),
                        Expanded(
                            flex: 2,
                            child: _Val('${r.temperature.toStringAsFixed(1)}°',
                                AppTheme.amber)),
                        Expanded(
                            flex: 2,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(statusIcon,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: statusColor,
                                    )),
                              ),
                            )),
                      ]),
                    );
                  }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  TextStyle _hdr() => GoogleFonts.inter(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        color: AppTheme.muted,
        letterSpacing: 0.7,
      );
}

class _Val extends StatelessWidget {
  final String text;
  final Color color;
  const _Val(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(text,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          )),
    );
  }
}

// ── Garden quick view
class _GardenQuickView extends StatelessWidget {
  const _GardenQuickView();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        if (state.myGarden.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'My Garden', action: 'See All'),
            const SizedBox(height: 12),
            ...state.myGarden.take(3).map((gp) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
                  ),
                  child: Row(children: [
                    AppPlantImage(
                      imageUrl: gp.plant.imageUrl,
                      width: 42,
                      height: 42,
                      borderRadius: BorderRadius.circular(12),
                      fallbackIcon: gp.plant.icon,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(gp.nickname.isEmpty ? gp.plant.name : gp.nickname,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            )),
                        Text(gp.location,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppTheme.muted,
                            )),
                      ],
                    )),
                    HealthBadge(status: gp.lastPrediction?.status),
                  ]),
                )),
          ],
        );
      },
    );
  }
}

// ── Quick Buttons (Plant Health, View Analytics, Plant Recommendation)
class _QuickButtons extends StatelessWidget {
  const _QuickButtons();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Quick Actions'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickCard(
                icon: Icons.health_and_safety_outlined,
                iconColor: AppTheme.g600,
                bgColor: AppTheme.g50,
                title: 'Plant Health',
                subtitle: 'Scan & Diagnose',
                onTap: () {
                  final garden = context.read<AppState>().myGarden;
                  if (garden.isNotEmpty) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HealthDetailScreen(gardenPlant: garden.first),
                      ),
                    );
                  } else {
                    ShellNavigator.of(context)?.navigateTo(1);
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickCard(
                icon: Icons.bar_chart_rounded,
                iconColor: AppTheme.sky,
                bgColor: AppTheme.skyL,
                title: 'View Analytics',
                subtitle: 'Sensor History',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AnalyticsScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickCard(
                icon: Icons.chat_bubble_outline_rounded,
                iconColor: AppTheme.amberD,
                bgColor: const Color(0xFFfff8ed),
                title: 'AI Assistant',
                subtitle: 'Smart Garden Bot',
                onTap: () {
                  ShellNavigator.of(context)?.navigateTo(7);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickCard({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.g900.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: AppTheme.muted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
