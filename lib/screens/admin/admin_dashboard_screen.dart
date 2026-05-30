import 'package:flutter/material.dart';

import '../../database/session_manager.dart';
import '../../models/admin_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/court_line_accent.dart';
import '../../widgets/secondary_button.dart';
import '../home_screen.dart';
import 'manage_addons_screen.dart';
import 'manage_bookings_screen.dart';
import 'manage_courts_screen.dart';
import 'manage_promotions_screen.dart';
import 'manage_users_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  final Admin admin;

  const AdminDashboardScreen({super.key, required this.admin});

  void _logout(BuildContext context) {
    SessionManager().clear();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will be signed out of the admin dashboard.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) _logout(context);
  }

  @override
  Widget build(BuildContext context) {
    final tiles = <_TileSpec>[
      _TileSpec(
        icon: Icons.sports_tennis,
        label: 'Manage Courts',
        subtitle: 'Add or edit courts',
        builder: (_) => const ManageCourtsScreen(),
      ),
      _TileSpec(
        icon: Icons.event_note_outlined,
        label: 'Manage Bookings',
        subtitle: 'Review and cancel',
        builder: (_) => const ManageBookingsScreen(),
      ),
      _TileSpec(
        icon: Icons.group_outlined,
        label: 'Manage Users',
        subtitle: 'Search and view',
        builder: (_) => const ManageUsersScreen(),
      ),
      _TileSpec(
        icon: Icons.extension_outlined,
        label: 'Manage Add-ons',
        subtitle: 'Booking extras',
        builder: (_) => const ManageAddonsScreen(),
      ),
      _TileSpec(
        icon: Icons.local_offer_outlined,
        label: 'Manage Promotions',
        subtitle: 'Discount codes',
        builder: (_) => const ManagePromotionsScreen(),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.shuttleWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _hero(context),
              const SizedBox(height: 24),
              Text('Management', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tiles.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.05,
                ),
                itemBuilder: (_, i) => _ManageTile(spec: tiles[i]),
              ),
              const SizedBox(height: 24),
              SecondaryButton(
                label: 'Log Out',
                icon: Icons.logout_rounded,
                onPressed: () => _confirmLogout(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.courtGreen, AppColors.courtGreenDark],
            ),
            borderRadius: BorderRadius.circular(16),
            border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lineLime,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'ADMIN CONSOLE',
                  style: TextStyle(
                    color: AppColors.courtGreen,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    fontFamily: 'Outfit',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Welcome, ${admin.fullName.split(' ').first}',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.shuttleWhite, fontSize: 24),
              ),
              const SizedBox(height: 4),
              Text(
                'Manage QuikSport courts, bookings, users, add-ons, and promotions.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.shuttleWhite.withValues(alpha: 0.85)),
              ),
            ],
          ),
        ),
        const CourtLineAccent(offset: Offset(-8, 18), length: 160, color: AppColors.lineLime),
      ],
    );
  }
}

class _TileSpec {
  final IconData icon;
  final String label;
  final String subtitle;
  final WidgetBuilder builder;

  _TileSpec({required this.icon, required this.label, required this.subtitle, required this.builder});
}

class _ManageTile extends StatefulWidget {
  final _TileSpec spec;

  const _ManageTile({required this.spec});

  @override
  State<_ManageTile> createState() => _ManageTileState();
}

class _ManageTileState extends State<_ManageTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: widget.spec.builder),
      ),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.courtLine),
            boxShadow: [
              BoxShadow(
                offset: Offset(0, _pressed ? 2 : 4),
                blurRadius: _pressed ? 6 : 12,
                color: Colors.black.withValues(alpha: 0.06),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.courtGreen,
                  borderRadius: BorderRadius.circular(12),
                  border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 2)),
                ),
                alignment: Alignment.center,
                child: Icon(widget.spec.icon, color: AppColors.shuttleWhite, size: 22),
              ),
              const Spacer(),
              Text(widget.spec.label, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(widget.spec.subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
