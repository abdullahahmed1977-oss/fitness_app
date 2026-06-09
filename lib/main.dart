import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'core/config/env_config.dart';
import 'presentation/auth/auth_state_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables from .env file
  await EnvConfig.load();
  
  // Validate configuration
  EnvConfig.validate();
  
  // Initialize Supabase with environment variables
  await Supabase.initialize(
    url: EnvConfig.supabaseUrl,
    publishableKey: EnvConfig.supabaseKey,
  );
  
  runApp(const FitnessApp());
}

final supabase = Supabase.instance.client;

class FitnessApp extends StatelessWidget {
  const FitnessApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fitness App',
      debugShowCheckedModeBanner: false,
      home: const AuthStateHandler(), // Changed from LoginPage to AuthStateHandler
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final usernameController = TextEditingController();
  final loginController = TextEditingController();
  bool isLogin = true;
  bool isLoading = false;
  String selectedRole = 'client';

  void toggle() => setState(() => isLogin = !isLogin);

  Future<void> handleAuth() async {
    setState(() => isLoading = true);
    try {
      if (isLogin) {
        String loginInput = loginController.text.trim();
        String email = loginInput;
        if (!loginInput.contains('@')) {
          final res = await supabase.from('profiles').select('email')
            .eq('username', loginInput).single();
          email = res['email'];
        }
        final res = await supabase.auth.signInWithPassword(
          email: email, password: passwordController.text.trim());
        if (res.user != null && mounted) {
          final profile = await supabase.from('profiles')
            .select().eq('id', res.user!.id).single();
          if (mounted) {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) =>
              profile['role'] == 'coach' ? CoachPage() :
              ClientHomePage(userId: res.user!.id, username: profile['username'])));
          }
        }
      } else {
        String username = usernameController.text.trim().toLowerCase();
        if (username.isEmpty || emailController.text.trim().isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Please fill all fields.')));
          }
          setState(() => isLoading = false);
          return;
        }
        final existing = await supabase.from('profiles')
          .select('id').eq('username', username);
        if (existing.isNotEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Username already taken.')));
          }
          setState(() => isLoading = false);
          return;
        }
        final res = await supabase.auth.signUp(
          email: emailController.text.trim(),
          password: passwordController.text.trim());
        if (res.user != null) {
          await Future.delayed(Duration(seconds: 2));
          await supabase.from('profiles').insert({
            'id': res.user!.id, 'username': username,
            'email': emailController.text.trim(), 'role': selectedRole,
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Account created! Please login.')));
            setState(() => isLogin = true);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')));
      }
    }
    if (mounted) setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: Column(children: [
          SizedBox(height: 80),
          Icon(Icons.fitness_center, color: Colors.orange, size: 80),
          SizedBox(height: 16),
          Text('Fitness Pro', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          SizedBox(height: 40),
          if (isLogin) ...[
            buildInput(loginController, 'Username or Email', Icons.person),
            SizedBox(height: 12),
            buildInput(passwordController, 'Password', Icons.lock, isPassword: true),
          ] else ...[
            buildUsernameInput(),
            SizedBox(height: 12),
            buildInput(emailController, 'Email', Icons.email),
            SizedBox(height: 12),
            buildInput(passwordController, 'Password', Icons.lock, isPassword: true),
            SizedBox(height: 16),
            Text('I am a:', style: TextStyle(color: Colors.grey)),
            SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              RoleButton(label: 'Client', selected: selectedRole == 'client',
                onTap: () => setState(() => selectedRole = 'client')),
              SizedBox(width: 12),
              RoleButton(label: 'Coach', selected: selectedRole == 'coach',
                onTap: () => setState(() => selectedRole = 'coach')),
            ]),
            if (selectedRole == 'coach') ...[
              SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange)),
                child: Text(
                  'Coach accounts require approval. After signup you will be contacted via WhatsApp.',
                  style: TextStyle(color: Colors.orange, fontSize: 13),
                  textAlign: TextAlign.center)),
            ],
          ],
          SizedBox(height: 24),
          SizedBox(
            width: double.infinity, height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: isLoading ? null : handleAuth,
              child: isLoading
                ? CircularProgressIndicator(color: Colors.white)
                : Text(isLogin ? 'Login' : 'Sign Up',
                    style: TextStyle(fontSize: 18, color: Colors.white)))),
          SizedBox(height: 16),
          TextButton(
            onPressed: toggle,
            child: Text(
              isLogin ? "Don't have an account? Sign Up" : "Already have an account? Login",
              style: TextStyle(color: Colors.orange))),
        ]),
      ),
    );
  }

  Widget buildUsernameInput() {
    return TextField(
      controller: usernameController,
      style: TextStyle(color: Colors.white),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-z0-9_]'))],
      onChanged: (val) {
        usernameController.value = usernameController.value.copyWith(
          text: val.toLowerCase(),
          selection: TextSelection.collapsed(offset: val.length));
      },
      decoration: InputDecoration(
        hintText: 'Username (lowercase + numbers only)',
        hintStyle: TextStyle(color: Colors.grey),
        prefixIcon: Icon(Icons.alternate_email, color: Colors.orange),
        filled: true, fillColor: Colors.grey[900],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
    );
  }

  Widget buildInput(TextEditingController controller, String hint, IconData icon, {bool isPassword = false}) {
    return TextField(
      controller: controller, obscureText: isPassword,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: Colors.grey),
        prefixIcon: Icon(icon, color: Colors.orange),
        filled: true, fillColor: Colors.grey[900],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
    );
  }
}

class RoleButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const RoleButton({super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.orange : Colors.grey[900],
          borderRadius: BorderRadius.circular(12)),
        child: Text(label, style: TextStyle(color: Colors.white, fontSize: 16))),
    );
  }
}

class ClientHomePage extends StatefulWidget {
  final String userId;
  final String username;
  const ClientHomePage({super.key, required this.userId, required this.username});

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {
  int currentTab = 0;
  Map<String, dynamic> profileData = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final data = await supabase.from('profiles')
        .select().eq('id', widget.userId).single();
      if (mounted) setState(() { profileData = data; isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    await supabase.from('profiles').update(updates).eq('id', widget.userId);
    await loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.orange)));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: IndexedStack(
        index: currentTab,
        children: [
          ProfileTab(userId: widget.userId, username: widget.username,
            profileData: profileData, onUpdate: updateProfile),
          WorkoutTab(userId: widget.userId),
          NutritionTab(userId: widget.userId, profileData: profileData),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.grey[900],
        selectedItemColor: Colors.orange,
        unselectedItemColor: Colors.grey,
        currentIndex: currentTab,
        onTap: (i) => setState(() => currentTab = i),
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.fitness_center), label: 'Workout'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: 'Nutrition'),
        ],
      ),
    );
  }
}

class ProfileTab extends StatefulWidget {
  final String userId;
  final String username;
  final Map<String, dynamic> profileData;
  final Function(Map<String, dynamic>) onUpdate;
  const ProfileTab({super.key, required this.userId, required this.username,
    required this.profileData, required this.onUpdate});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late TextEditingController weightController;
  late TextEditingController heightController;
  final coachCodeController = TextEditingController();
  double protein = 0, carbs = 0, fat = 0;
  bool calculated = false, isSaving = false, isUploadingImage = false, isLinking = false;
  String? avatarUrl;

  @override
  void initState() {
    super.initState();
    weightController = TextEditingController(text: widget.profileData['weight']?.toString() ?? '');
    heightController = TextEditingController(text: widget.profileData['height']?.toString() ?? '');
    avatarUrl = widget.profileData['avatar_url'];
    if (widget.profileData['protein'] != null) {
      protein = (widget.profileData['protein'] as num).toDouble();
      carbs = (widget.profileData['carbs'] as num).toDouble();
      fat = (widget.profileData['fat'] as num).toDouble();
      calculated = true;
    }
  }

