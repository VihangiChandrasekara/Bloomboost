// ============================================================
//  AI Recommendations Screen
//  lib/screens/recommendations_screen.dart
//
//  Shows personalized plant recommendations powered by the
//  Python Flask AI backend (TF-IDF + rule-based hybrid model).
//
//  The AI considers:
//   - Current sensor readings (moisture, humidity, temperature)
//   - User's climate zone (wet/dry/intermediate)
//   - Plants already in the user's garden (similarity)
//   - User's browsing/adding history (preferences)
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/shared_widgets.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen>
    with SingleTickerProviderStateMixin {
  // ── State variables ─────────────────────────────────────────
  bool _loading = true;          // True while fetching from API
  bool _apiOffline = false;      // True if Flask server is unreachable
  String? _error;                // Error message if API call fails
  List<Map<String, dynamic>> _recs = [];  // Recommendation list from AI

  // Used to show sensor data the AI used
  Map<String, dynamic>? _sensorUsed;
  String _userZone = 'wet';

  // Animation controller for staggered card entrance
  late AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _loadRecommendations();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Load recommendations from the Flask AI backend ──────────
  Future<void> _loadRecommendations() async {
    setState(() {
      _loading = true;
      _error = null;
      _apiOffline = false;
    });

    // First check if API is reachable
    final isOnline = await ApiService.isApiAvailable();
    if (!isOnline) {
      setState(() {
        _loading = false;
        _apiOffline = true;
      });
      return;
    }

    try {
      // Call /api/recommendations from the Flask backend
      final result = await ApiService.getRecommendations(limit: 10);

      setState(() {
        _recs       = List<Map<String, dynamic>>.from(result['recommendations'] ?? []);
        _sensorUsed = result['sensor_used'] as Map<String, dynamic>?;
        _userZone   = result['user_zone'] ?? 'wet';
        _loading    = false;
      });

      // Trigger staggered animations
      _animCtrl.forward(from: 0);

    } catch (e) {
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : 'Could not load recommendations';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          // ── Gradient Header ──────────────────────────────
          _RecommendationsHeader(zone: _userZone),

          // ── Body ─────────────────────────────────────────
          Expanded(
            child: _loading
                ? _buildLoading()
                : _apiOffline
                    ? _buildOfflineState()
                    : _error != null
                        ? _buildErrorState()
                        : _buildContent(),
          ),
        ],
      ),
    );
  }

  // ── Loading state ────────────────────────────────────────────
  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppTheme.g700),
          const SizedBox(height: 18),
          Text('AI is analysing your garden…',
              style: GoogleFonts.inter(color: AppTheme.muted, fontSize: 14)),
        ],
      ),
    );
  }

  // ── API offline state ────────────────────────────────────────
  Widget _buildOfflineState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_outlined, size: 64, color: AppTheme.muted),
            const SizedBox(height: 16),
            Text('Backend Offline',
                style: AppTheme.heading(20)),
            const SizedBox(height: 10),
            Text(
              'The AI recommendation engine is not reachable.\n'
              'Please start the Flask backend server:\n\n'
              '  cd backend\n'
              '  python app.py',
              textAlign: TextAlign.center,
              style: AppTheme.body(13),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadRecommendations,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.g700),
            ),
          ],
        ),
      ),
    );
  }

  // ── Error state ──────────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppTheme.red),
            const SizedBox(height: 16),
            Text('Something went wrong', style: AppTheme.heading(18)),
            const SizedBox(height: 10),
            Text(_error ?? 'Unknown error',
                textAlign: TextAlign.center,
                style: AppTheme.body(13)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadRecommendations,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Main content with recommendation cards ───────────────────
  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: _loadRecommendations,
      color: AppTheme.g700,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // AI info banner
          if (_sensorUsed != null) _SensorBanner(sensor: _sensorUsed!),
          const SizedBox(height: 16),

          // How AI works info card
          _AIExplainerCard(),
          const SizedBox(height: 20),

          // Section header
          Text('Plant Recommendations',
              style: AppTheme.heading(17)),
          const SizedBox(height: 4),
          Text('Python algorithm matches current moisture & humidity against plant database',
              style: AppTheme.body(12)),
          const SizedBox(height: 14),

          // Recommendation cards
          if (_recs.isEmpty)
            _buildEmptyState()
          else
            ...List.generate(_recs.length, (i) {
              // Staggered entrance animation for each card
              final delay = i * 0.08;
              final animation = Tween<double>(begin: 0, end: 1).animate(
                CurvedAnimation(
                  parent: _animCtrl,
                  curve: Interval(delay.clamp(0, 0.9), (delay + 0.4).clamp(0, 1),
                      curve: Curves.easeOut),
                ),
              );
              return AnimatedBuilder(
                animation: animation,
                builder: (ctx, child) => Opacity(
                  opacity: animation.value,
                  child: Transform.translate(
                    offset: Offset(0, 30 * (1 - animation.value)),
                    child: child,
                  ),
                ),
                child: _RecommendationCard(rec: _recs[i], isTopMatch: i == 0),
              );
            }),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.eco_outlined, size: 56, color: AppTheme.g300),
            const SizedBox(height: 12),
            Text('No recommendations yet',
                style: AppTheme.heading(16)),
            const SizedBox(height: 8),
            Text(
              'Add some plants to your garden so the AI\ncan learn your preferences!',
              textAlign: TextAlign.center,
              style: AppTheme.body(13),
            ),
          ],
        ),
      ),
    );
  }
}


// ════════════════════════════════════════════════════════════
//  Header Widget
// ════════════════════════════════════════════════════════════
class _RecommendationsHeader extends StatelessWidget {
  final String zone;
  const _RecommendationsHeader({required this.zone});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B4332), Color(0xFF2D6A4F)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Plant Recommendation',
                        style: GoogleFonts.nunito(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Recommendation Algorithm matches moisture & humidity to your plant database',
                style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.8)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// ════════════════════════════════════════════════════════════
