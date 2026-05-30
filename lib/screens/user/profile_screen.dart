import 'package:flutter/material.dart';

import '../../database/supabase_service.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';

class ProfileScreen extends StatefulWidget {
  final User user;
  final ValueChanged<User> onUserUpdated;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editing = false;
  bool _busy = false;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController _fullName;
  late TextEditingController _email;
  late TextEditingController _phone;
  late TextEditingController _username;

  @override
  void initState() {
    super.initState();
    _fullName = TextEditingController(text: widget.user.fullName);
    _email = TextEditingController(text: widget.user.email);
    _phone = TextEditingController(text: widget.user.phone);
    _username = TextEditingController(text: widget.user.username);
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _username.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final updated = await SupabaseService.instance.updateUser(widget.user.copyWith(
        fullName: _fullName.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        username: _username.text.trim(),
      ));
      if (!mounted) return;
      widget.onUserUpdated(updated);
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.courtGreen,
          content: const Text('Profile updated.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Could not update profile: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will be returned to the home screen.'),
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
    if (ok == true) widget.onLogout();
  }

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Enter your email';
    final ok = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim());
    return ok ? null : 'Enter a valid email address';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Profile', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 22)),
          const SizedBox(height: 16),
          _avatarHeader(),
          const SizedBox(height: 20),
          if (!_editing) _displayCard() else _editCard(),
          const SizedBox(height: 16),
          SecondaryButton(
            icon: Icons.logout_rounded,
            label: 'Log Out',
            onPressed: _confirmLogout,
          ),
        ],
      ),
    );
  }

  Widget _avatarHeader() {
    final initials = widget.user.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .map((p) => p.isEmpty ? '' : p[0])
        .take(2)
        .join()
        .toUpperCase();
    return Center(
      child: Column(
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: AppColors.courtGreen,
              borderRadius: BorderRadius.circular(20),
              border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 3)),
            ),
            alignment: Alignment.center,
            child: Text(
              initials.isEmpty ? 'QS' : initials,
              style: const TextStyle(
                color: AppColors.shuttleWhite,
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w700,
                fontSize: 28,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(widget.user.fullName, style: Theme.of(context).textTheme.titleLarge),
          Text('@${widget.user.username}', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _displayCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
      ),
      child: Column(
        children: [
          _row(Icons.person_outline, 'Full Name', widget.user.fullName),
          _row(Icons.email_outlined, 'Email', widget.user.email),
          _row(Icons.phone_outlined, 'Phone', widget.user.phone),
          _row(Icons.alternate_email, 'Username', widget.user.username, isLast: true),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'Edit Profile',
            icon: Icons.edit_outlined,
            onPressed: () => setState(() => _editing = true),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.courtGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _editCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _fullName,
              decoration: const InputDecoration(labelText: 'Full Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your full name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: _validateEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
              validator: (v) => (v == null || v.trim().length < 7) ? 'Enter a valid phone number' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _username,
              decoration: const InputDecoration(labelText: 'Username'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Username must be at least 3 characters' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: 'Cancel',
                    onPressed: _busy ? null : () => setState(() => _editing = false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: 'Save Changes',
                    onPressed: _busy ? null : _save,
                    loading: _busy,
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
