import 'package:flutter/material.dart';

import '../../database/session_manager.dart';
import '../../database/supabase_service.dart';
import '../../models/court_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/court_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/shimmer_card.dart';
import '../home_screen.dart';
import 'book_court_screen.dart';
import 'book_event_screen.dart';
import 'my_bookings_screen.dart';
import 'profile_screen.dart';

class UserDashboardScreen extends StatefulWidget {
  final User user;
  final int initialTab;

  const UserDashboardScreen({
    super.key,
    required this.user,
    this.initialTab = 0,
  });

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  late int _tab;
  late User _user;

  final GlobalKey<MyBookingsScreenState> _bookingsKey = GlobalKey<MyBookingsScreenState>();

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _tab = widget.initialTab;
  }

  void _updateUser(User u) {
    SessionManager().setUser(u);
    setState(() => _user = u);
  }

  void _logout() {
    SessionManager().clear();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }

  void _switchTo(int index) {
    setState(() => _tab = index);
    if (index == 1) _bookingsKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _HomeTab(user: _user, onJumpToBookings: () => _switchTo(1)),
      MyBookingsScreen(key: _bookingsKey, user: _user),
      ProfileScreen(user: _user, onUserUpdated: _updateUser, onLogout: _logout),
    ];
    return Scaffold(
      backgroundColor: AppColors.shuttleWhite,
      body: SafeArea(bottom: false, child: pages[_tab]),
      bottomNavigationBar: _AnimatedBottomNav(
        currentIndex: _tab,
        onChanged: _switchTo,
      ),
    );
  }
}

class _AnimatedBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onChanged;

  const _AnimatedBottomNav({required this.currentIndex, required this.onChanged});

  static const _items = [
    (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.event_note_outlined, activeIcon: Icons.event_note_rounded, label: 'Bookings'),
    (icon: Icons.person_outline, activeIcon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.courtLine.withValues(alpha: 0.6))),
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -2),
            blurRadius: 12,
            color: Colors.black.withValues(alpha: 0.04),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / _items.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  top: 0,
                  left: itemWidth * currentIndex + (itemWidth - 32) / 2,
                  child: Container(
                    width: 32,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.lineLimeBright,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < _items.length; i++)
                      Expanded(
                        child: InkWell(
                          onTap: () => onChanged(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  i == currentIndex ? _items[i].activeIcon : _items[i].icon,
                                  color: i == currentIndex
                                      ? AppColors.courtGreen
                                      : AppColors.courtShadow,
                                  size: 24,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _items[i].label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: i == currentIndex ? FontWeight.w600 : FontWeight.w500,
                                    color: i == currentIndex
                                        ? AppColors.courtGreen
                                        : AppColors.courtShadow,
                                    fontFamily: 'Outfit',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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

class _HomeTab extends StatefulWidget {
  final User user;
  final VoidCallback onJumpToBookings;

  const _HomeTab({required this.user, required this.onJumpToBookings});

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  List<Court> _courts = [];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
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

  void _openBookCourt({Court? court}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookCourtScreen(user: widget.user, court: court),
      ),
    ).then((result) {
      if (result == true) widget.onJumpToBookings();
    });
  }

  void _openBookEvent() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BookEventScreen(user: widget.user)),
    ).then((result) {
      if (result == true) widget.onJumpToBookings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.courtGreen,
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _greeting()),
          SliverToBoxAdapter(child: _ctaRow()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Browse courts',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            sliver: SliverToBoxAdapter(child: _searchBar()),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            sliver: _list(),
          ),
        ],
      ),
    );
  }

  Widget _greeting() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, ${widget.user.fullName.split(' ').first} 👋',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ready to hit the court?',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.courtShadow),
                    ),
                  ],
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.courtGreen,
                  borderRadius: BorderRadius.circular(12),
                  border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 2)),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.sports_tennis, color: AppColors.shuttleWhite, size: 22),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ctaRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: PrimaryButton(
              label: 'Book Court',
              icon: Icons.sports_tennis,
              onPressed: () => _openBookCourt(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PrimaryButton(
              label: 'Book Event',
              icon: Icons.celebration_outlined,
              variant: PrimaryButtonVariant.amber,
              onPressed: _openBookEvent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return TextField(
      onChanged: (v) => setState(() => _search = v),
      decoration: const InputDecoration(
        hintText: 'Search courts',
        prefixIcon: Icon(Icons.search, color: AppColors.courtShadow, size: 20),
      ),
    );
  }

  Widget _list() {
    if (_loading) {
      return const SliverToBoxAdapter(child: ShimmerList(count: 4));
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
                ? 'No courts available right now.'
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
        onTap: () => _openBookCourt(court: list[i]),
      ),
    );
  }
}
