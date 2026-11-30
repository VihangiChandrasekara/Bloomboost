import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../services/plant_database.dart';
import '../models/models.dart';
import '../widgets/shared_widgets.dart';
import '../widgets/live_system_monitor_card.dart';
import 'plant_health_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

class MyGardenScreen extends StatelessWidget {
  const MyGardenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          _GardenHeader(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Consumer<AppState>(
                  builder: (_, state, __) {
                    if (state.myGarden.isEmpty) {
                      return _EmptyGarden();
                    }
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          LiveSystemMonitorCard(state: state),
                          const SizedBox(height: 18),
                          _GardenStats(),
                          const SizedBox(height: 18),
                          const _MoistureBarChart(),
                          const SizedBox(height: 18),
                          const _HumidityBarChart(),
                          const SizedBox(height: 18),
                          const _MoistureLineChart(),
                          const SizedBox(height: 18),
                          const _HumidityLineChart(),
                          const SizedBox(height: 18),
                          const _TemperatureLineChart(),
                          const SizedBox(height: 18),
                          const SectionHeader(title: 'Your Plants'),
                          const SizedBox(height: 12),
                          ...state.myGarden
                              .asMap()
                              .entries
                              .map((e) => _GardenItem(gp: e.value, index: e.key)),
                          const SizedBox(height: 24),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_my_garden',
        onPressed: () => _showAddPlantSheet(context),
        backgroundColor: AppTheme.g700,
        child: const Icon(AppIcons.add, color: Colors.white),
      ),
    );
  }

  void _showAddPlantSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddPlantSheet(),
    );
  }
}

class _GardenHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GradientHeader(
      bgAsset: 'assets/images/garden_bg.png',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('MY GARDEN',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.6),
                        letterSpacing: 0.8,
                      )),
                  Text('Plant Collection',
                      style: GoogleFonts.nunito(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      )),
                ]),
                Consumer<AppState>(
                  builder: (_, state, __) => Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(children: [
                      Text('${state.myGarden.length}',
                          style: GoogleFonts.inter(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          )),
                      Text('PLANTS',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.6),
                            letterSpacing: 0.6,
                          )),
                    ]),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GardenStats extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        final healthy = state.myGarden
            .where((g) => g.lastPrediction?.status == HealthStatus.healthy)
            .length;
        final warn = state.myGarden
            .where((g) => g.lastPrediction?.status == HealthStatus.warning)
            .length;
        final risk = state.myGarden
            .where((g) => g.lastPrediction?.status == HealthStatus.risk)
            .length;

        return Row(
          children: [
            _Stat('${state.myGarden.length}', 'Total', AppTheme.g700),
            const SizedBox(width: 10),
            _Stat('$healthy', 'Healthy', AppTheme.g500),
            const SizedBox(width: 10),
            _Stat('$warn', 'Attention', AppTheme.amber),
            const SizedBox(width: 10),
            _Stat('$risk', 'At Risk', AppTheme.red),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  final Color color;
  const _Stat(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        ),
        child: Column(children: [
          Text(value,
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              )),
          Text(label,
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted,
                letterSpacing: 0.5,
              )),
        ]),
      ),
    );
  }
}