  Future<void> pickAndUploadImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;
    setState(() => isUploadingImage = true);
    try {
      final file = File(picked.path);
      final fileName = '${widget.userId}.jpg';
      await supabase.storage.from('avatars').upload(fileName, file,
        fileOptions: FileOptions(upsert: true));
      final url = supabase.storage.from('avatars').getPublicUrl(fileName);
      await widget.onUpdate({'avatar_url': url});
      setState(() => avatarUrl = url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo updated!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')));
      }
    }
    if (mounted) setState(() => isUploadingImage = false);
  }

  void calculate() {
    double weight = double.tryParse(weightController.text) ?? 0;
    if (weight > 0) {
      setState(() {
        protein = weight * 2;
        carbs = weight * 5;
        fat = (protein * 4 + carbs * 4) * 0.1 / 9;
        calculated = true;
      });
    }
  }

  Future<void> saveProfile() async {
    setState(() => isSaving = true);
    await widget.onUpdate({
      'weight': double.tryParse(weightController.text) ?? 0,
      'height': double.tryParse(heightController.text) ?? 0,
      'protein': protein, 'carbs': carbs, 'fat': fat,
    });
    if (mounted) {
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profile saved!')));
    }
  }

  Widget _buildCoachCodeInput() {
    return Column(children: [
      TextField(
        controller: coachCodeController,
        keyboardType: TextInputType.number,
        style: TextStyle(color: Colors.white),
        maxLength: 6,
        decoration: InputDecoration(
          hintText: 'Enter 6-digit coach code',
          hintStyle: TextStyle(color: Colors.grey),
          prefixIcon: Icon(Icons.tag, color: Colors.orange),
          counterStyle: TextStyle(color: Colors.grey),
          filled: true, fillColor: Colors.grey[900],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
      ),
      SizedBox(height: 8),
      SizedBox(
        width: double.infinity, height: 50,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: isLinking ? null : () async {
            if (coachCodeController.text.length != 6) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Please enter a valid 6-digit code.')));
              return;
            }
            setState(() => isLinking = true);
            try {
              final codeData = await supabase.from('coach_codes')
                .select().eq('code', coachCodeController.text).single();
              final coachId = codeData['coach_id'];
              final existing = await supabase.from('coach_clients')
                .select().eq('coach_id', coachId).eq('client_id', widget.userId);
              if (existing.isNotEmpty) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Request already sent!')));
                }
                setState(() => isLinking = false);
                return;
              }
              await supabase.from('coach_clients').insert({
                'coach_id': coachId,
                'client_id': widget.userId,
                'status': 'pending',
              });
              await widget.onUpdate({'linked_coach_id': coachId});
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Request sent! Waiting for coach approval.')));
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Invalid code. Try again.')));
              }
            }
            if (mounted) setState(() => isLinking = false);
          },
          child: isLinking ? CircularProgressIndicator(color: Colors.white)
            : Text('Connect to Coach', style: TextStyle(fontSize: 16, color: Colors.white)))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: Text('Profile', style: TextStyle(color: Colors.white)),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await supabase.auth.signOut();
              // Navigation handled automatically by AuthStateHandler
            }),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(children: [
          GestureDetector(
            onTap: pickAndUploadImage,
            child: Stack(children: [
              CircleAvatar(
                radius: 60, backgroundColor: Colors.orange,
                backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl!) : null,
                child: avatarUrl == null ? Icon(Icons.person, size: 70, color: Colors.white) : null),
              if (isUploadingImage)
                Positioned.fill(child: CircleAvatar(
                  radius: 60, backgroundColor: Colors.black54,
                  child: CircularProgressIndicator(color: Colors.orange))),
              Positioned(bottom: 0, right: 0, child: CircleAvatar(
                backgroundColor: Colors.white, radius: 18,
                child: Icon(Icons.camera_alt, size: 18, color: Colors.orange))),
            ]),
          ),
          SizedBox(height: 12),
          Text(widget.username, style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(20)),
            child: Text('@${widget.username}', style: TextStyle(color: Colors.white, fontSize: 14))),
          SizedBox(height: 24),
          buildInput(weightController, 'Weight (kg)', Icons.monitor_weight, isNumber: true),
          SizedBox(height: 12),
          buildInput(heightController, 'Height (cm)', Icons.height, isNumber: true),
          SizedBox(height: 16),
          SizedBox(
            width: double.infinity, height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: calculate,
              child: Text('Calculate Macros', style: TextStyle(fontSize: 16, color: Colors.white)))),
          if (calculated) ...[
            SizedBox(height: 20),
            Text('Daily Macros', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              MacroCard(label: 'Protein', value: '${protein.toStringAsFixed(0)}g', color: Colors.red),
              MacroCard(label: 'Carbs', value: '${carbs.toStringAsFixed(0)}g', color: Colors.orange),
              MacroCard(label: 'Fat', value: '${fat.toStringAsFixed(0)}g', color: Colors.yellow),
            ]),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: isSaving ? null : saveProfile,
                child: isSaving ? CircularProgressIndicator(color: Colors.white)
                  : Text('Save Profile', style: TextStyle(fontSize: 16, color: Colors.white)))),
          ],
          SizedBox(height: 24),
          Divider(color: Colors.grey[800]),
          SizedBox(height: 16),
          Text('Link to Coach', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Enter your coach code to connect', style: TextStyle(color: Colors.grey, fontSize: 14)),
          SizedBox(height: 12),
          widget.profileData['linked_coach_id'] != null
            ? Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.green[900], borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green)),
                child: Row(children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 12),
                  Text('Connected to a coach!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ]))
            : _buildCoachCodeInput(),
        ]),
      ),
    );
  }

  Widget buildInput(TextEditingController controller, String hint, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: Colors.grey),
        prefixIcon: Icon(icon, color: Colors.orange),
        filled: true, fillColor: Colors.grey[900],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
    );
  }
}

class WorkoutTab extends StatefulWidget {
  final String userId;
  const WorkoutTab({super.key, required this.userId});

  @override
  State<WorkoutTab> createState() => _WorkoutTabState();
}

