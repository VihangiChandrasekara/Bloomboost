import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../models/models.dart';
import '../widgets/shared_widgets.dart';

class HealthDetailScreen extends StatefulWidget {
  final GardenPlant gardenPlant;
  const HealthDetailScreen({super.key, required this.gardenPlant});

  @override
  State<HealthDetailScreen> createState() => _HealthDetailScreenState();
}

class _HealthDetailScreenState extends State<HealthDetailScreen> {
  late GardenPlant _selectedGardenPlant;

  @override
  void initState() {
    super.initState();
    _selectedGardenPlant = widget.gardenPlant;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Consumer<AppState>(
        builder: (_, state, __) {
          // Show only plants that are actually in the user's garden
          final gardenPlants = state.myGarden;

          // Fallback if current selection not found in garden
          final currentGp = gardenPlants.any(
                (gp) => gp.plant.id == _selectedGardenPlant.plant.id)
              ? gardenPlants.firstWhere(
                  (gp) => gp.plant.id == _selectedGardenPlant.plant.id)
              : (gardenPlants.isEmpty ? _selectedGardenPlant : gardenPlants.first);

          // Re-run prediction live
          final pred = state.predictHealth(currentGp);
          final r = state.currentReading;

          final headerColor = pred == null
              ? [AppTheme.g900, AppTheme.g700]
              : pred.status == HealthStatus.healthy
                  ? [const Color(0xFF1a3d2b), AppTheme.g600]
                  : pred.status == HealthStatus.warning
                      ? [const Color(0xFF7c4a00), AppTheme.amber]
                      : [const Color(0xFF7c1a1a), AppTheme.red];

          // If garden is empty, show a prompt
          if (gardenPlants.isEmpty) {
            return Column(
              children: [
                _HealthHeader(
                  gardenPlant: _selectedGardenPlant,
                  pred: null,
                  headerColors: const [AppTheme.g900, AppTheme.g700],
                  allPlants: const [],
                  onSelectPlant: (_) {},
                ),
                const Expanded(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.eco_outlined, size: 64, color: AppTheme.g400),
                          SizedBox(height: 16),
                          Text(
                            'No plants in your garden yet',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Add plants to your garden from the Plants tab to see health analysis.',
                            style: TextStyle(fontSize: 14, color: AppTheme.muted),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              _HealthHeader(
                gardenPlant: currentGp,
                pred: pred,
                headerColors: headerColor,
                allPlants: gardenPlants,
                onSelectPlant: (gp) {
                  setState(() => _selectedGardenPlant = gp);
                },
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _MLPredictionCard(pred: pred),
                      const SizedBox(height: 18),
                      if (pred != null)
                        _ConditionRadarCard(plant: currentGp.plant, reading: r),
                      const SizedBox(height: 18),
                      if (pred != null)
                        _SensorVsIdealTable(plant: currentGp.plant, reading: r),
                      const SizedBox(height: 18),
                      if (pred != null) _IssuesList(pred: pred),
                      const SizedBox(height: 18),
                      _ActionableAdvice(
                          pred: pred, plant: currentGp.plant, reading: r),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Header with Plant Selector
class _HealthHeader extends StatelessWidget {
  final GardenPlant gardenPlant;
  final HealthPrediction? pred;
  final List<Color> headerColors;
  final List<GardenPlant> allPlants;
  final ValueChanged<GardenPlant> onSelectPlant;

  const _HealthHeader({
    required this.gardenPlant,
    required this.pred,
    required this.headerColors,
    required this.allPlants,
    required this.onSelectPlant,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 56, 22, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: headerColors,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: const Center(
                      child: Icon(AppIcons.back,
                          color: Colors.white, size: 18)),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(children: [
                  const Icon(AppIcons.ml, color: Colors.white, size: 13),
                  const SizedBox(width: 5),
                  Text('ML Analysis',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      )),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Plant Selector Horizontal Bar
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: allPlants.map((gp) {
                final isSelected = gp.plant.id == gardenPlant.plant.id;
                final name = gp.nickname.isNotEmpty ? gp.nickname : gp.plant.name;
                return GestureDetector(
                  onTap: () => onSelectPlant(gp),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      name,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected ? headerColors.first : Colors.white,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            AppPlantImage(
              imageUrl: gardenPlant.plant.imageUrl,
              width: 56,
              height: 56,
              borderRadius: BorderRadius.circular(18),
              fallbackIcon: gardenPlant.plant.icon,
            ),
            const SizedBox(width: 16),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gardenPlant.nickname.isEmpty
                      ? gardenPlant.plant.name
                      : gardenPlant.nickname,
                  style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text('Health Analysis',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.65),
                    )),
                const SizedBox(height: 8),
                Row(children: [
                  if (pred == null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Prediction unavailable',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    )
                  else
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(pred!.label,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        )),
                  ),
                  const SizedBox(width: 8),
                  if (pred != null)
                    Text(
                        '${(pred!.confidence * 100).toStringAsFixed(0)}% confidence',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.7),
                        )),
                ]),
              ],
            )),
          ]),
        ],
      ),
    );
  }
}

// ── ML prediction card with confidence donut
class _MLPredictionCard extends StatelessWidget {
  final HealthPrediction? pred;
  const _MLPredictionCard({required this.pred});

