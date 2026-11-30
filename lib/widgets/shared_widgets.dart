import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../utils/app_icons.dart';
import '../utils/app_theme.dart';
import '../screens/main_shell.dart';

import 'dart:io';
import 'package:flutter/foundation.dart';

/// Smart plant image renderer supporting local assets, network images, and picked files
class AppPlantImage extends StatelessWidget {
  final String imageUrl;
  final double width;
  final double height;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;
  final BoxFit fit;

  const AppPlantImage({
    super.key,
    required this.imageUrl,
    this.width = 52,
    this.height = 52,
    this.borderRadius,
    this.fallbackIcon = AppIcons.herb,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(16);

    Widget placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.g50,
        borderRadius: radius,
      ),
      child: Center(
        child: Icon(fallbackIcon, color: AppTheme.g700, size: width * 0.5),
      ),
    );

    if (imageUrl.isEmpty) return placeholder;

    final isAsset = imageUrl.startsWith('assets/');
    final isDataUri = imageUrl.startsWith('data:image');
    final isHttpOrBlob = imageUrl.startsWith('http') || imageUrl.startsWith('blob:');

    Widget imageWidget;
    if (isAsset) {
      imageWidget = Image.asset(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => placeholder,
      );
    } else if (isDataUri) {
      try {
        final bytes = UriData.parse(imageUrl).contentAsBytes();
        imageWidget = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => placeholder,
        );
      } catch (_) {
        imageWidget = placeholder;
      }
    } else if (isHttpOrBlob || kIsWeb) {
      imageWidget = Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => placeholder,
      );
    } else {
      imageWidget = Image.file(
        File(imageUrl),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: imageWidget,
    );
  }
}

class GradientHeader extends StatelessWidget {
  final Widget child;
  final double bottomRadius;
  final List<Color>? colors;
  final bool showNavigation;
  final double maxContentWidth;
  final String? bgAsset;

  const GradientHeader({
    super.key,
    required this.child,
    this.bottomRadius = 30,
    this.colors,
    this.showNavigation = true,
    this.maxContentWidth = 1200,
    this.bgAsset,
  });

  @override
  Widget build(BuildContext context) {
    final shell = ShellNavigator.of(context);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors ?? [const Color(0xFF0F2D1E), const Color(0xFF1B4D36)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(bottomRadius),
          bottomRight: Radius.circular(bottomRadius),
        ),
      ),
      child: Stack(
        children: [
          if (bgAsset != null)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(bottomRadius),
                  bottomRight: Radius.circular(bottomRadius),
                ),
                child: Opacity(
                  opacity: 0.25,
                  child: Image.asset(
                    bgAsset!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxContentWidth),
                child: showNavigation
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            child: Row(
                              children: [
                                const Spacer(),
                                _HeaderIconButton(
                                  icon: Icons.auto_awesome_outlined,
                                  onTap: () => shell?.navigateTo(5),
                                ),
                                const SizedBox(width: 8),
                                _HeaderIconButton(
                                  icon: AppIcons.alerts,
                                  onTap: () => shell?.navigateTo(6),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: child,
                          ),
                        ],
                      )
                    : child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class SensorCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final double fillFraction;
  final Color fillColor;
  final String status;
  final bool isWarn;
  final String? bgAsset;

  const SensorCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.fillFraction,
    required this.fillColor,
    required this.status,
    this.isWarn = false,
    this.bgAsset,
  });

