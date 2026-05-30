import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../database/supabase_service.dart';
import '../../models/addon_model.dart';
import '../../models/court_model.dart';
import '../../models/promotion_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/court_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import 'booking_confirmation_screen.dart';

class BookEventScreen extends StatefulWidget {
  final User user;

  const BookEventScreen({super.key, required this.user});

  @override
  State<BookEventScreen> createState() => _BookEventScreenState();
}

class _BookEventScreenState extends State<BookEventScreen> {
  int _step = 0; // 0..3

  bool _loading = true;
  bool _submitting = false;

  List<Court> _courts = [];
  List<Addon> _addons = [];
  Set<int> _unavailableCourtIds = {};

  // Step 1
  final _eventName = TextEditingController();
  DateTime? _date;
  TimeOfDay _start = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 22, minute: 0);

  // Step 2
  final Set<int> _selectedCourtIds = {};

  // Step 3
  final Set<int> _selectedAddonIds = {};
  final _promoController = TextEditingController();
  Promotion? _appliedPromo;
  String? _promoMessage;
  bool _promoError = false;
  bool _checkingPromo = false;

  @override
  void initState() {
    super.initState();
    _date = DateTime.now().add(const Duration(days: 1));
    _load();
  }

  @override
  void dispose() {
    _eventName.dispose();
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final courts = await SupabaseService.instance.getCourts();
      final addons = await SupabaseService.instance.getAddons();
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
      setState(() {
        _unavailableCourtIds = ids;
        // Remove unavailable courts from selection.
        _selectedCourtIds.removeWhere(_unavailableCourtIds.contains);
      });
    } catch (_) {}
  }

  double get _durationHours {
    final start = _start.hour + _start.minute / 60.0;
    final end = _end.hour + _end.minute / 60.0;
    return (end - start).clamp(0, 24).toDouble();
  }

  List<Court> get _selectedCourts =>
      _courts.where((c) => _selectedCourtIds.contains(c.id)).toList();

  List<Addon> get _selectedAddons =>
      _addons.where((a) => _selectedAddonIds.contains(a.id)).toList();

  double get _courtsTotal => _selectedCourts.fold<double>(
        0,
        (sum, c) => sum + c.pricePerHour * _durationHours,
      );

  double get _addonsTotal => _selectedAddons.fold<double>(
        0,
        (sum, a) => sum + a.price * _selectedCourts.length,
      );

  double get _subtotal => _courtsTotal + _addonsTotal;
  double get _discount => _appliedPromo?.discountFor(_subtotal) ?? 0;
  double get _total => (_subtotal - _discount).clamp(0, double.infinity).toDouble();

  bool get _canAdvanceFromStep1 =>
      _eventName.text.trim().isNotEmpty && _date != null && _durationHours > 0;

  bool get _canAdvanceFromStep2 => _selectedCourtIds.isNotEmpty;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    final last = first.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: _date ?? first,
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
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
          final sm = _start.hour * 60 + _start.minute;
          final em = _end.hour * 60 + _end.minute;
          if (em <= sm) {
            final ne = sm + 60;
            _end = TimeOfDay(hour: (ne ~/ 60) % 24, minute: ne % 60);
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
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final eventGroupId = await SupabaseService.instance.createEventBooking(
        userId: widget.user.id!,
        eventName: _eventName.text.trim(),
        bookingDate: _date!,
        startTime: _fmtTime(_start),
        endTime: _fmtTime(_end),
        durationHours: _durationHours,
        courts: _selectedCourts,
        addons: _selectedAddons,
        promotion: _appliedPromo,
      );
      final bookings = await SupabaseService.instance.getBookingsByEventGroup(eventGroupId);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BookingConfirmationScreen(bookings: bookings, isEvent: true),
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
      appBar: AppBar(title: const Text('Book Event')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.courtGreen))
          : SafeArea(
              child: Column(
                children: [
                  _stepIndicator(),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          child: switch (_step) {
                            0 => _step1(),
                            1 => _step2(),
                            2 => _step3(),
                            _ => _step4(),
                          },
                        ),
                      ),
                    ),
                  ),
                  _navButtons(),
                ],
              ),
            ),
    );
  }

  Widget _stepIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: Row(
        children: [
          for (var i = 0; i < 4; i++) ...[
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i <= _step ? AppColors.courtGreen : AppColors.courtChalk,
                border: Border.all(
                  color: i <= _step ? AppColors.lineLime : AppColors.courtLine,
                  width: 2,
                ),
              ),
            ),
            if (i < 3)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: i < _step ? AppColors.lineLime : AppColors.courtLine,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _step1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Step 1 — Event details', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 20)),
        const SizedBox(height: 4),
        Text('Give your event a name and pick a date/time.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.courtShadow)),
        const SizedBox(height: 18),
        TextField(
          controller: _eventName,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Event Name', hintText: 'e.g. Birthday Tournament'),
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(color: AppColors.courtChalk, borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                const Icon(Icons.event_outlined, color: AppColors.courtGreen, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _date == null ? 'Select date' : DateFormat('EEE, d MMM yyyy').format(_date!),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.courtShadow),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _timeTile('Start', _start, true)),
            const SizedBox(width: 12),
            Expanded(child: _timeTile('End', _end, false)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _durationHours > 0 ? AppColors.lineLime : AppColors.courtChalk,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _durationHours > 0 ? 'Duration: ${_formatHours(_durationHours)}' : 'End time must be after start time',
            style: TextStyle(
              color: _durationHours > 0 ? AppColors.courtGreen : AppColors.error,
              fontFamily: 'Outfit',
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _timeTile(String label, TimeOfDay value, bool isStart) {
    return InkWell(
      onTap: () => _pickTime(isStart: isStart),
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

  Widget _step2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Step 2 — Select courts', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          'Pick one or more courts for your event. Unavailable courts are greyed out.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.courtShadow),
        ),
        const SizedBox(height: 14),
        for (final c in _courts) ...[
          CourtCard(
            court: c,
            selected: _selectedCourtIds.contains(c.id),
            unavailable: _unavailableCourtIds.contains(c.id),
            onTap: _unavailableCourtIds.contains(c.id)
                ? null
                : () => setState(() {
                      if (_selectedCourtIds.contains(c.id)) {
                        _selectedCourtIds.remove(c.id);
                      } else {
                        _selectedCourtIds.add(c.id!);
                      }
                    }),
            ctaLabel: _selectedCourtIds.contains(c.id) ? 'Selected' : 'Select',
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.courtLine),
          ),
          child: Row(
            children: [
              const Icon(Icons.summarize_outlined, color: AppColors.courtGreen, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_selectedCourtIds.length} court(s) selected',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Text(
                'RM ${_courtsTotal.toStringAsFixed(2)}',
                style: const TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _step3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Step 3 — Add-ons & promo', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 20)),
        const SizedBox(height: 4),
        Text(
          'Add-ons are applied to every selected court.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.courtShadow),
        ),
        const SizedBox(height: 14),
        if (_addons.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.courtChalk, borderRadius: BorderRadius.circular(10)),
            child: const Text('No add-ons available.', style: TextStyle(color: AppColors.courtShadow)),
          )
        else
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
                        Text(
                          'RM ${a.price.toStringAsFixed(2)} × ${_selectedCourts.length} court(s)',
                          style: const TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _selectedAddonIds.contains(a.id),
                    onChanged: (v) => setState(() {
                      if (v) {
                        _selectedAddonIds.add(a.id!);
                      } else {
                        _selectedAddonIds.remove(a.id!);
                      }
                    }),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 12),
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
        const SizedBox(height: 14),
        _totalsCard(),
      ],
    );
  }

  Widget _step4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Step 4 — Review & confirm', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 20)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.courtLine),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _reviewRow('Event', _eventName.text.trim()),
              _reviewRow('Date', DateFormat('EEE, d MMM yyyy').format(_date!)),
              _reviewRow('Time', '${_fmtTime(_start)} – ${_fmtTime(_end)}'),
              _reviewRow('Duration', _formatHours(_durationHours)),
              _reviewRow(
                'Courts',
                _selectedCourts.map((c) => c.courtName).join(', '),
              ),
              if (_selectedAddons.isNotEmpty)
                _reviewRow(
                  'Add-ons',
                  _selectedAddons.map((a) => a.addonName).join(', '),
                ),
              if (_appliedPromo != null)
                _reviewRow('Promo', '${_appliedPromo!.promoCode} (${_appliedPromo!.formattedValue})'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _totalsCard(),
      ],
    );
  }

  Widget _totalsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
      ),
      child: Column(
        children: [
          _summaryRow('Courts (${_selectedCourts.length} × ${_formatHours(_durationHours)})', _courtsTotal),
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

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 96, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyLarge)),
        ],
      ),
    );
  }

  Widget _navButtons() {
    final isLast = _step == 3;
    final canAdvance = switch (_step) {
      0 => _canAdvanceFromStep1,
      1 => _canAdvanceFromStep2,
      _ => true,
    };
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: isLast
            ? Column(
                children: [
                  PrimaryButton(
                    label: 'Confirm Event Booking',
                    icon: Icons.check_circle_outline,
                    loading: _submitting,
                    onPressed: canAdvance ? _submit : null,
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'Back',
                    onPressed: _submitting ? null : () => setState(() => _step--),
                  ),
                ],
              )
            : Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: SecondaryButton(
                        label: 'Back',
                        onPressed: _submitting ? null : () => setState(() => _step--),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Next',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: canAdvance ? () => setState(() => _step++) : null,
                    ),
                  ),
                ],
              ),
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
