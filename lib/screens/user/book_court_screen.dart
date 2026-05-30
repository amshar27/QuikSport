import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../database/supabase_service.dart';
import '../../models/addon_model.dart';
import '../../models/booking_model.dart';
import '../../models/court_model.dart';
import '../../models/promotion_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import 'booking_confirmation_screen.dart';

class BookCourtScreen extends StatefulWidget {
  final User user;
  final Court? court;

  const BookCourtScreen({super.key, required this.user, this.court});

  @override
  State<BookCourtScreen> createState() => _BookCourtScreenState();
}

class _BookCourtScreenState extends State<BookCourtScreen> {
  bool _loading = true;
  bool _submitting = false;

  List<Court> _courts = [];
  List<Addon> _addons = [];
  Court? _selectedCourt;
  Set<int> _unavailableCourtIds = {};

  DateTime? _date;
  TimeOfDay _start = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 20, minute: 0);

  final Set<int> _selectedAddons = {};

  final _promoController = TextEditingController();
  Promotion? _appliedPromo;
  String? _promoMessage;
  bool _promoError = false;
  bool _checkingPromo = false;

  @override
  void initState() {
    super.initState();
    _date = DateTime.now().add(const Duration(days: 1));
    _selectedCourt = widget.court;
    _load();
  }

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final courts = await SupabaseService.instance.getCourts();
      final addons = await SupabaseService.instance.getAddons();
      _selectedCourt ??= courts.isNotEmpty ? courts.first : null;
      if (!mounted) return;
      setState(() {
        _courts = courts;
        _addons = addons;
        _loading = false;
      });
      await _refreshUnavailable();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Failed to load: $e')),
      );
    }
  }

  Future<void> _refreshUnavailable() async {
    if (_date == null) return;
    try {
      final ids = await SupabaseService.instance.getUnavailableCourtIds(
        date: _date!,
        startTime: _fmtTime(_start),
        endTime: _fmtTime(_end),
      );
      if (!mounted) return;
      setState(() => _unavailableCourtIds = ids);
    } catch (_) {}
  }

  double get _durationHours {
    final start = _start.hour + _start.minute / 60.0;
    final end = _end.hour + _end.minute / 60.0;
    return (end - start).clamp(0, 24).toDouble();
  }

  double get _addonsTotal {
    return _addons
        .where((a) => _selectedAddons.contains(a.id))
        .fold<double>(0, (sum, a) => sum + a.price);
  }

  double get _subtotal {
    if (_selectedCourt == null) return 0;
    return _selectedCourt!.pricePerHour * _durationHours + _addonsTotal;
  }

  double get _discount => _appliedPromo?.discountFor(_subtotal) ?? 0;
  double get _total => (_subtotal - _discount).clamp(0, double.infinity).toDouble();

  bool get _canSubmit =>
      _selectedCourt != null &&
      _date != null &&
      _durationHours > 0 &&
      !_submitting &&
      !(_selectedCourt?.id != null && _unavailableCourtIds.contains(_selectedCourt!.id));

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    final last = first.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: _date ?? first,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.courtGreen,
                onPrimary: AppColors.shuttleWhite,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _date = picked);
      await _refreshUnavailable();
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.courtGreen,
                onPrimary: AppColors.shuttleWhite,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
          final startMin = _start.hour * 60 + _start.minute;
          final endMin = _end.hour * 60 + _end.minute;
          if (endMin <= startMin) {
            final newEnd = startMin + 60;
            _end = TimeOfDay(hour: (newEnd ~/ 60) % 24, minute: newEnd % 60);
          }
        } else {
          _end = picked;
        }
      });
      await _refreshUnavailable();
    }
  }

  Future<void> _applyPromo() async {
    final code = _promoController.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _checkingPromo = true;
      _promoError = false;
      _promoMessage = null;
    });
    try {
      final promo = await SupabaseService.instance.getPromotionByCode(code);
      if (promo == null) {
        setState(() {
          _appliedPromo = null;
          _promoError = true;
          _promoMessage = 'Invalid or expired promo code.';
        });
        return;
      }
      final status = promo.statusFor(DateTime.now());
      if (status != PromotionStatus.active) {
        setState(() {
          _appliedPromo = null;
          _promoError = true;
          _promoMessage = status == PromotionStatus.upcoming
              ? 'This promo is not active yet.'
              : 'This promo has expired.';
        });
        return;
      }
      setState(() {
        _appliedPromo = promo;
        _promoError = false;
        _promoMessage = 'Applied — ${promo.formattedValue} off.';
      });
    } catch (e) {
      setState(() {
        _promoError = true;
        _promoMessage = 'Could not check promo: $e';
      });
    } finally {
      if (mounted) setState(() => _checkingPromo = false);
    }
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _submitting = true);
    try {
      final court = _selectedCourt!;
      final base = court.pricePerHour * _durationHours;
      final booking = Booking(
        userId: widget.user.id!,
        courtId: court.id!,
        bookingDate: _date!,
        startTime: _fmtTime(_start),
        endTime: _fmtTime(_end),
        durationHours: _durationHours,
        basePrice: base,
        addonsTotal: _addonsTotal,
        totalAmount: _total,
        promotionId: _appliedPromo?.id,
        discountAmount: _discount,
      );
      final selectedAddonObjs = _addons.where((a) => _selectedAddons.contains(a.id)).toList();
      final addonRows = selectedAddonObjs
          .map((a) => BookingAddon(addonId: a.id!, priceEach: a.price, subtotal: a.price))
          .toList();
      final created = await SupabaseService.instance.createBooking(
        booking: booking,
        addons: addonRows,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BookingConfirmationScreen(
            bookings: [created.copyWith(courtName: court.courtName, courtType: court.courtType)],
            isEvent: false,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Booking failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book Court')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.courtGreen))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('Court'),
                    const SizedBox(height: 8),
                    _courtDropdown(),
                    if (_selectedCourt?.id != null &&
                        _unavailableCourtIds.contains(_selectedCourt!.id)) ...[
                      const SizedBox(height: 8),
                      _inlineNotice(
                        icon: Icons.warning_amber_rounded,
                        message: 'This court is already booked for the selected time.',
                        isError: true,
                      ),
                    ],
                    const SizedBox(height: 18),
                    _sectionLabel('Date'),
                    const SizedBox(height: 8),
                    _datePickerTile(),
                    const SizedBox(height: 18),
                    _sectionLabel('Time'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _timeTile('Start', _start, true)),
                        const SizedBox(width: 12),
                        Expanded(child: _timeTile('End', _end, false)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _durationChip(),
                    const SizedBox(height: 22),
                    _sectionLabel('Add-ons'),
                    const SizedBox(height: 8),
                    _addonsList(),
                    const SizedBox(height: 22),
                    _sectionLabel('Promotion'),
                    const SizedBox(height: 8),
                    _promoRow(),
                    const SizedBox(height: 22),
                    _summary(),
                  ],
                ),
              ),
            ),
      bottomSheet: _loading
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: PrimaryButton(
                  label: 'Confirm Booking',
                  icon: Icons.check_circle_outline,
                  loading: _submitting,
                  onPressed: _canSubmit ? _submit : null,
                ),
              ),
            ),
    );
  }

  Widget _sectionLabel(String text) =>
      Text(text, style: Theme.of(context).textTheme.titleSmall);

  Widget _courtDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.courtChalk,
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: _selectedCourt?.id,
          icon: const Icon(Icons.expand_more, color: AppColors.courtGreen),
          items: [
            for (final c in _courts)
              DropdownMenuItem(
                value: c.id,
                child: Row(
                  children: [
                    Expanded(child: Text('${c.courtName} · ${c.courtType}')),
                    Text(
                      'RM ${c.pricePerHour.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.courtGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          onChanged: (id) {
            setState(() => _selectedCourt = _courts.firstWhere((c) => c.id == id));
          },
        ),
      ),
    );
  }

  Widget _datePickerTile() {
    final label = _date == null ? 'Select date' : DateFormat('EEE, d MMM yyyy').format(_date!);
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.courtChalk,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_outlined, color: AppColors.courtGreen, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
            const Icon(Icons.chevron_right, color: AppColors.courtShadow),
          ],
        ),
      ),
    );
  }

  Widget _timeTile(String label, TimeOfDay value, bool isStart) {
    return InkWell(
      onTap: () => _pickTime(isStart: isStart),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.courtChalk,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.schedule_outlined, size: 16, color: AppColors.courtGreen),
                const SizedBox(width: 6),
                Text(_fmtTime(value), style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _durationChip() {
    final hrs = _durationHours;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: hrs > 0 ? AppColors.lineLime : AppColors.courtChalk,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          hrs > 0 ? 'Duration: ${_formatHours(hrs)}' : 'End time must be after start time',
          style: TextStyle(
            color: hrs > 0 ? AppColors.courtGreen : AppColors.error,
            fontFamily: 'Outfit',
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  Widget _addonsList() {
    if (_addons.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.courtChalk,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Text('No add-ons available.', style: TextStyle(color: AppColors.courtShadow)),
      );
    }
    return Column(
      children: [
        for (final a in _addons)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.courtLine),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.addonName, style: Theme.of(context).textTheme.bodyLarge),
                      if (a.description.isNotEmpty)
                        Text(a.description, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 2),
                      Text('RM ${a.price.toStringAsFixed(2)}',
                          style: const TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                Switch(
                  value: _selectedAddons.contains(a.id),
                  onChanged: (v) => setState(() {
                    if (v) {
                      _selectedAddons.add(a.id!);
                    } else {
                      _selectedAddons.remove(a.id!);
                    }
                  }),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _promoRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _promoController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'Promo code'),
              ),
            ),
            const SizedBox(width: 8),
            SecondaryButton(
              label: _appliedPromo == null ? 'Apply' : 'Re-apply',
              fullWidth: false,
              onPressed: _checkingPromo ? null : _applyPromo,
            ),
          ],
        ),
        if (_promoMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _promoMessage!,
            style: TextStyle(
              color: _promoError ? AppColors.error : AppColors.success,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }

  Widget _summary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, 4),
            blurRadius: 12,
            color: Colors.black.withValues(alpha: 0.06),
          ),
        ],
      ),
      child: Column(
        children: [
          _summaryRow('Base (${_formatHours(_durationHours)})', _selectedCourt == null ? 0 : _selectedCourt!.pricePerHour * _durationHours),
          _summaryRow('Add-ons', _addonsTotal),
          if (_discount > 0) _summaryRow('Discount', -_discount, color: AppColors.success),
          const Divider(height: 20),
          Row(
            children: [
              Text('Total', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text(
                'RM ${_total.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.courtGreen),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          Text(
            '${value < 0 ? '-' : ''}RM ${value.abs().toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color ?? AppColors.courtInk,
                ),
          ),
        ],
      ),
    );
  }

  Widget _inlineNotice({required IconData icon, required String message, required bool isError}) {
    final color = isError ? AppColors.error : AppColors.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: TextStyle(color: color, fontWeight: FontWeight.w500, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  String _formatHours(double h) {
    if (h <= 0) return '—';
    if (h.truncateToDouble() == h) return '${h.toInt()} hr${h == 1 ? '' : 's'}';
    final hours = h.floor();
    final mins = ((h - hours) * 60).round();
    return '${hours}h ${mins}m';
  }
}
