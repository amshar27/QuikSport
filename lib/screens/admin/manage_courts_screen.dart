import 'package:flutter/material.dart';

import '../../database/supabase_service.dart';
import '../../models/court_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/shimmer_card.dart';

class ManageCourtsScreen extends StatefulWidget {
  const ManageCourtsScreen({super.key});

  @override
  State<ManageCourtsScreen> createState() => _ManageCourtsScreenState();
}

class _ManageCourtsScreenState extends State<ManageCourtsScreen> {
  List<Court> _courts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await SupabaseService.instance.getCourts();
      if (!mounted) return;
      setState(() {
        _courts = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openForm({Court? existing}) async {
    final saved = await showModalBottomSheet<Court>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.shuttleWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CourtForm(existing: existing),
    );
    if (saved != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.courtGreen,
          content: Text(existing == null ? 'Court added.' : 'Court updated.'),
        ),
      );
      _load();
    }
  }

  Future<void> _delete(Court c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete court?'),
        content: Text('“${c.courtName}” will be permanently removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await SupabaseService.instance.deleteCourt(c.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: AppColors.courtGreen, content: Text('Court deleted.')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Delete failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Courts')),
      body: RefreshIndicator(
        color: AppColors.courtGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
          children: [
            if (_loading)
              const ShimmerList(count: 4)
            else if (_courts.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: EmptyState(
                  icon: Icons.sports_tennis,
                  title: 'No courts yet',
                  message: 'Tap + to add your first court.',
                ),
              )
            else
              for (final c in _courts) ...[
                _CourtAdminCard(
                  court: c,
                  onEdit: () => _openForm(existing: c),
                  onDelete: () => _delete(c),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.shuttleAmber,
        foregroundColor: AppColors.courtInk,
        icon: const Icon(Icons.add),
        label: const Text('Add Court'),
        onPressed: () => _openForm(),
      ),
    );
  }
}

class _CourtAdminCard extends StatelessWidget {
  final Court court;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CourtAdminCard({required this.court, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.courtGreen,
              borderRadius: BorderRadius.circular(12),
              border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 2)),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.sports_tennis, color: AppColors.shuttleWhite, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(court.courtName, style: Theme.of(context).textTheme.titleMedium),
                Text(court.courtType, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _Chip(label: 'RM ${court.pricePerHour.toStringAsFixed(2)}/hr', icon: Icons.payments_outlined),
                    _Chip(label: '${court.capacity} players', icon: Icons.group_outlined),
                  ],
                ),
                if (court.facilities.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(court.facilities, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          Column(
            children: [
              IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), color: AppColors.courtGreen),
              IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline), color: AppColors.error),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _Chip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: AppColors.courtChalk, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.courtGreen),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11.5, fontFamily: 'Inter', fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _CourtForm extends StatefulWidget {
  final Court? existing;

  const _CourtForm({this.existing});

  @override
  State<_CourtForm> createState() => _CourtFormState();
}

class _CourtFormState extends State<_CourtForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _type;
  late TextEditingController _price;
  late TextEditingController _capacity;
  late TextEditingController _facilities;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.courtName ?? '');
    _type = TextEditingController(text: widget.existing?.courtType ?? 'Indoor');
    _price = TextEditingController(text: widget.existing?.pricePerHour.toStringAsFixed(2) ?? '');
    _capacity = TextEditingController(text: (widget.existing?.capacity ?? 4).toString());
    _facilities = TextEditingController(text: widget.existing?.facilities ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _type.dispose();
    _price.dispose();
    _capacity.dispose();
    _facilities.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _name.text.trim().isNotEmpty &&
      _type.text.trim().isNotEmpty &&
      double.tryParse(_price.text.trim()) != null &&
      int.tryParse(_capacity.text.trim()) != null &&
      !_busy;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final price = double.parse(_price.text.trim());
      final capacity = int.parse(_capacity.text.trim());
      final court = Court(
        id: widget.existing?.id,
        courtName: _name.text.trim(),
        courtType: _type.text.trim(),
        pricePerHour: price,
        capacity: capacity,
        facilities: _facilities.text.trim(),
      );
      final saved = widget.existing == null
          ? await SupabaseService.instance.createCourt(court)
          : await SupabaseService.instance.updateCourt(court);
      if (!mounted) return;
      Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Save failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                decoration: BoxDecoration(color: AppColors.courtLine, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text(widget.existing == null ? 'Add Court' : 'Edit Court', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Court Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _type,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Type (Indoor / Outdoor)'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Price per Hour (RM)'),
              validator: (v) {
                final parsed = double.tryParse(v?.trim() ?? '');
                if (parsed == null) return 'Enter a valid number';
                if (parsed <= 0) return 'Price must be greater than 0';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Capacity'),
              validator: (v) {
                final parsed = int.tryParse(v?.trim() ?? '');
                if (parsed == null) return 'Enter a valid number';
                if (parsed <= 0) return 'Capacity must be greater than 0';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _facilities,
              decoration: const InputDecoration(labelText: 'Facilities (optional)'),
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: SecondaryButton(label: 'Cancel', onPressed: () => Navigator.pop(context))),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: widget.existing == null ? 'Add' : 'Save',
                    loading: _busy,
                    onPressed: _canSubmit ? _save : null,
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
