import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../models/models.dart';
import 'splash_screen.dart';
import '../widgets/shared_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: Column(
        children: [
          const _ProfileHeader(),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      // ── Personal Info ──────────────────────────
                      _SettingsGroup(
                        title: 'Personal Information',
                        items: [
                          _SettingItem(
                            icon: Icons.person_outline,
                            label: 'Name',
                            valueBuilder: (context) => Consumer<AppState>(
                              builder: (_, state, __) => Text(
                                state.userName,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.mid,
                                ),
                              ),
                            ),
                          ),
                          _SettingItem(
                            icon: AppIcons.location,
                            label: 'Garden Location',
                            valueBuilder: (context) => Consumer<AppState>(
                              builder: (_, state, __) => Text(
                                state.userLocation,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.mid,
                                ),
                              ),
                            ),
                          ),
                          _SettingItem(
                            icon: Icons.wb_sunny_outlined,
                            label: 'Climate Zone',
                            valueBuilder: (context) => Consumer<AppState>(
                              builder: (_, state, __) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.g100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${state.userZone.substring(0,1).toUpperCase()}${state.userZone.substring(1)} Zone',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.g700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _SettingItem(
                            icon: AppIcons.plants,
                            label: 'Preferred Plants',
                            valueBuilder: (context) => Consumer<AppState>(
                              builder: (_, state, __) {
                                final count = state.myGarden.length;
                                return Text(
                                  count == 0 ? 'None added' : '$count in garden',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: count == 0 ? AppTheme.muted : AppTheme.g500,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      // ── Garden Settings ────────────────────────
                      _SettingsGroup(
                        title: 'Garden Settings',
                        items: [
                          _SettingItem(
                            icon: AppIcons.connect,
                            label: 'IoT Connection',
                            valueBuilder: (_) => const _Toggle(true),
                          ),
                          _SettingItem(
                            icon: AppIcons.settings,
                            label: 'Sync Sensor Data',
                            valueBuilder: (_) => Text(
                              'Every 10 mins',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.g500,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      // ── Notifications ──────────────────────────
                      _SettingsGroup(
                        title: 'Notification Settings',
                        items: [
                          _SettingItem(
                            icon: AppIcons.moisture,
                            label: 'Moisture Alerts',
                            valueBuilder: (_) => const _Toggle(true),
                          ),
                          _SettingItem(
                            icon: AppIcons.temperature,
                            label: 'Temperature Alerts',
                            valueBuilder: (_) => const _Toggle(true),
                          ),
                          _SettingItem(
                            icon: Icons.coronavirus_outlined,
                            label: 'Disease Alerts',
                            valueBuilder: (_) => const _Toggle(true),
                          ),
                          _SettingItem(
                            icon: AppIcons.ml,
                            label: 'ML Health Reports',
                            valueBuilder: (_) => const _Toggle(true),
                          ),
                          _SettingItem(
                            icon: AppIcons.info,
                            label: 'Weather Forecasts',
                            valueBuilder: (_) => const _Toggle(false),
                          ),
                        ],
                      ),
                      // ── About ──────────────────────────────────
                      _SettingsGroup(
                        title: 'About',
                        items: [
                          const _SettingItem(
                              icon: AppIcons.info,
                              label: 'How to Use BloomBoost'),
                          const _SettingItem(
                              icon: AppIcons.plants,
                              label: 'Sri Lanka Plant Database'),
                          const _SettingItem(
                              icon: AppIcons.ml, label: 'ML Model Information'),
                          const _SettingItem(
                              icon: AppIcons.settings,
                              label: 'Support & Feedback'),
                          _SettingItem(
                            icon: AppIcons.check,
                            label: 'App Version',
                            valueBuilder: (_) => Text(
                              'v1.0.0',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppTheme.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const _LogoutButton(),
                      const SizedBox(height: 24),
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

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return GradientHeader(
      bgAsset: 'assets/images/garden_bg.png',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Consumer<AppState>(
          builder: (_, state, __) {
            final healthy = state.myGarden
                .where((g) => g.lastPrediction?.status == HealthStatus.healthy)
                .length;

            return Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                      width: 3,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      state.userName.isNotEmpty
                          ? state.userName.substring(0, 1).toUpperCase()
                          : 'G',
                      style: GoogleFonts.nunito(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  state.userName,
                  style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${state.userLocation} - ${state.userZone.toUpperCase()} Zone',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ProfileStat('${state.myGarden.length}', 'Plants'),
                    _Divider(),
                    _ProfileStat('$healthy', 'Healthy'),
                    _Divider(),
                    _ProfileStat('${state.alerts.length}', 'Alerts'),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _IotConnectionCard extends StatefulWidget {
  const _IotConnectionCard();

  @override
  State<_IotConnectionCard> createState() => _IotConnectionCardState();
}

class _IotConnectionCardState extends State<_IotConnectionCard> {
  bool _connected = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4, bottom: 18),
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
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(
              _connected ? AppIcons.connect : AppIcons.disconnect,
              color: _connected ? AppTheme.g500 : AppTheme.red,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'IoT Connection',
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.g900,
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text(
            _connected
                ? 'Device is connected and sending live sensor data.'
                : 'Device is disconnected. Reconnect to resume live updates.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppTheme.mid,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusPill(
                _connected ? 'Connected' : 'Disconnected',
                _connected ? AppTheme.g500 : AppTheme.red,
              ),
              AppButton(
                label: _connected ? 'Disconnect' : 'Connect',
                color: _connected ? AppTheme.red : AppTheme.g700,
                onTap: () => setState(() => _connected = !_connected),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String value, label;
  const _ProfileStat(this.value, this.label);

  @override
  Widget build(BuildContext context) => Column(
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
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.7),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ],
      );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Container(
        height: 30,
        width: 1,
        margin: const EdgeInsets.symmetric(horizontal: 28),
        color: Colors.white.withValues(alpha: 0.25),
      );
}

class _SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> items;
  const _SettingsGroup({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Text(
          title.toUpperCase(),
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppTheme.muted,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(
            children: items.asMap().entries.map((e) {
              final isLast = e.key == items.length - 1;
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: isLast
                        ? BorderSide.none
                        : const BorderSide(color: AppTheme.faint),
                  ),
                ),
                child: e.value,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _SettingItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? Function(BuildContext context)? valueBuilder;

  const _SettingItem({
    required this.icon,
    required this.label,
    this.valueBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.g50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(icon, size: 18, color: AppTheme.g700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
          ),
          if (valueBuilder != null) valueBuilder!(context) ?? const SizedBox() else const SizedBox(),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusPill(this.label, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      );
}

class _Toggle extends StatefulWidget {
  final bool initial;
  const _Toggle(this.initial);

  @override
  State<_Toggle> createState() => _ToggleState();
}

class _ToggleState extends State<_Toggle> {
  late bool _on;

  @override
  void initState() {
    super.initState();
    _on = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _on = !_on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 42,
        height: 24,
        decoration: BoxDecoration(
          color: _on ? AppTheme.g500 : AppTheme.faint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: _on ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          context.read<AppState>().logout();
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              pageBuilder: (_, __, ___) => const SplashScreen(),
              transitionsBuilder: (_, a, __, child) =>
                  FadeTransition(opacity: a, child: child),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFfff5f5),
          foregroundColor: AppTheme.red,
          side: const BorderSide(color: Color(0xFFfecaca), width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
        child: Text(
          'Sign Out',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