class _WorkoutTabState extends State<WorkoutTab> {
  Map<String, dynamic>? activePlan;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadPlan();
  }

  Future<void> loadPlan() async {
    try {
      final plans = await supabase.from('workout_plans')
        .select().eq('user_id', widget.userId).eq('status', 'active');
      if (mounted) {
        setState(() {
          activePlan = plans.isNotEmpty ? plans.first : null;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.orange)));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: Text('Workout', style: TextStyle(color: Colors.white)),
        automaticallyImplyLeading: false,
        actions: [
          if (activePlan != null)
            IconButton(
              icon: Icon(Icons.settings, color: Colors.white),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(
                  builder: (_) => WorkoutSetupPage(userId: widget.userId)));
                loadPlan();
              }),
        ],
      ),
      body: activePlan == null ? _buildNoplan() : _buildActivePlan(),
    );
  }

  Widget _buildNoplan() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.fitness_center, color: Colors.orange, size: 80),
          SizedBox(height: 20),
          Text('No workout plan yet!',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Setup your workout program to get started.',
            style: TextStyle(color: Colors.grey, fontSize: 16), textAlign: TextAlign.center),
          SizedBox(height: 32),
          SizedBox(
            width: double.infinity, height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(
                  builder: (_) => WorkoutSetupPage(userId: widget.userId)));
                loadPlan();
              },
              child: Text('Setup My Workout', style: TextStyle(fontSize: 18, color: Colors.white)))),
        ]),
      ),
    );
  }

  Widget _buildActivePlan() {
    int currentDay = activePlan!['current_day'] ?? 1;
    int restEvery = activePlan!['rest_every'] ?? 3;
    int streak = activePlan!['streak'] ?? 0;
    bool isRestDay = currentDay % (restEvery + 1) == 0;

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text('Day $currentDay', style: TextStyle(color: Colors.white, fontSize: 16)),
              Text('Current', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ])),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Row(children: [
                Text('🔥', style: TextStyle(fontSize: 20)),
                SizedBox(width: 4),
                Text('$streak', style: TextStyle(color: Colors.orange, fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
              Text('Streak', style: TextStyle(color: Colors.grey, fontSize: 12)),
            ])),
        ]),
        SizedBox(height: 20),
        if (isRestDay) _buildRestDay()
        else Expanded(child: _buildWorkoutDay(currentDay, activePlan!['id'])),
      ]),
    );
  }

  Widget _buildRestDay() {
    return Expanded(
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('😴', style: TextStyle(fontSize: 80)),
          SizedBox(height: 16),
          Text('Rest Day!', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Recover and come back stronger 💪', style: TextStyle(color: Colors.grey, fontSize: 16)),
          SizedBox(height: 32),
          SizedBox(
            width: 200, height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () async {
                await supabase.from('workout_plans').update({
                  'current_day': (activePlan!['current_day'] ?? 1) + 1,
                }).eq('id', activePlan!['id']);
                loadPlan();
              },
              child: Text('Next Day ➡️', style: TextStyle(color: Colors.white, fontSize: 16)))),
        ]),
      ),
    );
  }

  Widget _buildWorkoutDay(int currentDay, String planId) {
    return FutureBuilder(
      future: supabase.from('workout_days')
        .select('*, exercises(*)')
        .eq('plan_id', planId)
        .eq('day_number', ((currentDay - 1) % (activePlan!['rest_every'] ?? 3)) + 1),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator(color: Colors.orange));
        final days = snapshot.data as List;
        if (days.isEmpty) {
          return Center(child: Text('No exercises for this day yet!',
          style: TextStyle(color: Colors.grey, fontSize: 16)));
        }
        final day = days.first;
        final exercises = day['exercises'] as List? ?? [];
        final muscles = (day['muscles'] as List?)?.join(' + ') ?? '';

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: double.infinity, padding: EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
            child: Text('Today: $muscles',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center)),
          SizedBox(height: 16),
          Text('Exercises', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: exercises.length,
              itemBuilder: (context, i) {
                final ex = exercises[i];
                return ExerciseCard(
                  name: ex['name'], sets: ex['sets'] ?? '',
                  reps: ex['reps'] ?? '',
                  weight: (ex['weight'] as num?)?.toDouble() ?? 0,
                  imageUrl: ex['image_url'], exerciseId: ex['id']);
              },
            ),
          ),
          SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green,
                  minimumSize: Size(double.infinity, 50)),
                onPressed: () async {
                  await supabase.from('workout_logs').insert({
                    'user_id': widget.userId, 'plan_id': activePlan!['id'],
                    'day_number': currentDay, 'completed': true,
                  });
                  await supabase.from('workout_plans').update({
                    'current_day': currentDay + 1,
                    'streak': (activePlan!['streak'] ?? 0) + 1,
                  }).eq('id', activePlan!['id']);
                  loadPlan();
                },
                child: Text('✅ Done!', style: TextStyle(color: Colors.white, fontSize: 16)))),
            SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, minimumSize: Size(50, 50)),
              onPressed: () => _showMissedDialog(),
              child: Icon(Icons.close, color: Colors.white)),
          ]),
        ]);
      },
    );
  }

  void _showMissedDialog() {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text('Missed workout?', style: TextStyle(color: Colors.white)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('What do you want to do?', style: TextStyle(color: Colors.grey)),
          SizedBox(height: 12),
          TextField(
            controller: reasonController,
            style: TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Reason (sick, travel...)',
              hintStyle: TextStyle(color: Colors.grey),
              filled: true, fillColor: Colors.grey[800],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await supabase.from('workout_logs').insert({
                'user_id': widget.userId, 'plan_id': activePlan!['id'],
                'day_number': activePlan!['current_day'], 'completed': false,
                'missed_reason': reasonController.text,
              });
              await supabase.from('workout_plans').update({
                'current_day': (activePlan!['current_day'] ?? 1) + 1, 'streak': 0,
              }).eq('id', activePlan!['id']);
              loadPlan();
            },
            child: Text('Continue ➡️', style: TextStyle(color: Colors.orange))),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await supabase.from('workout_logs').insert({
                'user_id': widget.userId, 'plan_id': activePlan!['id'],
                'day_number': activePlan!['current_day'], 'completed': false,
                'missed_reason': reasonController.text,
              });
              await supabase.from('workout_plans').update({
                'current_day': 1, 'streak': 0,
              }).eq('id', activePlan!['id']);
              loadPlan();
            },
            child: Text('Restart 🔄', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}

