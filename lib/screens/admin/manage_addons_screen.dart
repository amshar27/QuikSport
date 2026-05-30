import 'package:flutter/material.dart';

import '../../database/supabase_service.dart';
import '../../models/addon_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/shimmer_card.dart';

class ManageAddonsScreen extends StatefulWidget {
  const ManageAddonsScreen({super.key});

  @override
  State<ManageAddonsScreen> createState() => _ManageAddonsScreenState();
}

class _ManageAddonsScreenState extends State<ManageAddonsScreen> {
  List<Addon> _addons = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await SupabaseService.instance.getAddons();
      if (!mounted) return;
      setState(() {
        _addons = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openForm({Addon? existing}) async {
    final saved = await showModalBottomSheet<Addon>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.shuttleWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddonForm(existing: existing),
    );
    if (saved != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.courtGreen,
          content: Text(existing == null ? 'Add-on created.' : 'Add-on updated.'),
        ),
      );
      _load();
    }
  }

  Future<void> _delete(Addon a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete add-on?'),
        content: Text('“${a.addonName}” will be permanently removed.'),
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
      await SupabaseService.instance.deleteAddon(a.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: AppColors.courtGreen, content: Text('Add-on deleted.')),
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
      appBar: AppBar(title: const Text('Manage Add-ons')),
      body: RefreshIndicator(
        color: AppColors.courtGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
          children: [
            if (_loading)
              const ShimmerList(count: 4)
            else if (_addons.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: EmptyState(
                  icon: Icons.extension_outlined,
                  title: 'No add-ons yet',
                  message: 'Tap + to create one.',
                  action: SizedBox(
                    width: 200,
                    child: PrimaryButton(
                      label: 'Add Add-on',
                      icon: Icons.add,
                      onPressed: () => _openForm(),
                    ),
                  ),
                ),
              )
            else
              for (final a in _addons) ...[
                Container(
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
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.shuttleAmber,
                          borderRadius: BorderRadius.circular(12),
                          border: const Border(bottom: BorderSide(color: AppColors.shuttleAmberDark, width: 2)),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.extension_rounded, color: AppColors.courtInk, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.addonName, style: Theme.of(context).textTheme.titleMedium),
                            if (a.description.isNotEmpty)
                              Text(a.description, style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 4),
                            Text(
                              'RM ${a.price.toStringAsFixed(2)}',
                              style: const TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          IconButton(onPressed: () => _openForm(existing: a), icon: const Icon(Icons.edit_outlined), color: AppColors.courtGreen),
                          IconButton(onPressed: () => _delete(a), icon: const Icon(Icons.delete_outline), color: AppColors.error),
                        ],
                      ),
                    ],
                  ),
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
        label: const Text('Add Add-on'),
        onPressed: () => _openForm(),
      ),
    );
  }
}

class _AddonForm extends StatefulWidget {
  final Addon? existing;

  const _AddonForm({this.existing});

  @override
  State<_AddonForm> createState() => _AddonFormState();
}

class _AddonFormState extends State<_AddonForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _description;
  late TextEditingController _price;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.addonName ?? '');
    _description = TextEditingController(text: widget.existing?.description ?? '');
    _price = TextEditingController(text: widget.existing?.price.toStringAsFixed(2) ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _name.text.trim().isNotEmpty &&
      double.tryParse(_price.text.trim()) != null &&
      double.parse(_price.text.trim()) >= 0 &&
      !_busy;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final addon = Addon(
        id: widget.existing?.id,
        addonName: _name.text.trim(),
        description: _description.text.trim(),
        price: double.parse(_price.text.trim()),
      );
      final saved = widget.existing == null
          ? await SupabaseService.instance.createAddon(addon)
          : await SupabaseService.instance.updateAddon(addon);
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
            Text(widget.existing == null ? 'Add Add-on' : 'Edit Add-on', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Add-on Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              minLines: 1, maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description (optional)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Price (RM)'),
              validator: (v) {
                final parsed = double.tryParse(v?.trim() ?? '');
                if (parsed == null) return 'Enter a valid number';
                if (parsed < 0) return 'Price cannot be negative';
                return null;
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: SecondaryButton(label: 'Cancel', onPressed: () => Navigator.pop(context))),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: widget.existing == null ? 'Create' : 'Save',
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
