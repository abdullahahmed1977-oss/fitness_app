# Fitness Pro 💪

A comprehensive fitness tracking application built with Flutter and Supabase.

## Features

- **User Authentication**: Email/password login with role-based access (Client/Coach)
- **Client Features**:
  - Profile management with avatar upload
  - Macro calculation (protein, carbs, fat)
  - Workout plan tracking with streak system
  - Nutrition logging with meal tracking
  - Coach linking via secure codes
- **Coach Features**:
  - Client management dashboard
  - Secure 6-digit coach codes
  - Client request approval/rejection

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (^3.12.1)
- Dart SDK
- Supabase account and project

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd fitness_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure environment variables**

   Copy the example environment file:
   ```bash
   cp .env.example .env
   ```

   Edit `.env` and add your Supabase credentials:
   ```env
   SUPABASE_URL=your_supabase_project_url
   SUPABASE_PUBLISHABLE_KEY=your_supabase_publishable_key
   ```

   ⚠️ **IMPORTANT**: Never commit the `.env` file to version control!

4. **Run the app**
   ```bash
   flutter run
   ```

## 🔐 Security

### Environment Variables

This app uses environment variables to securely manage Supabase credentials:

- **`.env`** - Contains actual secrets (gitignored)
- **`.env.example`** - Template file (committed to git)
- **`lib/core/config/env_config.dart`** - Configuration loader

### Authentication Persistence

The app automatically:
- Checks for existing sessions on startup
- Keeps users logged in between app restarts
- Listens to auth state changes
- Handles token refresh automatically
- Securely manages logout flow

## 📁 Project Structure

```
lib/
├── main.dart                           # App entry point
├── core/
│   └── config/
│       └── env_config.dart            # Environment configuration
└── presentation/
    └── auth/
        └── auth_state_handler.dart    # Auth state management
```

## 🗄️ Database Schema

The app uses Supabase (PostgreSQL) with the following tables:

- `profiles` - User profiles and settings
- `workout_plans` - Workout schedules
- `workout_days` - Individual workout days
- `exercises` - Exercise details
- `workout_logs` - Workout completion history
- `meals` - Nutrition tracking
- `coach_codes` - Coach identification codes
- `coach_clients` - Coach-client relationships

## 🔧 Configuration

### Supabase Setup

1. Create a new project at [supabase.com](https://supabase.com)
2. Set up the database tables (see Database Schema)
3. Configure Row Level Security (RLS) policies
4. Create a storage bucket named `avatars`
5. Copy your project URL and publishable key to `.env`

### Flutter Configuration

The app is configured in `pubspec.yaml` with these key dependencies:

- `supabase_flutter: ^2.14.1` - Supabase client
- `flutter_dotenv: ^5.1.0` - Environment variable management
- `image_picker: ^1.2.2` - Image selection

## 🧪 Testing

To run tests:
```bash
flutter test
```

## 📱 Building for Production

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

### Web
```bash
flutter build web --release
```

## 🛠️ Troubleshooting

### "Failed to load .env file" Error

Make sure:
1. `.env` file exists in the root directory
2. File contains both required variables
3. No extra spaces or quotes around values

### "Environment not configured" Error

Verify your `.env` file has:
```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_PUBLISHABLE_KEY=your-key-here
```

### Authentication Not Persisting

1. Check Supabase project settings
2. Ensure auth is enabled
3. Verify token expiry settings
4. Clear app data and retry

## 📄 License

This project is private and confidential.

## 🤝 Contributing

Please read CONTRIBUTING.md for details on our code of conduct and the process for submitting pull requests.

## 📞 Support

For support, email support@fitnessapp.com or open an issue in the repository.

---

**Built with ❤️ using Flutter and Supabase**

