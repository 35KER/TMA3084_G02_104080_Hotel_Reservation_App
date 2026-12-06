// ignore_for_file: avoid_print

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';

import 'my_bookings_page.dart';
import 'ai_screen.dart';
import 'firebase_ai_service.dart';
import 'firebase_options.dart';
import 'home_screen.dart';
import 'booking_form_page.dart';
import 'validators.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await FirebaseAppCheck.instance.activate(
    providerAndroid: const AndroidDebugProvider(),
  );

  // Check Realtime Database
  db.ref('.info/connected').onValue.listen((event) {
    print('Realtime Database connected: ${event.snapshot.value}');
  });

  // Check Cloud Firestore
  try {
    await FirebaseFirestore.instance.collection('users').limit(1).get();
    print('Cloud Firestore connected successfully!');
  } catch (e) {
    print('Cloud Firestore connection failed: $e');
  }

  // Check Firebase Auth
  print(
    'Firebase Auth connected: ${FirebaseAuth.instance.currentUser != null}',
  );

  runApp(const HotelReservationApp());
}

final db = FirebaseDatabase.instanceFor(
  app: Firebase.app(),
  databaseURL:
      'https://tma3084-lab07-default-rtdb.asia-southeast1.firebasedatabase.app',
);

class HotelReservationApp extends StatelessWidget {
  const HotelReservationApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF7C9A83);

    return MaterialApp(
      title: 'Hotel Reservation',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F8F5),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD5E1D7)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: green, width: 2),
          ),
        ),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/booking': (context) => const BookingFormPage(),
        '/my-bookings': (context) => const MyBookingsPage(),
        '/ai': (context) => AiScreen(service: FirebaseAiService()),
      },
    );
  }
}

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
          const SizedBox(height: 18),
          child,
        ],
      ),
    ),
  );
}

// LOGIN AND REGISTER SCREEN
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirmPass = TextEditingController();

  bool _busy = false;
  bool _isRegistering = false;

  String? _emailError;
  String? _passError;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _confirmPass.dispose();
    super.dispose();
  }

  // Password validation
  String? _validatePassword(String? value) {
    final pass = value ?? '';

    if (pass.isEmpty) {
      return 'Please enter a password';
    }

    if (_isRegistering && pass.length < 6) {
      return 'Password is too weak. Use at least 6 characters.';
    }

    return null;
  }

  // Confirm password validation
  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != _pass.text) {
      return 'Passwords do not match';
    }

    return null;
  }

  // Switch between Login and Register
  void _toggleMode() {
    setState(() {
      _isRegistering = !_isRegistering;

      _emailError = null;
      _passError = null;

      _confirmPass.clear();
    });

    _formKey.currentState?.reset();
  }

  // Show error under the field
  void _fail(String message, {String? emailError, String? passError}) {
    if (!mounted) return;

    setState(() {
      _emailError = emailError;
      _passError = passError;
    });

    _formKey.currentState?.validate();

  }

  // Register button
  Future<void> _register() async {
    _emailError = null;
    _passError = null;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _email.text.trim(),
        password: _pass.text,
      );

      if (!mounted) return;

      Navigator.pushReplacementNamed(context, '/home');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        _fail(
          'The password provided is too weak.',
          passError: 'Password is too weak. Use at least 6 characters.',
        );
      } else if (e.code == 'email-already-in-use') {
        _fail(
          'The account already exists for that email.',
          emailError: 'An account already exists for this email.',
        );
      } else if (e.code == 'invalid-email') {
        _fail(
          'That email address is not valid.',
          emailError: 'Enter a valid email address',
        );
      } else {
        _fail('Register failed: ${e.message ?? e.code}');
      }
    } catch (e) {
      _fail('Something went wrong. Try again.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Login button
  Future<void> _login() async {
    _emailError = null;
    _passError = null;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _pass.text,
      );

      if (!mounted) return;

      Navigator.pushReplacementNamed(context, '/home');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-credential' ||
          e.code == 'user-not-found' ||
          e.code == 'wrong-password') {
        _fail(
          'Email or password is incorrect.',
          passError: 'Email or password is incorrect.',
        );
      } else {
        _fail('Login failed: ${e.message ?? e.code}');
      }
    } catch (e) {
      _fail('Something went wrong. Try again.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // Welcome banner
  Widget _welcomeBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFE5EFE6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: Color(0xFFDCE9DE),
            foregroundColor: Color(0xFF527A5B),
            child: Icon(Icons.hotel, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome to Hotel Reservation',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF365B3E),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Login or create an account to book your room.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: Color(0xFF526456),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isRegistering ? 'Register' : 'Login'),
        backgroundColor: Theme.of(context).colorScheme.surface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _welcomeBanner(context),
            const SizedBox(height: 16),

            Form(
              key: _formKey,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) {
                  return SizeTransition(
                    sizeFactor: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey(_isRegistering),
                  child: sectionCard(
                    context,
                    _isRegistering ? 'Create Account' : 'Account',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Email field
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: const InputDecoration(
                            hintText: 'Email address',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          onChanged: (_) {
                            _emailError = null;
                          },
                          validator: (value) =>
                              _emailError ?? validateEmail(value),
                        ),

                        const SizedBox(height: 14),

                        // Password field
                        TextFormField(
                          controller: _pass,
                          obscureText: true,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          decoration: const InputDecoration(
                            hintText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          onChanged: (_) {
                            _passError = null;
                          },
                          validator: (value) =>
                              _passError ?? _validatePassword(value),
                        ),

                        // Confirm password (Register only)
                        if (_isRegistering) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmPass,
                            obscureText: true,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            decoration: const InputDecoration(
                              hintText: 'Confirm Password',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: _validateConfirmPassword,
                          ),
                        ],

                        const SizedBox(height: 22),

                        // Login or Register button
                        FilledButton(
                          onPressed: _busy
                              ? null
                              : (_isRegistering ? _register : _login),
                          child: _busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(_isRegistering ? 'Register' : 'Login'),
                        ),

                        const SizedBox(height: 10),

                        // Switch form button
                        TextButton(
                          onPressed: _busy ? null : _toggleMode,
                          child: Text(
                            _isRegistering
                                ? 'Already have an account? Login'
                                : 'New user? Create an account',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
