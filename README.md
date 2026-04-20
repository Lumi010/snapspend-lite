# SnapSpend Lite

SnapSpend Lite is a simple Flutter expense tracker built as a MAGD semester project while learning mobile app development.

## Features

- Add, edit, and delete expense records
- Search expenses by note
- Filter expenses by category
- Track weekly and monthly spending
- Set a monthly budget with an alert after 80% usage
- View category-wise spending analytics
- Save data locally using SharedPreferences

## Tech Stack

- Flutter
- Dart
- SharedPreferences
- Intl package

## Project Structure

```text
lib/
  main.dart
  models/
    expense.dart
  screens/
    home_page.dart
  services/
    expense_storage.dart
```

## Run The Project

```powershell
flutter pub get
flutter run -d edge
```

## About

This project was created for a MAGD semester assignment. The main goal was to practice Flutter basics such as StatefulWidget, forms, validation, local storage, list views, navigation, and simple analytics.