  @override
  Widget build(BuildContext context) {
    if (pred == null) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.g900.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(AppIcons.ml, color: AppTheme.g700, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Prediction is unavailable for custom plants.',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final statusColor = pred!.status == HealthStatus.healthy
        ? AppTheme.g500
        : pred!.status == HealthStatus.warning
            ? AppTheme.amber
            : AppTheme.red;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: statusColor.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: statusColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(AppIcons.ml, color: AppTheme.g700, size: 18),
            const SizedBox(width: 8),
            Text('ML Health Prediction',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                )),
          ]),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(PieChartData(
                      sectionsSpace: 0,
                      centerSpaceRadius: 28,
                      sections: [
                        PieChartSectionData(
                          value: pred!.confidence * 100,
                          color: statusColor,
                          radius: 14,
                          showTitle: false,
                        ),
                        PieChartSectionData(
                          value: (1 - pred!.confidence) * 100,
                          color: AppTheme.faint,
                          radius: 14,
                          showTitle: false,
                        ),
                      ],
                    )),
                    Text(
                      '${(pred!.confidence * 100).toStringAsFixed(0)}%',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(
                        pred!.status == HealthStatus.healthy
                            ? AppIcons.check
                            : pred!.status == HealthStatus.warning
                                ? AppIcons.warning
                                : AppIcons.error,
                        color: statusColor,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        pred!.label,
                        style: GoogleFonts.nunito(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text(
                      pred!.advice,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppTheme.mid,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.g50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Icon(AppIcons.info, size: 14, color: AppTheme.g700),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(
                'Prediction based on decision-tree ML model using real-time IoT sensor data (moisture, humidity, temperature, light).',
                style: GoogleFonts.inter(
                    fontSize: 11, color: AppTheme.mid, height: 1.45),
              )),
            ]),
          ),
        ],
      ),
    );
  }
}

// ── Condition comparison bar chart
class _ConditionRadarCard extends StatelessWidget {
  final Plant plant;
  final SensorReading reading;
  const _ConditionRadarCard({required this.plant, required this.reading});

  double _parseIdealMid(String rangeStr) {
    final nums = RegExp(r'[\d.]+')
        .allMatches(rangeStr)
        .map((m) => double.parse(m.group(0)!))
        .toList();
    if (nums.length >= 2) return (nums[0] + nums[1]) / 2;
    return 50;
  }