// ── Bar chart: moisture per plant
class _MoistureBarChart extends StatelessWidget {
  const _MoistureBarChart();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        final plants = state.myGarden;
        final r = state.currentReading;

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
              Row(children: [
                const Icon(AppIcons.moisture, color: AppTheme.g700, size: 20),
                const SizedBox(width: 8),
                Text('Soil Moisture by Plant',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    )),
              ]),
              const SizedBox(height: 4),
              Text(
                  'Current: ${r.moisture.toStringAsFixed(1)}% across all sensors',
                  style: GoogleFonts.inter(
                      fontSize: 11, color: AppTheme.muted)),
              const SizedBox(height: 16),
              SizedBox(
                height: 140,
                child: BarChart(BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppTheme.g800,
                      getTooltipItem: (group, _, rod, __) {
                        final name = plants[group.x].plant.name;
                        return BarTooltipItem(
                          '$name\n${rod.toY.toStringAsFixed(1)}%',
                          GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= plants.length) {
                            return const SizedBox();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(plants[i].plant.name.substring(0, 1),
                                style: const TextStyle(fontSize: 14)),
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
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    drawVerticalLine: true,
                    getDrawingVerticalLine: (_) => FlLine(
                        color: AppTheme.faint.withValues(alpha: 0.5),
                        strokeWidth: 0.8),
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: AppTheme.faint, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: plants.asMap().entries.map((e) {
                    // Slightly vary per plant using index for visual interest
                    final moisture = (r.moisture + (e.key * 3.7) % 12 - 6)
                        .clamp(10.0, 100.0);
                    final color = moisture < 40
                        ? AppTheme.red
                        : moisture < 60
                            ? AppTheme.amber
                            : AppTheme.sky;
                    return BarChartGroupData(x: e.key, barRods: [
                      BarChartRodData(
                          toY: moisture,
                          color: color,
                          width: 22,
                          borderRadius: BorderRadius.circular(6)),
                    ]);
                  }).toList(),
                )),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Bar chart: humidity per plant
class _HumidityBarChart extends StatelessWidget {
  const _HumidityBarChart();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (_, state, __) {
        final plants = state.myGarden;
        final r = state.currentReading;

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
              Row(children: [
                const Icon(AppIcons.humidity, color: AppTheme.g700, size: 20),
                const SizedBox(width: 8),
                Text('Humidity by Plant',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    )),
              ]),
              const SizedBox(height: 4),
              Text(
                  'Current: ${r.humidity.toStringAsFixed(1)}% ambient humidity',
                  style: GoogleFonts.inter(
                      fontSize: 11, color: AppTheme.muted)),
              const SizedBox(height: 16),
              SizedBox(
                height: 140,
                child: BarChart(BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppTheme.g800,
                      getTooltipItem: (group, _, rod, __) {
                        final name = plants[group.x].plant.name;
                        return BarTooltipItem(
                          '$name\n${rod.toY.toStringAsFixed(1)}%',
                          GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= plants.length) {
                            return const SizedBox();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(plants[i].plant.name.substring(0, 1),
                                style: const TextStyle(fontSize: 14)),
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
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    drawVerticalLine: true,
                    getDrawingVerticalLine: (_) => FlLine(
                        color: AppTheme.faint.withValues(alpha: 0.5),
                        strokeWidth: 0.8),
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: AppTheme.faint, strokeWidth: 1),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: plants.asMap().entries.map((e) {
                    final humidity = (r.humidity + (e.key * 4.3) % 14 - 7)
                        .clamp(10.0, 100.0);
                    final color = humidity > 90
                        ? AppTheme.red
                        : humidity < 40
                            ? AppTheme.amber
                            : AppTheme.g400;
                    return BarChartGroupData(x: e.key, barRods: [
                      BarChartRodData(
                          toY: humidity,
                          color: color,
                          width: 22,
                          borderRadius: BorderRadius.circular(6)),
                    ]);
                  }).toList(),
                )),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Garden item card
class _GardenItem extends StatelessWidget {
  final GardenPlant gp;
  final int index;
  const _GardenItem({required this.gp, required this.index});

  @override
  Widget build(BuildContext context) {
    final pred = gp.lastPrediction;
    final healthColor = pred == null
        ? AppTheme.muted
        : pred.status == HealthStatus.healthy
            ? AppTheme.g500
            : pred.status == HealthStatus.warning
                ? AppTheme.amber
                : AppTheme.red;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.g900.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              AppPlantImage(
                imageUrl: gp.plant.imageUrl,
                width: 48,
                height: 48,
                borderRadius: BorderRadius.circular(14),
                fallbackIcon: gp.plant.icon,
              ),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    gp.nickname.isEmpty ? gp.plant.name : gp.nickname,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  Text('${gp.plant.name} • ${gp.location}',
                      style: GoogleFonts.inter(
                          fontSize: 12, color: AppTheme.muted)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                            color: healthColor, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Text(
                      pred?.label ??
                          (gp.plant.isCustom
                              ? 'Prediction unavailable'
                              : 'Analyzing...'),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.mid,
                      ),
                    ),
                    if (pred != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '${(pred.confidence * 100).toStringAsFixed(0)}% confidence',
                        style: GoogleFonts.inter(
                            fontSize: 10, color: AppTheme.muted),
                      ),
                    ] else if (gp.plant.isCustom) ...[
                      const SizedBox(width: 6),
                      Text(
                        'Custom plant',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ]),
                ],
              )),
              Column(children: [
                _IconBtn(AppIcons.search, () {
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HealthDetailScreen(gardenPlant: gp),
                      ));
                }),
                const SizedBox(height: 8),
                _IconBtn(AppIcons.delete, () {
                  context.read<AppState>().removeFromGarden(gp.plant.id);
                }, isDelete: true),
              ]),
            ],
          ),
          if (pred != null && pred.issues.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: healthColor.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: healthColor.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: pred.issues
                    .take(2)
                    .map((issue) => Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Row(children: [
                            Icon(Icons.info_outline,
                                size: 12, color: healthColor),
                            const SizedBox(width: 6),
                            Flexible(
                                child: Text(issue,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: AppTheme.mid,
                                    ))),
                          ]),
                        ))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDelete;
  const _IconBtn(this.icon, this.onTap, {this.isDelete = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: isDelete ? const Color(0xFFfff0ee) : AppTheme.g50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: isDelete ? const Color(0xFFfecaca) : AppTheme.g200),
        ),
        child: Center(
          child: Icon(icon,
              size: 16,
              color: isDelete ? const Color(0xFFdc2626) : AppTheme.g700),
        ),
      ),
    );
  }
}