  @override
  Widget build(BuildContext context) {
    final asset = bgAsset ?? switch (label.toLowerCase()) {
      var l when l.contains('moisture') => 'assets/images/moisture_bg.png',
      var l when l.contains('humidity') => 'assets/images/humidity_bg.png',
      var l when l.contains('temp') => 'assets/images/temperature_bg.png',
      var l when l.contains('light') || l.contains('sun') => 'assets/images/sunlight_bg.png',
      _ => null,
    };

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            if (asset != null)
              Positioned.fill(
                child: Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(color: AppTheme.g900),
                ),
              ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.65),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: Colors.white, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          label,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.9),
                            letterSpacing: 0.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        value,
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                      if (unit.isNotEmpty) ...[
                        const SizedBox(width: 2),
                        Text(
                          unit,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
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

class PlantCard extends StatelessWidget {
  final Plant plant;
  final VoidCallback onTap;

  const PlantCard({super.key, required this.plant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cfColor = plant.match >= 85
        ? AppTheme.g500
        : plant.match >= 70
            ? AppTheme.amber
            : AppTheme.red;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.g700.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: AppTheme.g900.withValues(alpha: 0.07),
              blurRadius: 14,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image Banner ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Small rounded image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AppPlantImage(
                      imageUrl: plant.imageUrl,
                      width: 80,
                      height: 80,
                      borderRadius: BorderRadius.circular(12),
                      fallbackIcon: plant.icon,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name + sci + match badge
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plant.name,
                                    style: GoogleFonts.nunito(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.g900,
                                      height: 1.1,
                                    ),
                                  ),
                                  Text(
                                    plant.sci,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: AppTheme.muted,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: cfColor,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  )
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.psychology_rounded, color: Colors.white, size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${plant.match}% Match',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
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

            // ── Body ───────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category + zone tags
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _tag(plant.cat, AppTheme.g100, AppTheme.g700,
                          Icons.category_outlined),
                      ...plant.zone.split(',').map((z) => _tag(
                          '${z.trim().substring(0, 1).toUpperCase()}${z.trim().substring(1)} Zone',
                          AppTheme.skyL,
                          const Color(0xFF0369a1),
                          Icons.location_on_outlined)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── Sensor Range Stats ──────────────────────
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.cream,
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: AppTheme.g700.withValues(alpha: 0.07)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _statItem(
                            icon: AppIcons.moisture,
                            label: 'Moisture',
                            value: plant.moisture,
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                        Container(
                            width: 1,
                            height: 36,
                            color: AppTheme.faint),
                        Expanded(
                          child: _statItem(
                            icon: AppIcons.humidity,
                            label: 'Humidity',
                            value: plant.humidity,
                            color: AppTheme.g600,
                          ),
                        ),
                        Container(
                            width: 1,
                            height: 36,
                            color: AppTheme.faint),
                        Expanded(
                          child: _statItem(
                            icon: AppIcons.temperature,
                            label: 'Temp',
                            value: plant.temperature,
                            color: AppTheme.amber,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Diseases ────────────────────────────────
                  if (plant.diseases.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 14, color: AppTheme.red),
                        const SizedBox(width: 5),
                        Text(
                          'Common Diseases',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.mid,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: plant.diseases
                          .take(3)
                          .map((d) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F0),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: AppTheme.red
                                          .withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  d.contains('(')
                                      ? d.substring(0, d.indexOf('(')).trim()
                                      : d,
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFB91C1C),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 10),

                  // ── Match progress bar ──────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: plant.match / 100,
                            backgroundColor: AppTheme.faint,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(cfColor),
                            minHeight: 5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Tap for details →',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.g500,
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

  Widget _tag(String txt, Color bg, Color fg, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 10, color: fg),
            const SizedBox(width: 4),
            Text(
              txt,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      );

  Widget _statItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) =>
      Column(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 3),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      );
}

class HealthBadge extends StatelessWidget {
  final HealthStatus? status;

  const HealthBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (status) {
      HealthStatus.healthy => (AppTheme.g500, 'Healthy'),
      HealthStatus.warning => (AppTheme.amber, 'Needs Attention'),
      HealthStatus.risk => (AppTheme.red, 'At Risk'),
      _ => (AppTheme.muted, 'Unknown'),
    };
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.mid,
          ),
        ),
      ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppTheme.g900,
          ),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.g500,
              ),
            ),
          ),
      ],
    );
  }
}

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool outline;
  final Color? color;

  const AppButton({
    super.key,
    required this.label,
    this.onTap,
    this.outline = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor:
              outline ? Colors.transparent : (color ?? AppTheme.g700),
          foregroundColor: outline ? (color ?? AppTheme.g700) : Colors.white,
          side: outline
              ? BorderSide(color: color ?? AppTheme.g700, width: 1.5)
              : null,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