class ExerciseCard extends StatefulWidget {
  final String name, sets, reps;
  final double weight;
  final String? imageUrl;
  final String exerciseId;
  const ExerciseCard({super.key, required this.name, required this.sets, required this.reps,
    required this.weight, this.imageUrl, required this.exerciseId});

  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  bool done = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => done = !done),
      child: Container(
        margin: EdgeInsets.only(bottom: 10),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: done ? Colors.green[900] : Colors.grey[900],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: done ? Colors.green : Colors.transparent)),
        child: Row(children: [
          Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? Colors.green : Colors.grey, size: 28),
          SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.name, style: TextStyle(
              color: done ? Colors.green : Colors.white, fontSize: 16, fontWeight: FontWeight.bold,
              decoration: done ? TextDecoration.lineThrough : null)),
            SizedBox(height: 4),
            Text('${widget.sets} sets × ${widget.reps} reps | ${widget.weight}kg',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          ])),
          if (widget.imageUrl != null)
            ClipRRect(borderRadius: BorderRadius.circular(8),
              child: Image.network(widget.imageUrl!, width: 50, height: 50, fit: BoxFit.cover)),
        ]),
      ),
    );
  }
}

class WorkoutSetupPage extends StatefulWidget {
  final String userId;
  const WorkoutSetupPage({super.key, required this.userId});

  @override
  State<WorkoutSetupPage> createState() => _WorkoutSetupPageState();
}

class _WorkoutSetupPageState extends State<WorkoutSetupPage> {
  int restEvery = 3;
  int totalDays = 3;
  int currentSetupDay = 1;
  String? planId;
  bool isSaving = false;

  final muscleOptions = ['Chest', 'Back', 'Legs', 'Shoulder', 'Bicep', 'Tricep', 'Abs', 'Glutes', 'Calves'];
  List<List<String>> selectedMuscles = [];
  List<List<Map<String, dynamic>>> exercises = [];

  @override
  void initState() {
    super.initState();
    _initDays();
  }

  void _initDays() {
    selectedMuscles = List.generate(totalDays, (_) => []);
    exercises = List.generate(totalDays, (_) => []);
  }

