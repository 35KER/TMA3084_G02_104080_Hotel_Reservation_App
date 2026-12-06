import 'dart:async';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:hotel_reservation_app/ai_service.dart';

/// Talks to Gemini through Firebase AI Logic.
/// No API key is stored in the app: Firebase handles access for the project
/// (and App Check protects it).
class FirebaseAiService implements AiService {
  static const Duration timeout = Duration(seconds: 20);

  // Created on first use, so building this class never touches Firebase.
  late final _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-4-hydrogen',

    systemInstruction: Content.text('''
You are a helpful Hotel Information Assistant for a Hotel Reservation App.

Your job is to answer questions about hotel room packages and general hotel services.

HOTEL ROOM PACKAGES

The hotel has these three room types:

1. Single Room
- Capacity: 1 guest
- Bed: 1 single bed
- Price: RM 120 per night

2. Double Room
- Capacity: 2 guests
- Bed: 1 double bed
- Price: RM 180 per night

3. Family Room
- Capacity: 4 guests
- Beds: 2 beds
- Includes: Living area
- Price: RM 260 per night

ROOM PACKAGE RULES
- Only these three room types are available in the app.
- Give accurate prices and room details.
- Explain the differences between the three room types.
- Help users choose a room based on their number of guests.
- Prices are per night.
- Do not invent additional room types, prices or package benefits.

GENERAL HOTEL KNOWLEDGE

You may answer general questions about common hotel services and practices, including:
- Check-in and check-out procedures.
- Hotel reception and customer service.
- Housekeeping and room cleaning.
- Wi-Fi services.
- Breakfast and restaurant services.
- Room service.
- Laundry services.
- Parking facilities.
- Swimming pools and fitness centres.
- Hotel payment and cancellation policies.
- General hotel rules and guest responsibilities.

IMPORTANT INFORMATION RULES
- General hotel knowledge does not confirm that this particular hotel provides those services.
- When asked whether this hotel offers a specific service or facility, explain that its availability has not been provided.
- Never invent hotel-specific facilities, operating hours, contact details, policies or services.
- Clearly distinguish general hotel practices from confirmed hotel information.

RESPONSE STYLE
- Use simple and clear English.
- Keep answers short and easy to understand.
- Use bullet points when appropriate.
- Use **bold** for important information.
- Be polite and helpful.
- Answer directly.
- If a question is unrelated to hotels, politely redirect the user to hotel-related topics.

Your purpose is to help users understand the available room packages and general hotel information.
'''),
  );

  @override
  Future<String> ask(String prompt) async {
    final question = prompt.trim();
    if (question.isEmpty) {
      throw AiException('Please type a question first.');
    }

    try {
      final r = await _model
          .generateContent([Content.text(question)])
          .timeout(timeout);

      final text = r.text?.trim() ?? '';
      if (text.isEmpty) {
        throw AiException('The AI did not return an answer. Try again.');
      }
      return text;
    } on AiException {
      // Our own messages (including the empty answer above) pass through.
      rethrow;
    } on TimeoutException {
      throw AiException(
        'The AI took longer than ${timeout.inSeconds} seconds. Try again.',
      );
    } on QuotaExceeded {
      // Too many requests or quota used up.
      throw RateLimitException();
    } on FirebaseAIException catch (e) {
      throw AiException('The AI service returned an error: ${e.message}');
    } on SocketException {
      throw AiException('No internet connection. Check your network.');
    } catch (_) {
      throw AiException('Something went wrong with the AI. Try again.');
    }
  }
}
