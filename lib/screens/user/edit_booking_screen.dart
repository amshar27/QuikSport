import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../database/supabase_service.dart';
import '../../models/addon_model.dart';
import '../../models/booking_model.dart';
import '../../models/court_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';

class EditBookingScreen extends StatefulWidget {
  final User user;
  final Booking booking;

  const EditBookingScreen({super.key, required this.user, required this.booking});

  @override
  State<EditBookingScreen> createState() => _EditBookingScreenState();
}

class _EditBookingScreenState extends State<EditBookingScreen> {
  bool _loading = true;
  bool _submitting = false;

  List<Court> _courts = [];
  List<Addon> _addons = [];
  Set<int> _unavailableCourtIds = {};

  late Court? _selectedCourt;
  late DateTime _date;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late Set<int> _selectedAddons;

  @override
  void initState() {
    super.initState();
    _date = widget.booking.bookingDate;
    _start = _parseTime(widget.booking.startTime);
    _end = _parseTime(widget.booking.endTime);
    _selectedAddons = <int>{};
    _selectedCourt = null;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final courts = await SupabaseService.instance.getCourts();
      final addons = await SupabaseService.instance.getAddons();
      final existing = await SupabaseService.instance.getBookingAddons(widget.booking.id!);
      if (!mounted) return;
      setState(() {
        _courts = courts;
        _addons = addons;
        _selectedCourt = courts.firstWhere(
          (c) => c.id == widget.booking.courtId,
          orElse: () => courts.first,
        );
        _selectedAddons = existing.map((e) => e.addonId).toSet();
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
    try {
      final ids = await SupabaseService.instance.getUnavailableCourtIds(
        date: _date,
        startTime: _fmtTime(_start),
        endTime: _fmtTime(_end),
      );
      ids.remove(widget.booking.courtId);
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

  double get _total {
    if (_selectedCourt == null) return 0;
    return _selectedCourt!.pricePerHour * _durationHours + _addonsTotal - widget.booking.discountAmount;
  }

  bool get _canSubmit =>
      _selectedCourt != null &&
      _durationHours > 0 &&
      !_submitting &&
      !(_selectedCourt?.id != null &&
          _selectedCourt!.id != widget.booking.courtId &&
          _unavailableCourtIds.contains(_selectedCourt!.id));

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    final last = first.add(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: _date.isBefore(first) ? first : _date,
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

  Future<void> _save() async {
    if (!_canSubmit) return;
    setState(() => _submitting = true);
    try {
      final base = _selectedCourt!.pricePerHour * _durationHours;
      final updatedBooking = widget.booking.copyWith(
        courtId: _selectedCourt!.id,
        bookingDate: _date,
        startTime: _fmtTime(_start),
        endTime: _fmtTime(_end),
        durationHours: _durationHours,
        basePrice: base,
        addonsTotal: _addonsTotal,
        totalAmount: _total,
      );
      final selectedObjs = _addons.where((a) => _selectedAddons.contains(a.id)).toList();
      final addonRows = selectedObjs
          .map((a) => BookingAddon(addonId: a.id!, priceEach: a.price, subtotal: a.price))
          .toList();
      final result = await SupabaseService.instance.updateBooking(
        booking: updatedBooking,
        addons: addonRows,
      );
      final fresh = await SupabaseService.instance.getBooking(result.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: AppColors.courtGreen, content: Text('Booking updated.')),
      );
      Navigator.pop(context, fresh ?? result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  TimeOfDay _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Booking')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.courtGreen))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Court'),
                    const SizedBox(height: 8),
                    _courtDropdown(),
                    if (_selectedCourt != null &&
                        _selectedCourt!.id != widget.booking.courtId &&
                        _unavailableCourtIds.contains(_selectedCourt!.id)) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 18),
                            SizedBox(width: 8),
                            Expanded(child: Text('This court is unavailable at the selected time.', style: TextStyle(color: AppColors.error))),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _label('Date'),
                    const SizedBox(height: 8),
                    _dateTile(),
                    const SizedBox(height: 18),
                    _label('Time'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _timeTile('Start', _start, true)),
                        const SizedBox(width: 12),
                        Expanded(child: _timeTile('End', _end, false)),
                      ],
                    ),
                    const SizedBox(height: 8),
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
                    const SizedBox(height: 22),
                    _label('Add-ons'),
                    const SizedBox(height: 8),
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
                  label: 'Save Changes',
                  icon: Icons.save_outlined,
                  loading: _submitting,
                  onPressed: _canSubmit ? _save : null,
                ),
              ),
            ),
    );
  }

  Widget _label(String text) => Text(text, style: Theme.of(context).textTheme.titleSmall);

  Widget _courtDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(color: AppColors.courtChalk, borderRadius: BorderRadius.circular(10)),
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
                      style: const TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w600),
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

  Widget _dateTile() {
    return InkWell(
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
              child: Text(DateFormat('EEE, d MMM yyyy').format(_date),
                  style: Theme.of(context).textTheme.bodyLarge),
            ),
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

  Widget _summary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
      ),
      child: Column(
        children: [
          _summaryRow('Base (${_formatHours(_durationHours)})', _selectedCourt == null ? 0 : _selectedCourt!.pricePerHour * _durationHours),
          _summaryRow('Add-ons', _addonsTotal),
          if (widget.booking.discountAmount > 0)
            _summaryRow('Discount', -widget.booking.discountAmount, color: AppColors.success),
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

  String _formatHours(double h) {
    if (h <= 0) return '—';
    if (h.truncateToDouble() == h) return '${h.toInt()} hr${h == 1 ? '' : 's'}';
    final hours = h.floor();
    final mins = ((h - hours) * 60).round();
    return '${hours}h ${mins}m';
  }
}
