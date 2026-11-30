import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../widgets/shared_widgets.dart';
import 'plant_detail_screen.dart';
import 'my_garden_screen.dart';

class PlantsScreen extends StatefulWidget {
  const PlantsScreen({super.key});

  @override
  State<PlantsScreen> createState() => _PlantsScreenState();
}

class _PlantsScreenState extends State<PlantsScreen> {
  String _activeFilter = 'all';
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  int _visibleCount = 10;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppState>().fetchPlants();
    });
  }

  void _resetPagination() => setState(() => _visibleCount = _pageSize);

  final _filters = [
    ('all', 'All'),
    ('wet', 'Wet'),
    ('dry', 'Dry'),
    ('intermediate', 'Intermediate'),
    ('arid', 'Arid'),
    ('Herb', 'Herbs'),
    ('Vegetable', 'Vegetables'),
    ('Fruit', 'Fruits'),
    ('Tree', 'Trees'),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          _PlantsHeader(
            filters: _filters,
            activeFilter: _activeFilter,
            onFilter: (f) => setState(() { _activeFilter = f; _visibleCount = _pageSize; }),
            searchCtrl: _searchCtrl,
            onSearch: (q) => setState(() { _searchQuery = q; _visibleCount = _pageSize; }),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Consumer<AppState>(
                  builder: (_, state, __) {
                    var plants = state.getRecommendedPlants(filter: _activeFilter).toList();
                    if (_searchQuery.isNotEmpty) {
                      final q = _searchQuery.toLowerCase();
                      plants = plants
                          .where((p) =>
                              p.name.toLowerCase().contains(q) ||
                              p.sci.toLowerCase().contains(q) ||
                              p.cat.toLowerCase().contains(q))
                          .toList();
                    }
                    plants.sort((a, b) => b.match.compareTo(a.match));

                    if (plants.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(AppIcons.search,
                                size: 48, color: AppTheme.muted),
                            const SizedBox(height: 12),
                            Text('No plants found',
                                style: GoogleFonts.nunito(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.g900,
                                )),
                            const SizedBox(height: 6),
                            Text(
                              'Try a different filter or search term',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final visible = plants.take(_visibleCount).toList();
                    final hasMore = plants.length > _visibleCount;

                    return RefreshIndicator(
                      color: AppTheme.g700,
                      onRefresh: () async {
                        _resetPagination();
                        await state.fetchPlants();
                      },
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                        itemCount: visible.length + (hasMore ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (i == visible.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 8),
                              child: Center(
                                child: TextButton.icon(
                                  onPressed: () => setState(() => _visibleCount += _pageSize),
                                  icon: const Icon(Icons.expand_more, color: AppTheme.g700),
                                  label: Text(
                                    'See More (${plants.length - _visibleCount} remaining)',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.g700,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          return PlantCard(
                            plant: visible[i],
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlantDetailScreen(plant: visible[i]),
                                )),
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
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_plants',
        onPressed: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const AddPlantSheet(),
        ),
        backgroundColor: AppTheme.g700,
        foregroundColor: Colors.white,
        child: const Icon(AppIcons.add, size: 28),
      ),
    );
  }
}

class _PlantsHeader extends StatelessWidget {
  final List<(String, String)> filters;
  final String activeFilter;
  final ValueChanged<String> onFilter;
  final TextEditingController searchCtrl;
  final ValueChanged<String> onSearch;

  const _PlantsHeader({
    required this.filters,
    required this.activeFilter,
    required this.onFilter,
    required this.searchCtrl,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return GradientHeader(
      bgAsset: 'assets/images/tools_bg.jpg',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PLANT DATABASE',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.6),
                  letterSpacing: 0.8,
                )),
            const SizedBox(height: 4),
            Text('Sri Lanka Plants',
                style: GoogleFonts.nunito(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                )),
            const SizedBox(height: 14),
            // Search bar
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
                child: Row(children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(AppIcons.search, color: Colors.white70, size: 18),
                  ),
                  Expanded(
                    child: TextField(
                  controller: searchCtrl,
                  onChanged: onSearch,
                  style: GoogleFonts.inter(
                      fontSize: 14, color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search plants...',
                    hintStyle: GoogleFonts.inter(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                )),
              ]),
            ),
            const SizedBox(height: 14),
            // Filter chips
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 7),
                itemBuilder: (_, i) {
                  final f = filters[i];
                  final active = f.$1 == activeFilter;
                  return GestureDetector(
                    onTap: () => onFilter(f.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: active ? 0 : 0.2)),
                      ),
                  child: Text(f.$2,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? AppTheme.g800
                                : Colors.white.withValues(alpha: 0.8),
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
