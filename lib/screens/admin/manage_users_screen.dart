import 'package:flutter/material.dart';

import '../../database/supabase_service.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_card.dart';
import '../../widgets/status_badge.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  List<User> _users = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await SupabaseService.instance.getAllUsers();
      if (!mounted) return;
      setState(() {
        _users = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<User> get _filtered {
    if (_query.trim().isEmpty) return _users;
    final q = _query.toLowerCase();
    return _users
        .where((u) =>
            u.fullName.toLowerCase().contains(q) ||
            u.username.toLowerCase().contains(q) ||
            u.email.toLowerCase().contains(q) ||
            u.phone.toLowerCase().contains(q))
        .toList();
  }

  void _viewUser(User u) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.shuttleWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(color: AppColors.courtLine, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text(u.fullName, style: Theme.of(context).textTheme.titleLarge)),
                StatusBadge(
                  label: u.role.toUpperCase(),
                  status: u.role == 'admin' ? BadgeStatus.active : BadgeStatus.upcoming,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _detailRow(Icons.email_outlined, 'Email', u.email),
            _detailRow(Icons.phone_outlined, 'Phone', u.phone),
            _detailRow(Icons.alternate_email, 'Username', u.username),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.courtGreen, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Users')),
      body: RefreshIndicator(
        color: AppColors.courtGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search by name, email, phone, or username',
                prefixIcon: Icon(Icons.search, color: AppColors.courtShadow, size: 20),
              ),
            ),
            const SizedBox(height: 14),
            if (_loading)
              const ShimmerList(count: 5)
            else if (_filtered.isEmpty)
              const EmptyState(
                icon: Icons.group_outlined,
                title: 'No users found',
                message: 'Try a different search term.',
              )
            else
              for (final u in _filtered) ...[
                InkWell(
                  onTap: () => _viewUser(u),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.courtLine),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.courtGreen,
                            borderRadius: BorderRadius.circular(12),
                            border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 2)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            u.fullName.isEmpty ? '?' : u.fullName.trim()[0].toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.shuttleWhite,
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.fullName, style: Theme.of(context).textTheme.titleMedium),
                              Text('@${u.username} · ${u.email}',
                                  style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: u.role.toUpperCase(),
                          status: u.role == 'admin' ? BadgeStatus.active : BadgeStatus.upcoming,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}
