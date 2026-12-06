import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'room_list_page.dart';
import 'room_type.dart';
import 'validators.dart';

/// Saves one reservation. The app uses Firestore by default.
/// Tests pass a fake, so they do not need Firebase.
typedef SaveReservation = Future<void> Function(
  Map<String, dynamic> reservation,
);

/// Thrown when someone tries to reserve without being logged in.
class NotLoggedInException implements Exception {
  const NotLoggedInException();
}

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key, this.saveReservation});

  final SaveReservation? saveReservation;

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _checkIn;
  double _guests = 2;
  RoomPreference _room = RoomPreference.double;
  bool _breakfast = false;
  bool _accepted = false;
  bool _isSubmitting = false;

  String? _dateError;
  String? _policyError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Get the room name
  String get _roomName {
    switch (_room) {
      case RoomPreference.single:
        return 'Single Room';
      case RoomPreference.double:
        return 'Double Room';
      case RoomPreference.family:
        return 'Family Room';
    }
  }

  // Checks whether all required fields are valid
  bool get _isFormReady {
    return validateName(_nameController.text) == null &&
        validatePhone(_phoneController.text) == null &&
        validateCheckIn(_checkIn) == null &&
        validateAgreement(_accepted) == null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (!mounted || picked == null) return;

    setState(() {
      _checkIn = picked;
      _dateError = null;
    });
  }

  // The real save: adds the reservation to Firestore with the user's UID.
  Future<void> _saveToFirestore(Map<String, dynamic> reservation) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw const NotLoggedInException();
    }

    await FirebaseFirestore.instance.collection('reservations').add({
      ...reservation,
      'uid': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Save reservation, then open the room list
  Future<void> _submit() async {
    final formIsValid = _formKey.currentState!.validate();
    final dateError = validateCheckIn(_checkIn);
    final policyError = validateAgreement(_accepted);

    setState(() {
      _dateError = dateError;
      _policyError = policyError;
    });

    if (!formIsValid || dateError != null || policyError != null) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Tests pass their own save; the app uses Firestore.
      final save = widget.saveReservation ?? _saveToFirestore;

      await save({
        'guestName': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'checkIn': Timestamp.fromDate(_checkIn!),
        'guests': _guests.round(),
        'roomType': _roomName,
        'breakfast': _breakfast,
        'policyAccepted': _accepted,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reservation saved successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      final checkInText = MaterialLocalizations.of(context)
          .formatShortDate(_checkIn!);

      Navigator.push(
        context,
        PageRouteBuilder<void>(
          pageBuilder: (context, animation, secondaryAnimation) {
            return RoomListPage(
              preferred: _room,
              guests: _guests.round(),
              checkIn: checkInText,
            );
          },
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } on NotLoggedInException {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in before making a reservation.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save reservation: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = _checkIn;
    final dateError = _dateError;
    final policyError = _policyError;

    final errorStyle = TextStyle(
      color: Theme.of(context).colorScheme.error,
      fontSize: 12,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Room'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Guest Information
              Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Color(0xFFE1EAE2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Guest Information',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _nameController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Guest name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: validateName,
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Phone number',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: validatePhone,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Booking Preferences
              Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Color(0xFFE1EAE2)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Booking Preferences',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),

                      Center(
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_month),
                          label: Text(
                            checkIn == null
                                ? 'Choose check-in date'
                                : MaterialLocalizations.of(context)
                                      .formatShortDate(checkIn),
                          ),
                        ),
                      ),

                      AnimatedOpacity(
                        opacity: dateError == null ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6, left: 12),
                          child: Text(dateError ?? '', style: errorStyle),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text('Guests: ${_guests.round()}'),
                      Slider(
                        value: _guests,
                        min: 1,
                        max: 6,
                        divisions: 5,
                        label: _guests.round().toString(),
                        onChanged: (double value) {
                          setState(() => _guests = value);
                        },
                      ),

                      const SizedBox(height: 8),

                      const Text('Room Preference'),
                      const SizedBox(height: 8),

                      SegmentedButton<RoomPreference>(
                        segments: const [
                          ButtonSegment(
                            value: RoomPreference.single,
                            label: Text('Single'),
                          ),
                          ButtonSegment(
                            value: RoomPreference.double,
                            label: Text('Double'),
                          ),
                          ButtonSegment(
                            value: RoomPreference.family,
                            label: Text('Family'),
                          ),
                        ],
                        selected: {_room},
                        onSelectionChanged: (Set<RoomPreference> next) {
                          setState(() => _room = next.first);
                        },
                      ),

                      const SizedBox(height: 8),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Include breakfast'),
                        value: _breakfast,
                        onChanged: (bool value) {
                          setState(() => _breakfast = value);
                        },
                      ),

                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('I accept the hotel policy'),
                        value: _accepted,
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (bool? value) {
                          setState(() {
                            _accepted = value ?? false;
                            _policyError = null;
                          });
                        },
                      ),

                      AnimatedOpacity(
                        opacity: policyError == null ? 0.0 : 1.0,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(policyError ?? '', style: errorStyle),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Reserve Button
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  color: _isFormReady
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      disabledBackgroundColor: Colors.transparent,
                      foregroundColor: _isFormReady
                          ? Colors.white
                          : Colors.grey.shade600,
                      disabledForegroundColor: Colors.grey.shade600,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Reserve'),
                              AnimatedOpacity(
                                opacity: _isFormReady ? 1.0 : 0.0,
                                duration: const Duration(milliseconds: 300),
                                child: const Row(
                                  children: [
                                    SizedBox(width: 8),
                                    Icon(Icons.check_circle_outline),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
