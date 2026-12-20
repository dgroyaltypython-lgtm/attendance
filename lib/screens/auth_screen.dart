import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/auth_session.dart';
import '../widgets.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.authenticatedChild});
  final Widget authenticatedChild;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<bool> _accountsFuture;

  @override
  void initState() {
    super.initState();
    _accountsFuture = AuthService.instance.hasAccounts();
  }

  void _refreshAccounts() {
    setState(() => _accountsFuture = AuthService.instance.hasAccounts());
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: AuthSession.instance,
        builder: (context, _) {
          if (AuthSession.instance.isSignedIn) return widget.authenticatedChild;
          return FutureBuilder<bool>(
            future: _accountsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Scaffold(
                  backgroundColor: ink,
                  body: Center(child: CircularProgressIndicator(color: champagne)),
                );
              }
              if (snapshot.hasError) {
                return _AuthError(message: 'Could not open the local account database: ${snapshot.error}');
              }
              if (snapshot.data != true) {
                return AdminSetupScreen(onCreated: _refreshAccounts);
              }
              return const LoginScreen();
            },
          );
        },
      );
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: ink,
        body: ScreenBackground(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassPanel(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline_rounded, color: champagne, size: 34),
                    const SizedBox(height: 14),
                    const Text('Secure sign-in unavailable', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class AdminSetupScreen extends StatefulWidget {
  const AdminSetupScreen({super.key, required this.onCreated});
  final VoidCallback onCreated;

  @override
  State<AdminSetupScreen> createState() => _AdminSetupScreenState();
}

class _AdminSetupScreenState extends State<AdminSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value) => value == null || value.trim().isEmpty ? 'This field is required' : null;

  String? _validateUsername(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 3 || text.length > 32 || !RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(text)) {
      return 'Use 3–32 letters, numbers, dot, underscore or hyphen';
    }
    return null;
  }

  String? _validatePassword(String? value) => (value ?? '').length < 8 ? 'Use at least 8 characters' : null;

  Future<void> _createAdmin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await AuthService.instance.createInitialAdmin(
        username: _username.text,
        displayName: _name.text,
        password: _password.text,
      );
      widget.onCreated();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not create administrator: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: ink,
        body: ScreenBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    children: [
                      _BrandLockup(),
                      const SizedBox(height: 28),
                      GlassPanel(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('Create administrator', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              Text('This is the first account on this phone. The administrator manages users and controls record changes.', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11.5, height: 1.45)),
                              const SizedBox(height: 20),
                              TextFormField(controller: _name, validator: _validateRequired, textCapitalization: TextCapitalization.words, style: const TextStyle(color: Colors.white), decoration: glassInput('Administrator full name', prefixIcon: const Icon(Icons.person_outline, color: aqua))),
                              const SizedBox(height: 12),
                              TextFormField(controller: _username, validator: _validateUsername, autocorrect: false, style: const TextStyle(color: Colors.white), decoration: glassInput('Admin username', prefixIcon: const Icon(Icons.alternate_email_rounded, color: aqua))),
                              const SizedBox(height: 12),
                              TextFormField(controller: _password, validator: _validatePassword, obscureText: !_showPassword, style: const TextStyle(color: Colors.white), decoration: glassInput('Password (minimum 8 characters)', prefixIcon: const Icon(Icons.lock_outline, color: aqua), suffixIcon: IconButton(onPressed: () => setState(() => _showPassword = !_showPassword), icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility, color: Colors.white54)))),
                              const SizedBox(height: 12),
                              TextFormField(controller: _confirm, obscureText: true, style: const TextStyle(color: Colors.white), validator: (value) => value != _password.text ? 'Passwords do not match' : null, decoration: glassInput('Confirm password', prefixIcon: const Icon(Icons.verified_user_outlined, color: aqua))),
                              const SizedBox(height: 20),
                              PrimaryActionButton(label: _busy ? 'Creating secure account...' : 'Create admin account', icon: Icons.admin_panel_settings_outlined, onPressed: _busy ? null : _createAdmin),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('Passwords are stored as salted PBKDF2 hashes. The account stays on this device.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.42), fontSize: 10, height: 1.4)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await AuthService.instance.signIn(username: _username.text, password: _password.text);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: ink,
        body: ScreenBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    children: [
                      _BrandLockup(),
                      const SizedBox(height: 28),
                      GlassPanel(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('Welcome back', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              Text('Sign in with the account created by your restaurant administrator.', style: TextStyle(color: Colors.white.withValues(alpha: 0.63), fontSize: 11.5, height: 1.45)),
                              const SizedBox(height: 20),
                              TextFormField(controller: _username, validator: (value) => value == null || value.trim().isEmpty ? 'Enter your username' : null, autocorrect: false, style: const TextStyle(color: Colors.white), decoration: glassInput('Username', prefixIcon: const Icon(Icons.person_outline, color: aqua))),
                              const SizedBox(height: 12),
                              TextFormField(controller: _password, validator: (value) => value == null || value.isEmpty ? 'Enter your password' : null, obscureText: !_showPassword, style: const TextStyle(color: Colors.white), decoration: glassInput('Password', prefixIcon: const Icon(Icons.lock_outline, color: aqua), suffixIcon: IconButton(onPressed: () => setState(() => _showPassword = !_showPassword), icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility, color: Colors.white54)))),
                              const SizedBox(height: 20),
                              PrimaryActionButton(label: _busy ? 'Signing in...' : 'Sign in securely', icon: Icons.login_rounded, onPressed: _busy ? null : _signIn),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text('Offline account access • Coastal Pearl, Aare Ware', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.42), fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _BrandLockup extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [champagne, Color(0xFFB88A55)]),
              boxShadow: [BoxShadow(color: champagne.withValues(alpha: 0.24), blurRadius: 28, spreadRadius: 3)],
            ),
            child: const Icon(Icons.waves_rounded, color: ink, size: 42),
          ),
          const SizedBox(height: 15),
          const Text('COASTAL PEARL', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 4),
          const Text('AARE WARE  •  RATNAGIRI', style: TextStyle(color: aqua, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 2)),
        ],
      );
}
