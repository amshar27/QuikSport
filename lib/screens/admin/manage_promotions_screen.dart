import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../database/supabase_service.dart';
import '../../models/promotion_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/shimmer_card.dart';
import '../../widgets/status_badge.dart';

class ManagePromotionsScreen extends StatefulWidget {
  const ManagePromotionsScreen({super.key});

  @override
  State<ManagePromotionsScreen> createState() => _ManagePromotionsScreenState();
}

class _ManagePromotionsScreenState extends State<ManagePromotionsScreen> {
  List<Promotion> _promotions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await SupabaseService.instance.getPromotions();
      if (!mounted) return;
      setState(() {
        _promotions = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openForm({Promotion? existing}) async {
    final saved = await showModalBottomSheet<Promotion>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.shuttleWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _PromotionForm(existing: existing),
    );
    if (saved != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.courtGreen,
          content: Text(existing == null ? 'Promotion created.' : 'Promotion updated.'),
        ),
      );
      _load();
    }
  }

  Future<void> _delete(Promotion p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete promotion?'),
        content: Text('“${p.promoName}” will be permanently removed.'),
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
      await SupabaseService.instance.deletePromotion(p.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: AppColors.courtGreen, content: Text('Promotion deleted.')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Delete failed: $e')),
      );
    }
  }

  StatusBadge _statusBadge(PromotionStatus s) => StatusBadge(
        label: switch (s) {
          PromotionStatus.active => 'Active',
          PromotionStatus.upcoming => 'Upcoming',
          PromotionStatus.expired => 'Expired',
        },
        status: switch (s) {
          PromotionStatus.active => BadgeStatus.active,
          PromotionStatus.upcoming => BadgeStatus.upcoming,
          PromotionStatus.expired => BadgeStatus.expired,
        },
      );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Promotions')),
      body: RefreshIndicator(
        color: AppColors.courtGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
          children: [
            if (_loading)
              const ShimmerList(count: 4)
            else if (_promotions.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: EmptyState(
                  icon: Icons.local_offer_outlined,
                  title: 'No promotions yet',
                  message: 'Tap + to create your first discount code.',
                  action: SizedBox(
                    width: 220,
                    child: PrimaryButton(
                      label: 'Create Promotion',
                      icon: Icons.add,
                      onPressed: () => _openForm(),
                    ),
                  ),
                ),
              )
            else
              for (final p in _promotions) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.courtLine),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(p.promoName, style: Theme.of(context).textTheme.titleMedium)),
                          _statusBadge(p.statusFor(now)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.courtChalk,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              p.promoCode,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: AppColors.courtGreen,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('• ${p.formattedValue} off', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${DateFormat('d MMM yyyy').format(p.startDate)} — ${DateFormat('d MMM yyyy').format(p.endDate)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (p.conditions != null && p.conditions!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(p.conditions!, style: Theme.of(context).textTheme.bodySmall),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _openForm(existing: p),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.courtGreen,
                              side: const BorderSide(color: AppColors.courtGreen, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () => _delete(p),
                            icon: const Icon(Icons.delete_outline, size: 16),
                            label: const Text('Delete'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error, width: 1.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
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
        label: const Text('Create Promotion'),
        onPressed: () => _openForm(),
      ),
    );
  }
}

class _PromotionForm extends StatefulWidget {
  final Promotion? existing;

  const _PromotionForm({this.existing});

  @override
  State<_PromotionForm> createState() => _PromotionFormState();
}

class _PromotionFormState extends State<_PromotionForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _code;
  late TextEditingController _value;
  late TextEditingController _conditions;
  late DiscountType _type;
  late DateTime _start;
  late DateTime _end;
  String? _codeError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.promoName ?? '');
    _code = TextEditingController(text: widget.existing?.promoCode ?? '');
    _value = TextEditingController(text: widget.existing?.discountValue.toString() ?? '');
    _conditions = TextEditingController(text: widget.existing?.conditions ?? '');
    _type = widget.existing?.discountType ?? DiscountType.percentage;
    final now = DateTime.now();
    _start = widget.existing?.startDate ?? DateTime(now.year, now.month, now.day);
    _end = widget.existing?.endDate ?? _start.add(const Duration(days: 14));
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _value.dispose();
    _conditions.dispose();
    super.dispose();
  }

  bool get _datesValid => !_end.isBefore(_start);

  bool get _canSubmit {
    final v = double.tryParse(_value.text.trim());
    return _name.text.trim().isNotEmpty &&
        _code.text.trim().isNotEmpty &&
        v != null && v > 0 &&
        _datesValid &&
        !_busy;
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
          if (_end.isBefore(_start)) _end = _start;
        } else {
          _end = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final code = _code.text.trim().toUpperCase();
    setState(() {
      _busy = true;
      _codeError = null;
    });
    try {
      final exists = await SupabaseService.instance.promoCodeExists(code, excludeId: widget.existing?.id);
      if (exists) {
        setState(() => _codeError = 'This promo code already exists.');
        return;
      }
      final promo = Promotion(
        id: widget.existing?.id,
        promoName: _name.text.trim(),
        promoCode: code,
        discountType: _type,
        discountValue: double.parse(_value.text.trim()),
        startDate: _start,
        endDate: _end,
        conditions: _conditions.text.trim().isEmpty ? null : _conditions.text.trim(),
      );
      final saved = widget.existing == null
          ? await SupabaseService.instance.createPromotion(promo)
          : await SupabaseService.instance.updatePromotion(promo);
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
        child: SingleChildScrollView(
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
              Text(widget.existing == null ? 'Create Promotion' : 'Edit Promotion', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Promotion Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _code,
                onChanged: (v) {
                  setState(() => _codeError = null);
                },
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Promo Code',
                  errorText: _codeError,
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              SegmentedButton<DiscountType>(
                segments: const [
                  ButtonSegment(value: DiscountType.percentage, label: Text('Percentage (%)'), icon: Icon(Icons.percent)),
                  ButtonSegment(value: DiscountType.fixed, label: Text('Fixed (RM)'), icon: Icon(Icons.attach_money)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) return AppColors.courtGreen;
                    return AppColors.courtChalk;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) return AppColors.shuttleWhite;
                    return AppColors.courtInk;
                  }),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _value,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: _type == DiscountType.percentage ? 'Discount Value (%)' : 'Discount Value (RM)',
                ),
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null) return 'Enter a valid number';
                  if (parsed <= 0) return 'Must be greater than 0';
                  if (_type == DiscountType.percentage && parsed > 100) return 'Cannot exceed 100%';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _dateField('Start Date', _start, () => _pickDate(isStart: true))),
                  const SizedBox(width: 12),
                  Expanded(child: _dateField('End Date', _end, () => _pickDate(isStart: false))),
                ],
              ),
              if (!_datesValid) ...[
                const SizedBox(height: 6),
                const Text('End date must be on or after start date.', style: TextStyle(color: AppColors.error, fontSize: 12)),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _conditions,
                decoration: const InputDecoration(labelText: 'Conditions (optional)'),
                minLines: 1, maxLines: 3,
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
      ),
    );
  }

  Widget _dateField(String label, DateTime value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: AppColors.courtChalk, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.event_outlined, size: 16, color: AppColors.courtGreen),
                const SizedBox(width: 6),
                Text(DateFormat('d MMM yyyy').format(value), style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