  Future<void> savePlan() async {
    setState(() => isSaving = true);
    try {
      await supabase.from('workout_plans')
        .update({'status': 'inactive'}).eq('user_id', widget.userId);
      final plan = await supabase.from('workout_plans').insert({
        'user_id': widget.userId, 'rest_every': restEvery,
        'current_day': 1, 'streak': 0, 'status': 'active',
      }).select().single();
      planId = plan['id'];
      for (int i = 0; i < totalDays; i++) {
        final day = await supabase.from('workout_days').insert({
          'plan_id': planId, 'day_number': i + 1,
          'muscles': selectedMuscles[i], 'day_name': 'Day ${i + 1}',
        }).select().single();
        for (final ex in exercises[i]) {
          await supabase.from('exercises').insert({
            'day_id': day['id'], 'name': ex['name'],
            'sets': ex['sets'], 'reps': ex['reps'],
            'weight': ex['weight'] ?? 0, 'image_url': ex['image_url'],
          });
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Workout plan saved! 💪')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    if (mounted) setState(() => isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: Text('Setup Workout', style: TextStyle(color: Colors.white)),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Rest day every:', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [2, 3, 4].map((n) => GestureDetector(
              onTap: () => setState(() => restEvery = n),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: restEvery == n ? Colors.orange : Colors.grey[900],
                  borderRadius: BorderRadius.circular(12)),
                child: Text('$n days', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)))
            )).toList()),
          SizedBox(height: 24),
          Text('Number of training days:', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [2, 3, 4, 5, 6].map((n) => GestureDetector(
              onTap: () => setState(() { totalDays = n; _initDays(); currentSetupDay = 1; }),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: totalDays == n ? Colors.orange : Colors.grey[900],
                  borderRadius: BorderRadius.circular(12)),
                child: Text('$n', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)))
            )).toList()),
          SizedBox(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(totalDays, (i) => GestureDetector(
              onTap: () => setState(() => currentSetupDay = i + 1),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: currentSetupDay == i + 1 ? Colors.orange : Colors.grey[900],
                  borderRadius: BorderRadius.circular(10)),
                child: Text('D${i + 1}', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))
            ))),
          SizedBox(height: 20),
          Text('Day $currentSetupDay — Select muscles:',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8,
            children: muscleOptions.map((m) {
              final selected = selectedMuscles[currentSetupDay - 1].contains(m);
              return GestureDetector(
                onTap: () => setState(() {
                  if (selected) {
                    selectedMuscles[currentSetupDay - 1].remove(m);
                  } else {
                    selectedMuscles[currentSetupDay - 1].add(m);
                  }
                }),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? Colors.orange : Colors.grey[900],
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(m, style: TextStyle(color: Colors.white))));
            }).toList()),
          SizedBox(height: 20),
          Text('Day $currentSetupDay — Exercises:',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          ...exercises[currentSetupDay - 1].asMap().entries.map((entry) {
            final i = entry.key;
            final ex = entry.value;
            return Container(
              margin: EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(ex['name'], style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  Text('${ex['sets']} sets × ${ex['reps']} reps | ${ex['weight']}kg',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
                ])),
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red, size: 20),
                  onPressed: () => setState(() => exercises[currentSetupDay - 1].removeAt(i))),
              ]),
            );
          }),
          SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.orange),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () => _showAddExerciseDialog(),
            icon: Icon(Icons.add, color: Colors.orange),
            label: Text('Add Exercise', style: TextStyle(color: Colors.orange))),
          SizedBox(height: 32),
          SizedBox(
            width: double.infinity, height: 50,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: isSaving ? null : savePlan,
              child: isSaving ? CircularProgressIndicator(color: Colors.white)
                : Text('Save Plan 💪', style: TextStyle(fontSize: 18, color: Colors.white)))),
        ]),
      ),
    );
  }

  void _showAddExerciseDialog() {
    final nameController = TextEditingController();
    final setsController = TextEditingController(text: '3');
    final repsController = TextEditingController(text: '10');
    final weightController = TextEditingController(text: '0');
    String? imageUrl;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: Text('Add Exercise', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _dialogInput(nameController, 'Exercise name'),
              SizedBox(height: 8),
              Row(children: [
                Expanded(child: _dialogInput(setsController, 'Sets', isNumber: true)),
                SizedBox(width: 8),
                Expanded(child: _dialogInput(repsController, 'Reps', isNumber: true)),
              ]),
              SizedBox(height: 8),
              _dialogInput(weightController, 'Weight (kg)', isNumber: true),
              SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.orange)),
                onPressed: () async {
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
                  if (picked != null) {
                    final file = File(picked.path);
                    final fileName = 'ex_${DateTime.now().millisecondsSinceEpoch}.jpg';
                    await supabase.storage.from('avatars').upload(fileName, file,
                      fileOptions: FileOptions(upsert: true));
                    final url = supabase.storage.from('avatars').getPublicUrl(fileName);
                    setDialogState(() => imageUrl = url);
                  }
                },
                icon: Icon(Icons.image, color: Colors.orange),
                label: Text(imageUrl != null ? 'Image Added ✅' : 'Add Image (optional)',
                  style: TextStyle(color: Colors.orange))),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  setState(() {
                    exercises[currentSetupDay - 1].add({
                      'name': nameController.text, 'sets': setsController.text,
                      'reps': repsController.text,
                      'weight': double.tryParse(weightController.text) ?? 0,
                      'image_url': imageUrl,
                    });
                  });
                  Navigator.pop(context);
                }
              },
              child: Text('Add', style: TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }

  Widget _dialogInput(TextEditingController controller, String hint, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: Colors.grey),
        filled: true, fillColor: Colors.grey[800],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none)),
    );
  }
}

class NutritionTab extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> profileData;
  const NutritionTab({super.key, required this.userId, required this.profileData});

  @override
  State<NutritionTab> createState() => _NutritionTabState();
}

class _NutritionTabState extends State<NutritionTab> {
  int mealCount = 3;
  List<Map<String, dynamic>> meals = [];
  bool isLoading = true;
  late double totalProtein;
  late double totalCarbs;
  late double totalFat;