  @override
  Widget build(BuildContext context) {
    final conditions = [
      ('💧 Moisture', reading.moisture, _parseIdealMid(plant.moisture), 100.0),
      ('🌫 Humidity', reading.humidity, _parseIdealMid(plant.humidity), 100.0),
      ('🌡 Temp', reading.temperature, _parseIdealMid(plant.temperature), 45.0),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
          Row(children: [
            const Icon(AppIcons.chart, size: 16, color: AppTheme.g700),
            const SizedBox(width: 8),
            Text('Current vs Ideal Conditions',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                )),
          ]),
          const SizedBox(height: 16),
          // Legend
          const Row(children: [
            _LegendDot(AppTheme.g500, 'Current'),
            SizedBox(width: 16),
            _LegendDot(AppTheme.faint, 'Ideal'),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: 160,
            child: BarChart(BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: 100,
              barTouchData: BarTouchData(enabled: false),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= conditions.length) {
                        return const SizedBox();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(conditions[i].$1,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: AppTheme.muted,
                            )),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (v, _) => Text('${v.toInt()}',
                        style: GoogleFonts.inter(
                            fontSize: 9, color: AppTheme.muted)),
                    interval: 25,
                  ),
                ),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) =>
                    const FlLine(color: AppTheme.faint, strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              barGroups: conditions.asMap().entries.map((e) {
                final cond = e.value;
                final current = (cond.$2 / cond.$4 * 100).clamp(0.0, 100.0);
                final ideal = (cond.$3 / cond.$4 * 100).clamp(0.0, 100.0);
                final diff = (current - ideal).abs();
                final color = diff < 15
                    ? AppTheme.g500
                    : diff < 30
                        ? AppTheme.amber
                        : AppTheme.red;

                return BarChartGroupData(x: e.key, barsSpace: 4, barRods: [
                  BarChartRodData(
                      toY: current,
                      color: color,
                      width: 18,
                      borderRadius: BorderRadius.circular(6)),
                  BarChartRodData(
                      toY: ideal,
                      color: AppTheme.faint,
                      width: 18,
                      borderRadius: BorderRadius.circular(6)),
                ]);
              }).toList(),
            )),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          )),
      const SizedBox(width: 5),
      Text(label,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: AppTheme.mid,
            fontWeight: FontWeight.w600,
          )),
    ]);
  }
}

// ── Sensor vs ideal table
class _SensorVsIdealTable extends StatelessWidget {
  final Plant plant;
  final SensorReading reading;
  const _SensorVsIdealTable({required this.plant, required this.reading});

  @override
  Widget build(BuildContext context) {
    final rows = [
      (
        '💧',
        'Soil Moisture',
        '${reading.moisture.toStringAsFixed(1)}%',
        plant.moisture
      ),
      (
        '🌫',
        'Humidity',
        '${reading.humidity.toStringAsFixed(1)}%',
        plant.humidity
      ),
      (
        '🌡',
        'Temperature',
        '${reading.temperature.toStringAsFixed(1)}°C',
        plant.temperature
      ),
      (
        '☀️',
        'Light',
        '${(reading.light / 1000).toStringAsFixed(1)} klux',
        plant.sunlight == 'Full Sun' ? '> 10 klux' : '2–8 klux'
      ),
    ];

    bool inRange(String current, String ideal) {
      final nums = RegExp(r'[\d.]+')
          .allMatches(current)
          .map((m) => double.parse(m.group(0)!))
          .toList();
      final idealNums = RegExp(r'[\d.]+')
          .allMatches(ideal)
          .map((m) => double.parse(m.group(0)!))
          .toList();
      if (nums.isEmpty || idealNums.length < 2) return true;
      return nums[0] >= idealNums[0] && nums[0] <= idealNums[1];
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppTheme.g50,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
            ),
            child: Row(children: [
              const Icon(AppIcons.info, size: 14, color: AppTheme.g700),
              const SizedBox(width: 6),
              Text('Sensor Reading vs Ideal Range',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  )),
            ]),
          ),
          // Table header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              Expanded(flex: 3, child: Text('PARAMETER', style: _hStyle())),
              Expanded(
                  flex: 2,
                  child: Text('CURRENT',
                      style: _hStyle(), textAlign: TextAlign.center)),
              Expanded(
                  flex: 2,
                  child: Text('IDEAL',
                      style: _hStyle(), textAlign: TextAlign.center)),
              Expanded(flex: 1, child: Text('', style: _hStyle())),
            ]),
          ),
          const Divider(height: 1, color: AppTheme.faint),
          ...rows.asMap().entries.map((e) {
            final row = e.value;
            final ok = inRange(row.$3, row.$4);
            return Column(children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(children: [
                  Expanded(
                      flex: 3,
                      child: Row(children: [
                        Icon(AppIcons.chart, size: 16, color: AppTheme.g700),
                        const SizedBox(width: 8),
                        Flexible(
                            child: Text(row.$2,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.ink,
                                ))),
                      ])),
                  Expanded(
                      flex: 2,
                      child: Text(row.$3,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ok ? AppTheme.g600 : AppTheme.red,
                          ),
                          textAlign: TextAlign.center)),
                  Expanded(
                      flex: 2,
                      child: Text(row.$4,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                          textAlign: TextAlign.center)),
                  Expanded(
                      flex: 1,
                      child: Center(
                        child: Icon(
                          ok ? AppIcons.check : AppIcons.error,
                          size: 14,
                          color: ok ? AppTheme.g500 : AppTheme.red,
                        ),
                      )),
                ]),
              ),
              if (e.key < rows.length - 1)
                const Divider(height: 1, color: AppTheme.faint),
            ]);
          }),
        ],
      ),
    );
  }

  TextStyle _hStyle() => GoogleFonts.inter(
        fontSize: 9,
        fontWeight: FontWeight.w800,
        color: AppTheme.muted,
        letterSpacing: 0.7,
      );
}