//  Sensor Data Banner
// ════════════════════════════════════════════════════════════
class _SensorBanner extends StatelessWidget {
  final Map<String, dynamic> sensor;
  const _SensorBanner({required this.sensor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.g50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.g200),
      ),
      child: Row(
        children: [
          Icon(Icons.sensors, color: AppTheme.g700, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Current Sensor Data: '
              '${(sensor['moisture'] as num?)?.toStringAsFixed(0) ?? '--'}% Moisture · '
              '${(sensor['humidity'] as num?)?.toStringAsFixed(0) ?? '--'}% Humidity · '
              '${(sensor['temperature'] as num?)?.toStringAsFixed(1) ?? '--'}°C Temp',
              style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppTheme.g700,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}


// ════════════════════════════════════════════════════════════
//  AI Explainer Card - Recommendation Algorithm
// ════════════════════════════════════════════════════════════
class _AIExplainerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.g900.withValues(alpha: 0.04),
            AppTheme.g700.withValues(alpha: 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.g200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology_outlined, color: AppTheme.g700, size: 20),
              const SizedBox(width: 8),
              Text('Recommendation Algorithm',
                  style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.g900)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Python compares Current Moisture & Current Humidity with the Plant Database to return the Best Match:',
            style: GoogleFonts.inter(fontSize: 11, color: AppTheme.mid),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _algoStep(
                  icon: Icons.water_drop_outlined,
                  stepNum: '1',
                  label: 'Current Moisture & Humidity',
                  color: AppTheme.sky,
                ),
              ),
              const Icon(Icons.arrow_forward, size: 14, color: AppTheme.muted),
              Expanded(
                child: _algoStep(
                  icon: Icons.storage_outlined,
                  stepNum: '2',
                  label: 'Plant Database Search',
                  color: AppTheme.g600,
                ),
              ),
              const Icon(Icons.arrow_forward, size: 14, color: AppTheme.muted),
              Expanded(
                child: _algoStep(
                  icon: Icons.stars_rounded,
                  stepNum: '3',
                  label: 'Best Match Output',
                  color: AppTheme.amber,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _algoStep({
    required IconData icon,
    required String stepNum,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(8),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppTheme.g900,
            ),
          ),
        ],
      ),
    );
  }
}


// ════════════════════════════════════════════════════════════
//  Recommendation Card
// ════════════════════════════════════════════════════════════
class _RecommendationCard extends StatelessWidget {
  final Map<String, dynamic> rec;
  final bool isTopMatch;
  const _RecommendationCard({required this.rec, this.isTopMatch = false});

  @override
  Widget build(BuildContext context) {
    final plant  = rec['plant'] as Map<String, dynamic>;
    final score  = (rec['score'] as num?)?.toDouble() ?? 0.0;
    final reason = rec['reason'] as String? ?? '';

    // Score color
    final scoreColor = score >= 0.8 ? AppTheme.g600
        : score >= 0.6 ? AppTheme.amber
        : AppTheme.red;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isTopMatch ? AppTheme.g600 : AppTheme.g700.withValues(alpha: 0.08),
          width: isTopMatch ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isTopMatch
                ? AppTheme.g600.withValues(alpha: 0.12)
                : AppTheme.g900.withValues(alpha: 0.04),
            blurRadius: isTopMatch ? 16 : 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isTopMatch) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF15803D), Color(0xFF22C55E)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.stars, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      'BEST MATCH',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Plant image
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 80, height: 80,
                    child: AppPlantImage(
                      imageUrl: plant['image_url'] as String? ?? '',
                      width: 80, height: 80,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(plant['name'] as String? ?? '',
                                style: GoogleFonts.nunito(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.g900)),
                          ),
                          // AI match score badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: scoreColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${(score * 100).toStringAsFixed(0)}% match',
                              style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: scoreColor),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(plant['scientific_name'] as String? ?? '',
                          style: GoogleFonts.inter(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: AppTheme.muted)),
                      const SizedBox(height: 6),

                      // AI reason chip
                      if (reason.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.g50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.g200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome,
                                  size: 10, color: AppTheme.g600),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  reason,
                                  style: GoogleFonts.inter(
                                      fontSize: 10, color: AppTheme.g700),
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 8),

                      // Score breakdown bar
                      _ScoreBreakdownBar(rec: rec),
                    ],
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


// ════════════════════════════════════════════════════════════
//  Score Breakdown Bar
//  Shows the 3 AI components visually
// ════════════════════════════════════════════════════════════
class _ScoreBreakdownBar extends StatelessWidget {
  final Map<String, dynamic> rec;
  const _ScoreBreakdownBar({required this.rec});

  @override
  Widget build(BuildContext context) {
    final rule = (rec['rule_score']  as num?)?.toDouble() ?? 0.0;
    final sim  = (rec['sim_score']   as num?)?.toDouble() ?? 0.0;
    final pref = (rec['pref_score']  as num?)?.toDouble() ?? 0.0;

    return Row(
      children: [
        _MiniBar('Env', rule, AppTheme.sky),
        const SizedBox(width: 6),
        _MiniBar('Sim', sim, AppTheme.g500),
        const SizedBox(width: 6),
        _MiniBar('Pref', pref, AppTheme.amber),
      ],
    );
  }
}

class _MiniBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _MiniBar(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.inter(fontSize: 9, color: AppTheme.muted)),
          const SizedBox(height: 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value.clamp(0.0, 1.0),
              backgroundColor: AppTheme.faint,
              color: color,
              minHeight: 5,
            ),
          ),
        ],
      ),
    );
  }
}
