# UniSara

UniSara is a Flutter chat application tailored for the University of Technology
Sarawak. It provides authenticated student-focused conversations, saved chat
history, and a backend service that handles chat requests securely.

## Overview

The system is split into two main parts:

- **Flutter app**: Mobile/web client for authentication, chat, profile settings,
  and saved conversation history.
- **Node.js backend**: Chat proxy service that keeps API keys out of the client
  app and applies request limits, daily quota control, and moderation checks.

Firebase is used for user authentication and per-user chat storage.

## Core Features

- Email and password registration/login
- Email verification before full account access
- Password reset
- Guest chat mode
- Saved per-user chat sessions
- Searchable chat history
- Rename and delete chats
- Editable display name
- Account deletion with chat cleanup
- Firestore security rules for user data isolation
- Backend-protected chat request handling

## Tech Stack

| Layer | Technology |
| --- | --- |
| Client | Flutter |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| Backend | Node.js, Express |
| Chat Provider | OpenAI API via backend proxy |

## Project Structure

```text
.
├── lib/                  # Flutter application source
├── assets/               # App images and icons
├── backend/              # Node.js chat proxy service
├── firestore.rules       # Firestore security rules
├── firestore.indexes.json
├── android/
├── ios/
├── web/
├── linux/
├── macos/
└── windows/
```

## Requirements

Before running the project, install and configure:

- Flutter SDK
- Node.js and npm
- Firebase project with Authentication and Cloud Firestore enabled
- OpenAI API key for the backend service

## Flutter App Setup

Install Flutter dependencies:

```bash
flutter pub get
```

Run the app with the backend URL:

```bash
flutter run \
  --dart-define=UNISARA_API_BASE_URL=http://localhost:3000 \
  --dart-define=FIREBASE_WEB_API_KEY=your_web_key_here \
  --dart-define=FIREBASE_ANDROID_API_KEY=your_android_key_here \
  --dart-define=FIREBASE_IOS_API_KEY=your_ios_key_here
```

For Android emulator:

```bash
flutter run \
  --dart-define=UNISARA_API_BASE_URL=http://10.0.2.2:3000 \
  --dart-define=FIREBASE_ANDROID_API_KEY=your_android_key_here
```

## Backend Setup

Install backend dependencies:

```bash
cd backend
npm install
```

Create the environment file:

```bash
copy .env.example .env
```

Set your backend API key in `backend/.env`:

```text
OPENAI_API_KEY=your_api_key_here
```

Start the backend:

```bash
npm start
```

Check that the backend is running:

```text
http://localhost:3000/healthz
```

## Firebase Setup

Enable these Firebase services:

- Firebase Authentication with email/password sign-in
- Cloud Firestore

Firebase API keys are passed with Flutter `--dart-define` values and should not
be committed to the repository. If you generate native Firebase files locally,
keep `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`,
and `macos/Runner/GoogleService-Info.plist` untracked.

Deploy Firestore rules and indexes:

```bash
firebase deploy --only firestore
```

Chat data is stored per user:

```text
users/{uid}/chats/{chatId}/messages/{messageId}
```

The included Firestore rules restrict users to their own chat data.

## Verification

Run Flutter checks:

```bash
flutter analyze
flutter test
flutter build apk
```

Run backend checks:

```bash
cd backend
npm audit --omit=dev
node --check server.js
```

## Security Notes

- API keys must only be stored in backend environment files.
- Do not commit `.env` files.
- The Flutter app communicates with the backend, not directly with the chat API.
- Firestore rules should be deployed before public testing.

## Repository Setup

Add your GitHub remote and push:

```bash
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO.git
git push -u origin main
```