// ── Issues list
class _IssuesList extends StatelessWidget {
  final HealthPrediction pred;
  const _IssuesList({required this.pred});

  @override
  Widget build(BuildContext context) {
    if (pred.issues.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.g50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.g200),
        ),
        child: Row(children: [
          const Icon(AppIcons.check, size: 20, color: AppTheme.g500),
          const SizedBox(width: 12),
          Text('No issues detected! All conditions are optimal.',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.g700,
              )),
        ]),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Detected Issues',
        style: GoogleFonts.nunito(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppTheme.g900,
            )),
        const SizedBox(height: 12),
        ...pred.issues.map((issue) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.red.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.red.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                Icon(AppIcons.warning, size: 16, color: AppTheme.red),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(issue,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppTheme.ink,
                        ))),
              ]),
            )),
      ],
    );
  }
}

// ── Actionable advice
class _ActionableAdvice extends StatelessWidget {
  final HealthPrediction? pred;
  final Plant plant;
  final SensorReading reading;
  const _ActionableAdvice(
      {required this.pred, required this.plant, required this.reading});

  @override
  Widget build(BuildContext context) {
    if (pred == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        ),
        child: Text(
          'Custom plants can be added to your garden, but automated health prediction is disabled for them.',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppTheme.mid,
            height: 1.45,
          ),
        ),
      );
    }

    final advice = [
      {
        'icon': AppIcons.moisture,
        'title': 'Watering Schedule',
        'body': reading.moisture < 45
            ? 'Water now — soil is below optimal for ${plant.name}. Target: ${plant.moisture}.'
            : 'Moisture is good. Next watering in 1–2 days based on current trends.'
      },
      {
        'icon': AppIcons.humidity,
        'title': 'Air Circulation',
        'body': reading.humidity > 85
            ? 'Humidity is high (${reading.humidity.toStringAsFixed(0)}%). Improve ventilation to prevent fungal issues.'
            : 'Air circulation is adequate. Ideal humidity for ${plant.name}: ${plant.humidity}.'
      },
      {
        'icon': AppIcons.temperature,
        'title': 'Temperature Management',
        'body': reading.temperature > 33
            ? 'Temperature is elevated. Consider partial shading during peak afternoon hours.'
            : 'Temperature is within the comfortable range for ${plant.name}.'
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Actionable Advice',
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppTheme.g900,
            )),
        const SizedBox(height: 12),
        ...advice.map((a) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                        color: AppTheme.g50,
                        borderRadius: BorderRadius.circular(10)),
                    child: Center(
                        child: Icon(a['icon'] as IconData,
                            size: 18, color: AppTheme.g700)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a['title']! as String,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          )),
                      const SizedBox(height: 3),
                      Text(a['body']! as String,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppTheme.mid,
                            height: 1.45,
                          )),
                    ],
                  )),
                ],
              ),
            )),
      ],
    );
  }
}