  @override
  void initState() {
    super.initState();
    totalProtein = (widget.profileData['protein'] as num?)?.toDouble() ?? 0;
    totalCarbs = (widget.profileData['carbs'] as num?)?.toDouble() ?? 0;
    totalFat = (widget.profileData['fat'] as num?)?.toDouble() ?? 0;
    loadMeals();
  }

  Future<void> loadMeals() async {
    try {
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final data = await supabase.from('meals').select()
        .eq('user_id', widget.userId).eq('logged_at', today).order('meal_number');
      if (mounted) setState(() { meals = List<Map<String, dynamic>>.from(data); isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> saveMeal(int mealNumber, String name, String notes) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    try {
      final existing = await supabase.from('meals').select()
        .eq('user_id', widget.userId).eq('logged_at', today).eq('meal_number', mealNumber);
      if (existing.isEmpty) {
        await supabase.from('meals').insert({
          'user_id': widget.userId, 'meal_number': mealNumber,
          'meal_name': name, 'protein': totalProtein / mealCount,
          'carbs': totalCarbs / mealCount, 'fat': totalFat / mealCount,
          'notes': notes, 'logged_at': today,
        });
      } else {
        await supabase.from('meals').update({'meal_name': name, 'notes': notes})
          .eq('id', existing.first['id']);
      }
      loadMeals();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void showMealDialog(int mealNumber) {
    final nameController = TextEditingController();
    final notesController = TextEditingController();
    final existing = meals.where((m) => m['meal_number'] == mealNumber).toList();
    if (existing.isNotEmpty) {
      nameController.text = existing.first['meal_name'] ?? '';
      notesController.text = existing.first['notes'] ?? '';
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text('Meal $mealNumber', style: TextStyle(color: Colors.white)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameController, style: TextStyle(color: Colors.white),
            decoration: InputDecoration(hintText: 'Meal name (e.g. Breakfast)',
              hintStyle: TextStyle(color: Colors.grey), filled: true, fillColor: Colors.grey[800],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none))),
          SizedBox(height: 8),
          TextField(controller: notesController, maxLines: 3, style: TextStyle(color: Colors.white),
            decoration: InputDecoration(hintText: 'What did you eat?',
              hintStyle: TextStyle(color: Colors.grey), filled: true, fillColor: Colors.grey[800],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () { saveMeal(mealNumber, nameController.text, notesController.text); Navigator.pop(context); },
            child: Text('Save', style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.orange,
        title: Text('Nutrition', style: TextStyle(color: Colors.white)),
        automaticallyImplyLeading: false),
      body: totalProtein == 0
        ? Center(child: Text('Please set your weight in Profile first!',
            style: TextStyle(color: Colors.grey, fontSize: 16), textAlign: TextAlign.center))
        : SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Daily Targets', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                MacroCard(label: 'Protein', value: '${totalProtein.toStringAsFixed(0)}g', color: Colors.red),
                MacroCard(label: 'Carbs', value: '${totalCarbs.toStringAsFixed(0)}g', color: Colors.orange),
                MacroCard(label: 'Fat', value: '${totalFat.toStringAsFixed(0)}g', color: Colors.yellow),
              ]),
              SizedBox(height: 20),
              Text('Number of meals:', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [3, 4, 5].map((n) => GestureDetector(
                  onTap: () => setState(() => mealCount = n),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: mealCount == n ? Colors.orange : Colors.grey[900],
                      borderRadius: BorderRadius.circular(12)),
                    child: Text('$n meals', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))
                )).toList()),
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _perMealInfo('Protein', totalProtein / mealCount, Colors.red),
                  _perMealInfo('Carbs', totalCarbs / mealCount, Colors.orange),
                  _perMealInfo('Fat', totalFat / mealCount, Colors.yellow),
                ])),
              SizedBox(height: 20),
              Text("Today's Meals", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              ...List.generate(mealCount, (i) {
                int mealNum = i + 1;
                final mealData = meals.where((m) => m['meal_number'] == mealNum).toList();
                bool logged = mealData.isNotEmpty;
                return GestureDetector(
                  onTap: () => showMealDialog(mealNum),
                  child: Container(
                    margin: EdgeInsets.only(bottom: 10),
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: logged ? Colors.green[900] : Colors.grey[900],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: logged ? Colors.green : Colors.transparent)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(logged ? (mealData.first['meal_name'] ?? 'Meal $mealNum') : 'Meal $mealNum',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        if (logged && mealData.first['notes'] != null && mealData.first['notes'].isNotEmpty)
                          Text(mealData.first['notes'], style: TextStyle(color: Colors.grey, fontSize: 13)),
                        if (!logged) Text('Tap to log', style: TextStyle(color: Colors.grey, fontSize: 13)),
                      ]),
                      Icon(logged ? Icons.check_circle : Icons.add_circle_outline,
                        color: logged ? Colors.green : Colors.grey),
                    ]),
                  ),
                );
              }),
            ])),
    );
  }

  Widget _perMealInfo(String label, double value, Color color) {
    return Column(children: [
      Text('${value.toStringAsFixed(0)}g', style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.bold)),
      Text('$label/meal', style: TextStyle(color: Colors.grey, fontSize: 12)),
    ]);
  }
}

class MacroCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const MacroCard({super.key, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2)),
      child: Column(children: [
        Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
        SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.grey, fontSize: 14)),
      ]),
    );
  }
}

class CoachPage extends StatefulWidget {
  const CoachPage({super.key});

  @override
  State<CoachPage> createState() => _CoachPageState();
}

class _CoachPageState extends State<CoachPage> {
  String? coachCode;
  List<Map<String, dynamic>> clients = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadCoachData();
  }

  Future<void> loadCoachData() async {
    try {
      final userId = supabase.auth.currentUser!.id;
      final codeData = await supabase.from('coach_codes').select().eq('coach_id', userId);
      if (codeData.isEmpty) {
        final code = (userId.hashCode.abs() % 900000 + 100000).toString();
        await supabase.from('coach_codes').insert({'coach_id': userId, 'code': code});
        coachCode = code;
      } else {
        coachCode = codeData.first['code'];
      }
      final clientLinks = await supabase.from('coach_clients')
        .select('*, profiles!client_id(*)').eq('coach_id', userId);
      if (mounted) {
        setState(() {
        clients = List<Map<String, dynamic>>.from(clientLinks);
        isLoading = false;
      });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> approveClient(String linkId) async {
    await supabase.from('coach_clients').update({'status': 'approved'}).eq('id', linkId);
    loadCoachData();
  }

  Future<void> rejectClient(String linkId) async {
    await supabase.from('coach_clients').delete().eq('id', linkId);
    loadCoachData();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.orange)));
    }
    final pending = clients.where((c) => c['status'] == 'pending').toList();
    final approved = clients.where((c) => c['status'] == 'approved').toList();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: Text('Coach Dashboard', style: TextStyle(color: Colors.white)),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await supabase.auth.signOut();
              // Navigation handled automatically by AuthStateHandler
            }),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: double.infinity, padding: EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Text('Your Coach Code', style: TextStyle(color: Colors.white, fontSize: 16)),
              SizedBox(height: 8),
              Text(coachCode ?? '------',
                style: TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold, letterSpacing: 8)),
              SizedBox(height: 8),
              Text('Share this code with your clients', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ])),
          SizedBox(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _statCard('Total', clients.length.toString()),
            _statCard('Active', approved.length.toString()),
            _statCard('Pending', pending.length.toString()),
          ]),
          if (pending.isNotEmpty) ...[
            SizedBox(height: 24),
            Text('Pending Requests', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            ...pending.map((c) {
              final profile = c['profiles'] as Map<String, dynamic>? ?? {};
              return Container(
                margin: EdgeInsets.only(bottom: 10),
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [
                    CircleAvatar(backgroundColor: Colors.orange,
                      child: Icon(Icons.person, color: Colors.white)),
                    SizedBox(width: 12),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(profile['username'] ?? 'Unknown',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      Text('Wants to join', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ]),
                  ]),
                  Row(children: [
                    IconButton(icon: Icon(Icons.check_circle, color: Colors.green),
                      onPressed: () => approveClient(c['id'])),
                    IconButton(icon: Icon(Icons.cancel, color: Colors.red),
                      onPressed: () => rejectClient(c['id'])),
                  ]),
                ]),
              );
            }),
          ],
          SizedBox(height: 24),
          Text('My Clients (${approved.length})',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 12),
          approved.isEmpty
            ? Center(child: Padding(padding: EdgeInsets.all(24),
                child: Text('No clients yet.\nShare your code to get started!',
                  style: TextStyle(color: Colors.grey, fontSize: 16), textAlign: TextAlign.center)))
            : Column(children: approved.map((c) {
                final profile = c['profiles'] as Map<String, dynamic>? ?? {};
                return Container(
                  margin: EdgeInsets.only(bottom: 10),
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(children: [
                      CircleAvatar(
                        backgroundColor: Colors.orange,
                        backgroundImage: profile['avatar_url'] != null
                          ? NetworkImage(profile['avatar_url']) : null,
                        child: profile['avatar_url'] == null
                          ? Icon(Icons.person, color: Colors.white) : null),
                      SizedBox(width: 12),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(profile['username'] ?? 'Unknown',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        Text('${profile['weight'] ?? '-'} kg',
                          style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ]),
                    ]),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(20)),
                      child: Text('Active', style: TextStyle(color: Colors.white, fontSize: 12))),
                  ]),
                );
              }).toList()),
        ]),
      ),
    );
  }

  Widget _statCard(String label, String value) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.grey[900], borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text(value, style: TextStyle(color: Colors.orange, fontSize: 24, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: Colors.grey, fontSize: 14)),
      ]),
    );
  }
}