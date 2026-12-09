
# Hotel Reservation App

[![CI](https://github.com/35KER/TMA3084_G02_104080_Hotel_Reservation_App/actions/workflows/ci.yml/badge.svg)](https://github.com/35KER/TMA3084_G02_104080_Hotel_Reservation_App/actions/workflows/ci.yml)

TMA3084 Software Engineering Laboratory, Lab 06, Lab 07 & Lab 08 (Group G02).

## Features

- User registration and login using Firebase Authentication
- Browse available hotel rooms
- Room booking with form validation
- View booking history and reservation details
- Hotel map with current location detection
- Find the nearest hotel
- Firebase integration for application data
- AI-powered assistance using Gemini

## Technologies Used

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- Firebase Realtime Database
- Firebase AI Logic (Gemini)

## Testing

- Unit and widget tests
- Integration testing for the hotel map flow
- Test coverage report generated using `flutter test --coverage`
- Coverage report includes line coverage for the application code
- Overall line coverage: **88.1%** (948/1076 lines), generated using LCOV.

## Remarks

- **API Key:** The `.env` file is excluded from the repository. Some features require a valid API key and Firebase configuration.
- **Firebase Configuration:** Firebase API keys in `google-services.json` and `firebase_options.dart` may trigger security scanner warnings. These are client-side configuration values and may result in false-positive alerts.
- **Security:** Firebase Security Rules and App Check are used to help protect the application. No Firebase service account keys or private credentials are included in the repository.
