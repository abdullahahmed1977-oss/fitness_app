import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';

/// Handles authentication state and navigation
/// 
/// This widget:
/// - Checks for existing auth session on startup
/// - Listens to auth state changes (login/logout)
/// - Auto-navigates to appropriate screen based on user role
/// - Shows loading while checking session
class AuthStateHandler extends StatefulWidget {
  const AuthStateHandler({super.key});

  @override
  State<AuthStateHandler> createState() => _AuthStateHandlerState();
}

class _AuthStateHandlerState extends State<AuthStateHandler> {
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkSession();
    _listenToAuthChanges();
  }

  /// Check if user has an existing session
  Future<void> _checkSession() async {
    try {
      final session = supabase.auth.currentSession;
      
      if (session != null) {
        // User is already logged in, navigate to home
        await _navigateToHome(session.user.id);
      } else {
        // No session, stay on login page
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to check session: $e';
        _isLoading = false;
      });
    }
  }

  /// Listen to authentication state changes
  void _listenToAuthChanges() {
    supabase.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final session = data.session;

      if (event == AuthChangeEvent.signedIn && session != null) {
        // User just logged in
        _navigateToHome(session.user.id);
      } else if (event == AuthChangeEvent.signedOut) {
        // User just logged out, navigate to login
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => LoginPage()),
            (route) => false,
          );
        }
      } else if (event == AuthChangeEvent.tokenRefreshed) {
        // Token was refreshed, session is still valid
        debugPrint('Auth token refreshed');
      }
    });
  }

  /// Navigate to appropriate home screen based on user role
  Future<void> _navigateToHome(String userId) async {
    try {
      // Fetch user profile to determine role
      final profile = await supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();

      if (!mounted) return;

      // Navigate based on role
      Widget homePage;
      if (profile['role'] == 'coach') {
        homePage = CoachPage();
      } else {
        homePage = ClientHomePage(
          userId: userId,
          username: profile['username'] ?? 'User',
        );
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => homePage),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load profile: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      // Show loading screen while checking session
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.fitness_center, color: Colors.orange, size: 80),
              SizedBox(height: 24),
              Text(
                'Fitness Pro',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 40),
              CircularProgressIndicator(color: Colors.orange),
              SizedBox(height: 16),
              Text(
                'Loading...',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      // Show error screen with retry option
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: Colors.red, size: 80),
                SizedBox(height: 24),
                Text(
                  'Connection Error',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 32),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    minimumSize: Size(200, 50),
                  ),
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _errorMessage = null;
                    });
                    _checkSession();
                  },
                  child: Text(
                    'Retry',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
                SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _errorMessage = null;
                      _isLoading = false;
                    });
                  },
                  child: Text(
                    'Go to Login',
                    style: TextStyle(color: Colors.orange),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // No session found, show login page
    return LoginPage();
  }
}