class _EmptyGarden extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(AppIcons.garden, size: 56, color: AppTheme.g500),
            const SizedBox(height: 12),
            Text('Your Garden is Empty',
                style: GoogleFonts.nunito(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.g900,
                )),
            const SizedBox(height: 8),
            Text(
              'Tap the + button to add your first plant and start monitoring its health with IoT sensors.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppTheme.muted, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Add Plant Bottom Sheet
class AddPlantSheet extends StatefulWidget {
  const AddPlantSheet({super.key});

  @override
  State<AddPlantSheet> createState() => _AddPlantSheetState();
}

class _AddPlantSheetState extends State<AddPlantSheet> {
  int? _selectedId;
  final _nickCtrl = TextEditingController();
  String _location = 'Front Garden';
  final _locations = [
    'Front Garden',
    'Back Yard',
    'Balcony',
    'Rooftop',
    'Indoor',
    'Terrace'
  ];

  @override
  void dispose() {
    _nickCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.cream,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 14),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Add Plant to Garden',
                    style: GoogleFonts.nunito(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.g900,
                    )),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.faint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                        child: Icon(AppIcons.close,
                            size: 16, color: AppTheme.mid)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.55,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SELECT PLANT',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.mid,
                        letterSpacing: 0.8,
                      )),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isMobile ? 3 : 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.88,
                    ),
                    itemCount: plantsDB.length + 1,
                    itemBuilder: (_, i) {
                      if (i == plantsDB.length) {
                        // Custom plant card
                        return GestureDetector(
                          onTap: () {
                            _showAddCustomPlantDialog(context);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.faint,
                                width: 1.5,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(AppIcons.add,
                                    color: AppTheme.g700, size: 32),
                                const SizedBox(height: 4),
                                Text('Custom Plant',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.ink,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        );
                      }

                      final p = plantsDB[i];
                      final sel = _selectedId == p.id;
                      return GestureDetector(
                        onTap: () => setState(() {
                          _selectedId = p.id;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: sel ? AppTheme.g50 : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: sel ? AppTheme.g500 : AppTheme.faint,
                              width: sel ? 2 : 1.5,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppPlantImage(
                                imageUrl: p.imageUrl,
                                width: 36,
                                height: 36,
                                borderRadius: BorderRadius.circular(8),
                                fallbackIcon: p.icon,
                              ),
                              const SizedBox(height: 4),
                              Text(p.name,
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.ink,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                              Text(p.zone.split(',')[0],
                                  style: GoogleFonts.inter(
                                    fontSize: 9,
                                    color: AppTheme.muted,
                                  )),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text('NICKNAME (optional)',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.mid,
                        letterSpacing: 0.8,
                      )),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nickCtrl,
                    style: GoogleFonts.inter(
                        fontSize: 14, color: AppTheme.ink),
                    decoration: InputDecoration(
                      hintText: 'e.g. My Rooftop Plant',
                      hintStyle: GoogleFonts.inter(
                          color: AppTheme.muted, fontSize: 14),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.faint),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppTheme.faint, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppTheme.g500, width: 1.5),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('LOCATION',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.mid,
                        letterSpacing: 0.8,
                      )),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _locations.map((loc) {
                      final sel = _location == loc;
                      return GestureDetector(
                        onTap: () => setState(() => _location = loc),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? AppTheme.g700 : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: sel ? AppTheme.g700 : AppTheme.faint,
                            ),
                          ),
                          child: Text(loc,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: sel ? Colors.white : AppTheme.mid,
                              )),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                24, 12, 24, MediaQuery.of(context).viewInsets.bottom + 24),
            child: AppButton(
              label: 'Add to My Garden',
              onTap: () {
                if (_selectedId == null) return;
                final plant = plantsDB.firstWhere((p) => p.id == _selectedId);
                context
                    .read<AppState>()
                    .addToGarden(plant, _nickCtrl.text, _location);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('${plant.name} added to your garden!',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600)),
                  backgroundColor: AppTheme.g800,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddCustomPlantDialog(BuildContext parentContext) {
    final nameCtrl = TextEditingController();
    String pickedImagePath = '';

    showDialog(
      context: parentContext,
      useRootNavigator: true,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> pickPhoto() async {
            try {
              final result = await FilePicker.platform.pickFiles(
                type: FileType.image,
                allowMultiple: false,
                withData: true, // always request bytes
              );
              if (result != null && result.files.isNotEmpty) {
                final file = result.files.single;
                // Prefer bytes → data URL so image persists on all platforms (especially web)
                if (file.bytes != null && file.bytes!.isNotEmpty) {
                  final ext = (file.extension ?? 'png').toLowerCase();
                  final mime = ext == 'jpg' || ext == 'jpeg' ? 'image/jpeg' : 'image/png';
                  final dataUrl = Uri.dataFromBytes(file.bytes!, mimeType: mime).toString();
                  setDialogState(() {
                    pickedImagePath = dataUrl;
                  });
                  return;
                }
                // Fallback: file path (mobile/desktop only)
                if (file.path != null && file.path!.isNotEmpty) {
                  setDialogState(() {
                    pickedImagePath = file.path!;
                  });
                  return;
                }
              }
            } catch (e) {
              debugPrint('FilePicker error: $e');
            }

            // ImagePicker fallback
            try {
              final picker = ImagePicker();
              final XFile? photo = await picker.pickImage(
                source: ImageSource.gallery,
                maxWidth: 1024,
                maxHeight: 1024,
                imageQuality: 85,
              );
              if (photo != null) {
                final bytes = await photo.readAsBytes();
                if (bytes.isNotEmpty) {
                  // Always store as data URL so it works on web
                  final dataUrl = Uri.dataFromBytes(bytes, mimeType: 'image/jpeg').toString();
                  setDialogState(() {
                    pickedImagePath = dataUrl;
                  });
                  return;
                }
              }
            } catch (e) {
              debugPrint('ImagePicker error: $e');
            }
          }

          return Dialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            backgroundColor: AppTheme.cream,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(22),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Add Custom Plant',
                            style: GoogleFonts.nunito(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.g900,
                            )),
                        GestureDetector(
                          onTap: () => Navigator.pop(dialogCtx),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: AppTheme.faint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                                child: Icon(AppIcons.close,
                                    size: 16, color: AppTheme.mid)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text('PLANT NAME *',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.mid,
                          letterSpacing: 0.8,
                        )),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameCtrl,
                      autofocus: true,
                      style: GoogleFonts.inter(
                          fontSize: 14, color: AppTheme.ink),
                      decoration: InputDecoration(
                        hintText: 'e.g. Monstera / Orchid / Mint',
                        hintStyle: GoogleFonts.inter(color: AppTheme.muted),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                        fillColor: Colors.white,
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('PLANT PHOTO (Optional)',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.mid,
                          letterSpacing: 0.8,
                        )),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: pickPhoto,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: pickedImagePath.isNotEmpty
                                ? AppTheme.g500
                                : AppTheme.faint,
                            width: pickedImagePath.isNotEmpty ? 2 : 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (pickedImagePath.isNotEmpty)
                              AppPlantImage(
                                imageUrl: pickedImagePath,
                                width: 56,
                                height: 56,
                                borderRadius: BorderRadius.circular(12),
                              )
                            else
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppTheme.g50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.add_a_photo_outlined,
                                  color: AppTheme.g700,
                                  size: 26,
                                ),
                              ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pickedImagePath.isNotEmpty
                                        ? 'Photo Selected ✓'
                                        : 'Upload Plant Photo',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    pickedImagePath.isNotEmpty
                                        ? 'Tap to change photo'
                                        : 'Tap to pick photo from your device',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (pickedImagePath.isNotEmpty) ...[
                              TextButton(
                                onPressed: () {
                                  setDialogState(() {
                                    pickedImagePath = '';
                                  });
                                },
                                child: Text('Remove',
                                    style: GoogleFonts.inter(
                                        fontSize: 12, color: AppTheme.red)),
                              ),
                            ] else ...[
                              ElevatedButton.icon(
                                onPressed: pickPhoto,
                                icon: const Icon(Icons.upload_file, size: 15),
                                label: const Text('Upload'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.g700,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          if (nameCtrl.text.trim().isEmpty) return;

                          final finalImg = pickedImagePath.trim();

                          final newPlant = Plant(
                            id: DateTime.now().millisecondsSinceEpoch,
                            name: nameCtrl.text.trim(),
                            sci: 'Custom Plant',
                            icon: Icons.spa_outlined,
                            imageUrl: finalImg,
                            zone: 'wet,dry,intermediate',
                            cat: 'Other',
                            match: 95,
                            moisture: '60-80%',
                            humidity: '70-90%',
                            temperature: '22-28°C',
                            sunlight: 'Partial',
                            tips: [
                              'Keep in well-drained soil.',
                              'Water when top soil feels dry.'
                            ],
                            healthStatus: HealthStatus.healthy,
                            isCustom: true,
                          );

                          parentContext.read<AppState>().addToGarden(
                                newPlant,
                                nameCtrl.text.trim(),
                                'Front Garden',
                              );

                          Navigator.pop(dialogCtx); // Close dialog
                          Navigator.pop(parentContext); // Close bottom sheet

                          ScaffoldMessenger.of(parentContext).showSnackBar(
                              SnackBar(
                            content: Text(
                                '${nameCtrl.text.trim()} added to your garden!',
                                style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600)),
                            backgroundColor: AppTheme.g800,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ));
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.g700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('Add Plant',
                            style: GoogleFonts.inter(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Moisture Line Chart
class _MoistureLineChart extends StatelessWidget {
  const _MoistureLineChart({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (_, state, __) {
      final history = state.sensorHistory;
      if (history.isEmpty) return const SizedBox.shrink();
      final spots = history.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.moisture)).toList();
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: const [
              Icon(AppIcons.moisture, color: AppTheme.g700, size: 20),
              SizedBox(width: 8),
              Text('Moisture History', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: LineChart(LineChartData(
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppTheme.g700,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),
                ],
                titlesData: const FlTitlesData(show: false),
                gridData: FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
              )),
            ),
          ],
        ),
      );
    });
  }
}

// ── Humidity Line Chart
class _HumidityLineChart extends StatelessWidget {
  const _HumidityLineChart({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (_, state, __) {
      final history = state.sensorHistory;
      if (history.isEmpty) return const SizedBox.shrink();
      final spots = history.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.humidity)).toList();
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: const [
              Icon(AppIcons.humidity, color: AppTheme.g700, size: 20),
              SizedBox(width: 8),
              Text('Humidity History', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: LineChart(LineChartData(
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppTheme.g700,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),
                ],
                titlesData: const FlTitlesData(show: false),
                gridData: FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
              )),
            ),
          ],
        ),
      );
    });
  }
}

// ── Temperature Line Chart
class _TemperatureLineChart extends StatelessWidget {
  const _TemperatureLineChart({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (_, state, __) {
      final history = state.sensorHistory;
      if (history.isEmpty) return const SizedBox.shrink();
      final spots = history.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.temperature)).toList();
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: const [
              Icon(AppIcons.temperature, color: AppTheme.g700, size: 20),
              SizedBox(width: 8),
              Text('Temperature History', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: LineChart(LineChartData(
                minY: 0,
                maxY: 50,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: AppTheme.g700,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),
                ],
                titlesData: const FlTitlesData(show: false),
                gridData: FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
              )),
            ),
          ],
        ),
      );
    });
  }
}

