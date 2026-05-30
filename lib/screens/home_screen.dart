import 'package:flutter/material.dart';

import '../database/session_manager.dart';
import '../database/supabase_service.dart';
import '../models/court_model.dart';
import '../theme/app_colors.dart';
import '../widgets/court_card.dart';
import '../widgets/court_line_accent.dart';
import '../widgets/empty_state.dart';
import '../widgets/shimmer_card.dart';
import 'admin/admin_dashboard_screen.dart';
import 'auth/login_screen.dart';
import 'auth/register_screen.dart';
import 'user/user_dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Court> _courts = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    final session = SessionManager();
    if (session.isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final route = MaterialPageRoute<void>(
          builder: (_) => session.isAdmin
              ? AdminDashboardScreen(admin: session.currentAdmin!)
              : UserDashboardScreen(user: session.currentUser!),
        );
        Navigator.pushAndRemoveUntil(context, route, (_) => false);
      });
      return;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final courts = await SupabaseService.instance.getCourts();
      if (!mounted) return;
      setState(() {
        _courts = courts;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Court> get _filtered {
    if (_search.trim().isEmpty) return _courts;
    final q = _search.trim().toLowerCase();
    return _courts
        .where((c) =>
            c.courtName.toLowerCase().contains(q) ||
            c.courtType.toLowerCase().contains(q) ||
            c.facilities.toLowerCase().contains(q))
        .toList();
  }

  void _promptLogin() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.shuttleWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.courtLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Log in to book', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Booking a court requires an account. Sign in or create a new one.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.courtShadow),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.courtGreen,
                      foregroundColor: AppColors.shuttleWhite,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                        side: BorderSide(color: AppColors.lineLime, width: 2),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                    },
                    child: const Text('Log In'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.courtGreen,
                      side: const BorderSide(color: AppColors.courtGreen, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
                    },
                    child: const Text('Register'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.shuttleWhite,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.courtGreen,
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header()),
              SliverToBoxAdapter(child: _hero()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                sliver: SliverToBoxAdapter(child: _searchBar()),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                sliver: _body(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.courtGreen,
              borderRadius: BorderRadius.circular(12),
              border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 2)),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.sports_tennis, color: AppColors.shuttleWhite, size: 22),
          ),
          const SizedBox(width: 10),
          Text(
            'QuikSport',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 22),
          ),
          const Spacer(),
          TextButton(
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: const Text('Log In', style: TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 4),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.courtGreen,
              side: const BorderSide(color: AppColors.courtGreen, width: 1.5),
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
            ),
            child: const Text('Register'),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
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
                    'BADMINTON · QUIKSPORT',
                    style: TextStyle(
                      color: AppColors.courtGreen,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      fontFamily: 'Outfit',
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Book your court.\nPlay your game.',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: AppColors.shuttleWhite,
                        fontSize: 26,
                        height: 1.15,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Reserve a court in seconds. Hosting an event? Book multiple courts in one go.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.shuttleWhite.withValues(alpha: 0.85),
                      ),
                ),
              ],
            ),
          ),
          const CourtLineAccent(offset: Offset(-8, 18), length: 160, color: AppColors.lineLime),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return TextField(
      onChanged: (v) => setState(() => _search = v),
      decoration: InputDecoration(
        hintText: 'Search courts, types, or facilities',
        prefixIcon: const Icon(Icons.search, color: AppColors.courtShadow, size: 20),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 8),
          child: ShimmerList(count: 4),
        ),
      );
    }
    final list = _filtered;
    if (list.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 20),
          child: EmptyState(
            icon: Icons.sports_tennis,
            title: 'No courts found',
            message: _search.isEmpty
                ? 'No courts available right now. Check back soon.'
                : 'Try a different search term.',
          ),
        ),
      );
    }
    return SliverList.separated(
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => CourtCard(
        court: list[i],
        onTap: _promptLogin,
      ),
    );
  }
}
