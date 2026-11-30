import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../models/models.dart';
import '../widgets/shared_widgets.dart';

class PlantDetailScreen extends StatelessWidget {
  final Plant plant;
  const PlantDetailScreen({super.key, required this.plant});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          _DetailHeader(plant: plant),
          Expanded(
            child: Consumer<AppState>(
              builder: (_, state, __) => SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tags row
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _Tag('${plant.zone.split(',')[0]} Zone',
                          AppTheme.skyL, const Color(0xFF0369a1)),
                      _Tag(plant.cat, AppTheme.g100, AppTheme.g700),
                      _Tag('${plant.match}% ML Match',
                          AppTheme.amberL, AppTheme.amberD),
                    ]),
                    const SizedBox(height: 20),
                    // Condition stats
                    const _Tag2('Ideal Growing Conditions'),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth > 600;
                        return GridView.count(
                          crossAxisCount: isWide ? 4 : 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: isWide ? 1.4 : 1.7,
                          children: [
                            _StatBox(AppIcons.moisture, 'Soil Moisture', plant.moisture),
                            _StatBox(AppIcons.humidity, 'Humidity', plant.humidity),
                            _StatBox(AppIcons.temperature, 'Temperature', plant.temperature),
                            _StatBox(AppIcons.light, 'Sunlight', plant.sunlight),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    // ── Why This Plant? (Recommendation Engine) ──
                    const _Tag2('Why This Plant?'),
                    const SizedBox(height: 4),
                    Text(
                      'The recommendation engine compares your live IoT sensor readings with this plant\'s ideal ranges to compute the ML match score.',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.mid,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildRecommendationEngine(state),
                    const SizedBox(height: 20),

                    // ── Suitable Climate Zones ──
                    const _Tag2('Suitable Climate Zones'),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: plant.zone
                          .split(',')
                          .map((z) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [AppTheme.g50, Color(0xFFe8f5e9)],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppTheme.g200),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.wb_sunny_outlined,
                                        size: 14, color: AppTheme.g700),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${z.trim().substring(0, 1).toUpperCase()}${z.trim().substring(1)} Zone',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.g700,
                                      ),
                                    ),
                                  ],
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 20),

                    // ── Diseases Section ──
                    if (plant.diseases.isNotEmpty) ...[
                      const _Tag2('Common Diseases'),
                      const SizedBox(height: 4),
                      Text(
                        'Monitor for these diseases. Early detection prevents crop loss.',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppTheme.mid,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...plant.diseases.asMap().entries.map((entry) {
                        final d = entry.value;
                        final commonName = d.contains('(')
                            ? d.substring(0, d.indexOf('(')).trim()
                            : d;
                        final sciName = d.contains('(')
                            ? d
                                .substring(
                                    d.indexOf('(') + 1, d.lastIndexOf(')'))
                                .trim()
                            : '';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppTheme.red.withValues(alpha: 0.15)),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.red.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F0),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(
                                  child: Icon(Icons.bug_report_outlined,
                                      size: 18,
                                      color: Color(0xFFDC2626)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      commonName,
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF991B1B),
                                      ),
                                    ),
                                    if (sciName.isNotEmpty)
                                      Text(
                                        sciName,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color: AppTheme.muted,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                    ],

                    // Tips
                    const _Tag2('Care Tips'),
                    const SizedBox(height: 12),
                    ...plant.tips.map((tip) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(AppIcons.herb,
                                  size: 17, color: AppTheme.g700),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: Text(tip,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: AppTheme.ink,
                                        height: 1.5,
                                      ))),
                            ],
                          ),
                        )),
                    const SizedBox(height: 20),
                    // Add to garden button
                    Consumer<AppState>(
                      builder: (_, state, __) {
                        final inGarden =
                            state.myGarden.any((g) => g.plant.id == plant.id);
                        return SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: inGarden
                                ? null
                                : () {
                                    state.addToGarden(plant, '', 'Garden');
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(
                                      content: Text(
                                          '${plant.name} added to your garden!',
                                          style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600)),
                                      backgroundColor: AppTheme.g800,
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12)),
                                    ));
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  inGarden ? AppTheme.g300 : AppTheme.g700,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            child: Text(
                              inGarden
                                  ? 'In Your Garden'
                                  : 'Add to My Garden',
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationEngine(AppState state) {
    final r = state.currentReading;

    bool _inRange(double val, String rangeStr) {
      final nums = RegExp(r'[\d.]+')
          .allMatches(rangeStr)
          .map((m) => double.parse(m.group(0)!))
          .toList();
      if (nums.length < 2) return true;
      return val >= nums[0] && val <= nums[1];
    }

    final moistOk = _inRange(r.moisture, plant.moisture);
    final humiOk = _inRange(r.humidity, plant.humidity);
    final tempOk = _inRange(r.temperature, plant.temperature);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.g50, Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.g200),
        boxShadow: [
          BoxShadow(
            color: AppTheme.g700.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.g700.withValues(alpha: 0.06),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(
                  bottom:
                      BorderSide(color: AppTheme.g200.withValues(alpha: 0.5))),
            ),
            child: Row(
              children: [
                const Icon(Icons.psychology_rounded,
                    size: 18, color: AppTheme.g700),
                const SizedBox(width: 8),
                Text(
                  'Live Sensor vs. Ideal Range',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.g900,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.g700,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${plant.match}% Match',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Comparison rows
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _comparisonRow(
                  icon: AppIcons.moisture,
                  label: 'Soil Moisture',
                  live: '${r.moisture.toStringAsFixed(1)}%',
                  ideal: plant.moisture,
                  isOk: moistOk,
                  color: const Color(0xFF0284C7),
                ),
                const SizedBox(height: 10),
                _comparisonRow(
                  icon: AppIcons.humidity,
                  label: 'Humidity',
                  live: '${r.humidity.toStringAsFixed(1)}%',
                  ideal: plant.humidity,
                  isOk: humiOk,
                  color: AppTheme.g600,
                ),
                const SizedBox(height: 10),
                _comparisonRow(
                  icon: AppIcons.temperature,
                  label: 'Temperature',
                  live: '${r.temperature.toStringAsFixed(1)}°C',
                  ideal: plant.temperature,
                  isOk: tempOk,
                  color: AppTheme.amber,
                ),
              ],
            ),
          ),
          // Why caption
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.g50,
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(16)),
              border: Border(
                  top: BorderSide(
                      color: AppTheme.g200.withValues(alpha: 0.5))),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    size: 14, color: AppTheme.g600),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    moistOk && humiOk && tempOk
                        ? 'Your current conditions are optimal for growing ${plant.name}.'
                        : 'Some conditions are outside the ideal range. Adjust watering or shelter to improve the match.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.g700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparisonRow({
    required IconData icon,
    required String label,
    required String live,
    required String ideal,
    required bool isOk,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(child: Icon(icon, size: 16, color: color)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
              Row(
                children: [
                  Text(
                    'Live: $live',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isOk ? AppTheme.g600 : AppTheme.red,
                    ),
                  ),
                  Text(
                    '  •  Ideal: $ideal',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppTheme.mid,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isOk
                ? AppTheme.g500.withValues(alpha: 0.12)
                : AppTheme.red.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isOk ? Icons.check_rounded : Icons.close_rounded,
            size: 14,
            color: isOk ? AppTheme.g600 : AppTheme.red,
          ),
        ),
      ],
    );
  }
}


class _DetailHeader extends StatelessWidget {
  final Plant plant;
  const _DetailHeader({required this.plant});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 56, 22, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.g900, AppTheme.g700],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                child: Icon(AppIcons.back, color: Colors.white, size: 18),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              AppPlantImage(
                imageUrl: plant.imageUrl,
                width: 68,
                height: 68,
                borderRadius: BorderRadius.circular(20),
                fallbackIcon: plant.icon,
              ),
              const SizedBox(width: 16),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plant.name,
                      style: GoogleFonts.nunito(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      )),
                  Text(plant.sci,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.65),
                        fontStyle: FontStyle.italic,
                      )),
                ],
              )),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _StatBox(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return SensorCard(
      icon: icon,
      label: label,
      value: value,
      unit: '',
      fillFraction: 1.0,
      fillColor: Colors.white,
      status: '',
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const _Tag(this.text, this.bg, this.fg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: fg,
          )),
    );
  }
}

class _Tag2 extends StatelessWidget {
  final String text;
  const _Tag2(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: GoogleFonts.nunito(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppTheme.g900,
      ));
}
