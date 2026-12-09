import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'validators.dart';

class MyBookingsPage extends StatelessWidget {
  final FirebaseAuth? auth;
  final FirebaseFirestore? firestore;

  const MyBookingsPage({
    super.key,
    this.auth,
    this.firestore,
  });

  Future<void> _deleteBooking(
    BuildContext context,
    String documentId,
    FirebaseFirestore db,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Reservation'),
        content: const Text(
          'Are you sure you want to delete this reservation?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await db
          .collection('reservations')
          .doc(documentId)
          .delete();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reservation deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete reservation: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentAuth = auth ?? FirebaseAuth.instance;
    final db = firestore ?? FirebaseFirestore.instance;

    final user = currentAuth.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Bookings')),
        body: const Center(
          child: Text('Please log in to view your bookings.'),
        ),
      );
    }

    final bookings = db
        .collection('reservations')
        .where('uid', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: bookings.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading bookings: ${snapshot.error}'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return const Center(
              child: Text('You have no reservations yet.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: documents.length,
            itemBuilder: (context, index) {
              final document = documents[index];
              final data = document.data();

              final guestName = data['guestName'] ?? '';
              final roomType = data['roomType'] ?? '';
              final guests = data['guests'] ?? 1;
              final phone = data['phone'] ?? '';
              final breakfast = data['breakfast'] ?? false;

              final checkIn =
                  (data['checkIn'] as Timestamp).toDate();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        roomType,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text('Guest: $guestName'),
                      Text('Phone: $phone'),
                      Text(
                        'Check-in: ${MaterialLocalizations.of(context).formatShortDate(checkIn)}',
                      ),
                      Text('Guests: $guests'),
                      Text(
                        'Breakfast: ${breakfast ? 'Yes' : 'No'}',
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () async {
                              await showDialog<void>(
                                context: context,
                                builder: (context) =>
                                    EditReservationDialog(
                                  documentId: document.id,
                                  data: data,
                                  firestore: db,
                                ),
                              );
                            },
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit'),
                          ),
                          TextButton.icon(
                            onPressed: () => _deleteBooking(
                              context,
                              document.id,
                              db,
                            ),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Delete'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class EditReservationDialog extends StatefulWidget {
  final String documentId;
  final Map<String, dynamic> data;
  final FirebaseFirestore? firestore;

  const EditReservationDialog({
    super.key,
    required this.documentId,
    required this.data,
    this.firestore,
  });

  @override
  State<EditReservationDialog> createState() =>
      _EditReservationDialogState();
}

class _EditReservationDialogState
    extends State<EditReservationDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  late DateTime _checkIn;
  late int _guests;
  late String _roomType;
  late bool _breakfast;

  bool _isSaving = false;

  FirebaseFirestore get _db =>
      widget.firestore ?? FirebaseFirestore.instance;

  final List<String> _roomTypes = [
    'Single Room',
    'Double Room',
    'Family Room',
  ];

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.data['guestName'] ?? '',
    );

    _phoneController = TextEditingController(
      text: widget.data['phone'] ?? '',
    );

    _checkIn =
        (widget.data['checkIn'] as Timestamp).toDate();

    _guests = widget.data['guests'] ?? 1;
    _roomType = widget.data['roomType'] ?? 'Double Room';
    _breakfast = widget.data['breakfast'] ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(
        const Duration(days: 3650),
      ),
    );

    if (picked != null) {
      setState(() => _checkIn = picked);
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await _db
          .collection('reservations')
          .doc(widget.documentId)
          .update({
        'guestName': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'checkIn': Timestamp.fromDate(_checkIn),
        'guests': _guests,
        'roomType': _roomType,
        'breakfast': _breakfast,
      });

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reservation updated successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update reservation: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 12,
        top: 8,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Colors.green.shade700,
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Edit Reservation'),
          SizedBox(height: 4),
          Text(
            'Update your booking information.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.normal,
              color: Colors.grey,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _sectionTitle(
                  'Guest Information',
                  Icons.person_outline,
                ),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Guest name',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: validateName,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  validator: validatePhone,
                ),
                const SizedBox(height: 16),
                const Divider(),
                _sectionTitle(
                  'Reservation Details',
                  Icons.hotel_outlined,
                ),
                DropdownButtonFormField<String>(
                  value: _roomTypes.contains(_roomType)
                      ? _roomType
                      : 'Double Room',
                  decoration: const InputDecoration(
                    labelText: 'Room type',
                    prefixIcon: Icon(Icons.bed_outlined),
                  ),
                  items: _roomTypes.map((room) {
                    return DropdownMenuItem(
                      value: room,
                      child: Text(room),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _roomType = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: _guests >= 1 && _guests <= 6
                      ? _guests
                      : 1,
                  decoration: const InputDecoration(
                    labelText: 'Number of guests',
                    prefixIcon: Icon(Icons.people_outline),
                  ),
                  items: List.generate(
                    6,
                    (index) => DropdownMenuItem(
                      value: index + 1,
                      child: Text('${index + 1} guests'),
                    ),
                  ),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _guests = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Check-in date',
                      prefixIcon: Icon(Icons.calendar_month),
                    ),
                    child: Text(
                      MaterialLocalizations.of(context)
                          .formatMediumDate(_checkIn),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                _sectionTitle(
                  'Additional Options',
                  Icons.room_service_outlined,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Include breakfast'),
                  subtitle: const Text(
                    'Add breakfast to this reservation',
                  ),
                  value: _breakfast,
                  onChanged: (value) {
                    setState(() => _breakfast = value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving
              ? null
              : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _isSaving ? null : _saveChanges,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
              : const Icon(
                  Icons.save_outlined,
                  size: 18,
                ),
          label: Text(
            _isSaving ? 'Saving...' : 'Save Changes',
          ),
        ),
      ],
    );
  }
}
