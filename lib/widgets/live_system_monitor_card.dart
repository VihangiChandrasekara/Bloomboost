import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../models/models.dart';

class LiveSystemMonitorCard extends StatefulWidget {
  final AppState state;
  final bool showHeader;
  const LiveSystemMonitorCard({
    super.key,
    required this.state,
    this.showHeader = true,
  });

  @override
  State<LiveSystemMonitorCard> createState() => _LiveSystemMonitorCardState();
}

class _LiveSystemMonitorCardState extends State<LiveSystemMonitorCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.state.currentReading;
    final isWaterNeeded = r.moisture < 35;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.g900.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.g700.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(AppIcons.settings,
                          color: AppTheme.g700, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LIVE SYSTEM MONITOR',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: AppTheme.muted,
                          ),
                        ),
                        Text(
                          'Smart IoT Status',
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.g900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Live Pulse Pill
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (_, __) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.green.withValues(alpha: 0.12 * _pulseAnimation.value),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.green.withValues(alpha: 0.4 * _pulseAnimation.value),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.green.withValues(alpha: _pulseAnimation.value),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'LIVE',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.g700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // 1. Water Status Badge: Dynamic Hydration Dial / Pulsing Drop Badge
          _buildHydrationBadge(isWaterNeeded, r.moisture),

          const SizedBox(height: 14),

          // 2. Device Telemetry Chip Row: Horizontal Telemetry Bar
          _buildTelemetryBar(),

          const SizedBox(height: 16),

          // 3. Live Sensor Cards with Background Images (Moisture, Humidity, Temperature)
          _buildSensorCards(r),
        ],
      ),
    );
  }

  Widget _buildHydrationBadge(bool isWaterNeeded, double moisture) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (_, __) {
        final badgeColor = isWaterNeeded ? AppTheme.red : AppTheme.sky;
        final bgGradient = isWaterNeeded
            ? [const Color(0xFFFFF1F0), const Color(0xFFFFE8E6)]
            : [const Color(0xFFF0F9FF), const Color(0xFFE0F2FE)];

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: bgGradient),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              // Pulsing Water Drop Container
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: badgeColor.withValues(alpha: 0.3 * _pulseAnimation.value),
                      blurRadius: 10 * _pulseAnimation.value,
                      spreadRadius: 2 * _pulseAnimation.value,
                    ),
                  ],
                ),
                child: Icon(
                  isWaterNeeded ? AppIcons.warning : AppIcons.moisture,
                  color: badgeColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isWaterNeeded ? 'Water Needed' : 'Hydrated',
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: isWaterNeeded
                                ? const Color(0xFF991B1B)
                                : const Color(0xFF0369A1),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${moisture.toStringAsFixed(0)}%',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isWaterNeeded
                                  ? const Color(0xFF991B1B)
                                  : const Color(0xFF0369A1),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isWaterNeeded
                          ? 'Soil moisture is low • Irrigate your plants now'
                          : 'Optimal soil moisture • Next water in ~2 days',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: isWaterNeeded
                            ? const Color(0xFFB91C1C)
                            : const Color(0xFF0284C7),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTelemetryBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.g700.withValues(alpha: 0.06)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 450;
          if (isCompact) {
            return Column(
              children: [
                _telemetryItem(
                  icon: Icons.circle,
                  iconColor: AppTheme.green,
                  isPulsing: true,
                  title: 'ESP32 Node',
                  value: '14ms • Online',
                ),
                const Divider(height: 12),
                _telemetryItem(
                  icon: Icons.battery_full_rounded,
                  iconColor: AppTheme.green,
                  title: 'Battery Level',
                  value: '100% Full',
                ),
                const Divider(height: 12),
                _telemetryItem(
                  icon: Icons.wifi,
                  iconColor: AppTheme.g700,
                  title: 'Wi-Fi Signal',
                  value: 'Connected (-42dBm)',
                ),
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _telemetryItem(
                  icon: Icons.circle,
                  iconColor: AppTheme.green,
                  isPulsing: true,
                  title: 'ESP32 Node',
                  value: 'Online (14ms)',
                ),
              ),
              Container(width: 1, height: 24, color: AppTheme.g700.withValues(alpha: 0.12)),
              Expanded(
                child: _telemetryItem(
                  icon: Icons.battery_full_rounded,
                  iconColor: AppTheme.green,
                  title: 'Battery',
                  value: '100% Full',
                ),
              ),
              Container(width: 1, height: 24, color: AppTheme.g700.withValues(alpha: 0.12)),
              Expanded(
                child: _telemetryItem(
                  icon: Icons.wifi,
                  iconColor: AppTheme.g700,
                  title: 'Wi-Fi Signal',
                  value: 'Connected',
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _telemetryItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    bool isPulsing = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isPulsing)
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (_, __) => Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor.withValues(alpha: _pulseAnimation.value),
                boxShadow: [
                  BoxShadow(
                    color: iconColor.withValues(alpha: 0.5 * _pulseAnimation.value),
                    blurRadius: 6,
                  )
                ],
              ),
            ),
          )
        else
          Icon(icon, color: iconColor, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                value,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppTheme.g900,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSensorCards(SensorReading r) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final isNarrow = constraints.maxWidth < 600;
        final cardList = [
          _ImageSensorCard(
            title: 'Moisture',
            value: '${r.moisture.toStringAsFixed(1)}%',
            subtitle: r.moisture < 35 ? 'Low Water' : 'Optimal Soil',
            icon: AppIcons.moisture,
            bgImageAsset: 'assets/images/moisture_bg.png',
            accentColor: AppTheme.sky,
          ),
          _ImageSensorCard(
            title: 'Humidity',
            value: '${r.humidity.toStringAsFixed(1)}%',
            subtitle: r.humidity > 85 ? 'High Humidity' : 'Healthy Air',
            icon: AppIcons.humidity,
            bgImageAsset: 'assets/images/humidity_bg.png',
            accentColor: AppTheme.g400,
          ),
          _ImageSensorCard(
            title: 'Temperature',
            value: '${r.temperature.toStringAsFixed(1)}°C',
            subtitle: r.temperature > 32 ? 'Warm Ambient' : 'Optimal Temp',
            icon: AppIcons.temperature,
            bgImageAsset: 'assets/images/temperature_bg.png',
            accentColor: AppTheme.amber,
          ),
        ];

        if (isNarrow) {
          return Column(
            children: cardList
                .map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SizedBox(height: 110, child: c),
                    ))
                .toList(),
          );
        }

        return Row(
          children: cardList
              .map((c) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(height: 110, child: c),
                    ),
                  ))
              .toList(),
        );
      },
    );
  }
}

class _ImageSensorCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final String bgImageAsset;
  final Color accentColor;

  const _ImageSensorCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.bgImageAsset,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Background Image
            Positioned.fill(
              child: Image.asset(
                bgImageAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: AppTheme.g800),
              ),
            ),
            // Glassmorphic Gradient Overlay
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.70),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(icon, color: Colors.white, size: 18),
                      ),
                      Text(
                        title.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.85),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: accentColor,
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
