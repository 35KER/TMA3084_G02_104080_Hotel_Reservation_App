import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'my_bookings_page.dart';
import 'validators.dart';

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      action: SnackBarAction(label: 'CLOSE', onPressed: () {}),
    ),
  );
}

Widget sectionCard(BuildContext context, String title, Widget child) {
  return Card(
    elevation: 0,
    margin: EdgeInsets.zero,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: Color(0xFFE1EAE2)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

// HOME SCREEN: show user data, change display name, delete user, logout.
class HomeScreen extends StatefulWidget {
  final FirebaseAuth? auth;

  const HomeScreen({super.key, this.auth});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;
  final _nameFormKey = GlobalKey<FormState>();
  late final TextEditingController _newDisplayName;

  String _identifier = '-';
  String _displayName = '-';
  String _created = '-';
  String _lastSignIn = '-';
  String _userUid = '-';

  String _fmt(DateTime? time) =>
      time == null ? '-' : time.toString().split('.').first;

  // Get and display user data
  @override
  void initState() {
    super.initState();
    _newDisplayName = TextEditingController();
    final user = _auth.currentUser;
    if (user != null) {
      _identifier = user.email ?? '-';
      _displayName = user.displayName ?? '-';
      _created = _fmt(user.metadata.creationTime);
      _lastSignIn = _fmt(user.metadata.lastSignInTime);
      _userUid = user.uid;
    }
  }

  @override
  void dispose() {
    _newDisplayName.dispose();
    super.dispose();
  }

  // Update the display name
  Future<void> _updateDisplayName() async {
    if (!_nameFormKey.currentState!.validate()) return;
    final user = _auth.currentUser;
    final name = _newDisplayName.text.trim();
    if (user == null || name.isEmpty) return;

    try {
      await user.updateDisplayName(name);
      if (!mounted) return;
      setState(() => _displayName = name);
      _newDisplayName.clear();
      _nameFormKey.currentState?.reset();
      showAppMessage(context, 'Display name updated.');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      showAppMessage(context, 'Could not update name: ${e.message ?? e.code}');
    }
  }

  // Delete the user
  Future<void> _deleteUser() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text('This removes your account permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await user.delete();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'requires-recent-login') {
        showAppMessage(
          context,
          'For security, log out and log in again, then delete your account.',
        );
      } else {
        showAppMessage(context, 'Could not delete: ${e.message ?? e.code}');
      }
    }
  }

  // Logout
  Future<void> _logout() async {
    await _auth.signOut();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  Widget _detailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF527A5B)),
          const SizedBox(width: 10),
          Text('$title: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  // Outlined sage button used for every secondary action
  Widget _menuButton(IconData icon, String label, VoidCallback onPressed) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF365B3E),
        side: const BorderSide(color: Color(0xFF7C9A83)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        actions: [
          IconButton(
            onPressed: _logout,
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sectionCard(
              context,
              'Your Details',
              Column(
                children: [
                  _detailRow(Icons.email_outlined, 'Identifier', _identifier),
                  _detailRow(
                    Icons.badge_outlined,
                    'Display name',
                    _displayName,
                  ),
                  _detailRow(Icons.calendar_month, 'Created', _created),
                  _detailRow(Icons.login, 'Last sign in', _lastSignIn),
                  _detailRow(Icons.fingerprint, 'User UID', _userUid),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Form(
              key: _nameFormKey,
              child: sectionCard(
                context,
                'Change Display Name',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _newDisplayName,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'New display name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: validateName,
                    ),
                    const SizedBox(height: 14),
                    _menuButton(
                      Icons.edit_outlined,
                      'Change display name',
                      _updateDisplayName,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Main action
            FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/booking'),
              icon: const Icon(Icons.hotel_outlined),
              label: const Text('Book a Room'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Other actions
            _menuButton(
              Icons.bookmark_outline,
              'My Bookings',
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MyBookingsPage()),
              ),
            ),
            const SizedBox(height: 10),
            _menuButton(
              Icons.map_outlined,
              'Hotel Map',
              () => Navigator.pushNamed(context, '/map'),
            ),
            const SizedBox(height: 10),
            _menuButton(
              Icons.auto_awesome,
              'Ask AI',
              () => Navigator.pushNamed(context, '/ai'),
            ),

            // Danger zone
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _deleteUser,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete user'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: errorColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
