import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_theme.dart';
import '../utils/app_icons.dart';
import '../services/app_state.dart';
import '../services/api_service.dart';
import '../widgets/shared_widgets.dart';
import 'main_shell.dart';

class AuthScreen extends StatefulWidget {
  final bool isSignup;
  const AuthScreen({super.key, this.isSignup = true});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late bool _isSignup;
  final _nameCtrl        = TextEditingController();
  final _emailCtrl       = TextEditingController();
  final _passCtrl        = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _locationCtrl    = TextEditingController();
  bool _isLoading        = false;
  bool _obscurePass      = true;
  bool _obscureConfirmPass = true;
  bool _rememberMe       = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _isSignup = widget.isSignup;
    _loadRememberedUser();
  }

  Future<void> _loadRememberedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rememberedEmail = prefs.getString('remembered_email');
      final rememberMe = prefs.getBool('remember_me') ?? false;
      if (rememberMe && rememberedEmail != null && rememberedEmail.isNotEmpty) {
        if (mounted) {
          setState(() {
            _rememberMe = true;
            _emailCtrl.text = rememberedEmail;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _saveRememberedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await prefs.setString('remembered_email', _emailCtrl.text.trim());
        await prefs.setBool('remember_me', true);
      } else {
        await prefs.remove('remembered_email');
        await prefs.setBool('remember_me', false);
      }
    } catch (_) {}
  }

  String _determineZoneFromLocation(String locStr) {
    if (locStr.trim().isEmpty) return 'wet';
    final l = locStr.toLowerCase().trim();
    
    final wetKeywords = [
      'colombo', 'gampaha', 'kalutara', 'kandy', 'nuwara eliya', 'galle',
      'matara', 'ratnapura', 'kegalle', 'wet'
    ];
    for (final w in wetKeywords) {
      if (l.contains(w)) return 'wet';
    }

    final intermediateKeywords = [
      'kurunegala', 'badulla', 'matale', 'intermediate'
    ];
    for (final w in intermediateKeywords) {
      if (l.contains(w)) return 'intermediate';
    }

    final dryKeywords = [
      'jaffna', 'kilinochchi', 'mannar', 'mullaitivu', 'vavuniya', 'puttalam',
      'anuradhapura', 'polonnaruwa', 'trincomalee', 'batticaloa', 'ampara',
      'hambantota', 'moneragala', 'dry'
    ];
    for (final w in dryKeywords) {
      if (l.contains(w)) return 'dry';
    }

    return 'wet';
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _confirmPassCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  // Validate fields and call the backend
  Future<void> _submit() async {
    setState(() {
      _errorMessage = null;
    });

    final email    = _emailCtrl.text.trim();
    final password = _passCtrl.text;

    // ── Basic validation ──────────────────────────────────
    if (email.isEmpty) {
      setState(() => _errorMessage = 'Please enter your email address.');
      return;
    }
    if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$').hasMatch(email)) {
      setState(() => _errorMessage = 'Please enter a valid email address.');
      return;
    }
    if (password.isEmpty) {
      setState(() => _errorMessage = 'Please enter your password.');
      return;
    }
    if (_isSignup) {
      if (_nameCtrl.text.trim().isEmpty) {
        setState(() => _errorMessage = 'Please enter your full name.');
        return;
      }
      if (password.length < 8) {
        setState(() => _errorMessage = 'Password must be at least 8 characters.');
        return;
      }
      if (password != _confirmPassCtrl.text) {
        setState(() => _errorMessage = 'Passwords do not match.');
        return;
      }
      if (_locationCtrl.text.trim().isEmpty) {
        setState(() => _errorMessage = 'Please enter your district or city.');
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      Map<String, dynamic> result;

      if (_isSignup) {
        final calculatedZone = _determineZoneFromLocation(_locationCtrl.text);
        result = await ApiService.register(
          name:     _nameCtrl.text.trim(),
          email:    email,
          password: password,
          location: _locationCtrl.text.trim(),
          zone:     calculatedZone,
        );
      } else {
        result = await ApiService.login(
          email:    email,
          password: password,
        );
      }

      // Update the local app state from the backend response
      final user = result['user'] as Map<String, dynamic>;
      await _saveRememberedUser();

      if (!mounted) return;
      context.read<AppState>().login(
        user['name']     as String? ?? 'Gardener',
        user['location'] as String? ?? 'Sri Lanka',
        user['zone']     as String? ?? 'wet',
        userId: user['id'] as int?,
        email:  user['email'] as String?,
      );

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const MainShell(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage =
          'Cannot connect to server. Please check your connection.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showForgotPasswordDialog() {
    final resetEmailCtrl      = TextEditingController(text: _emailCtrl.text);
    final newPassCtrl         = TextEditingController();
    final confirmPassCtrl     = TextEditingController();
    bool obscureNew           = true;
    bool obscureConfirm       = true;
    String? dialogError;
    bool isResetting          = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Text('Reset Password', style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Enter your email and new password to update your account credentials.',
                        style: GoogleFonts.inter(fontSize: 13, color: AppTheme.muted)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: resetEmailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email Address',
                        hintText: 'you@email.com',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassCtrl,
                      obscureText: obscureNew,
                      decoration: InputDecoration(
                        labelText: 'New Password',
                        hintText: 'Min 8 characters',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureNew ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 20,
                          ),
                          onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPassCtrl,
                      obscureText: obscureConfirm,
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        hintText: 'Re-enter new password',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 20,
                          ),
                          onPressed: () => setDialogState(() => obscureConfirm = !obscureConfirm),
                        ),
                      ),
                    ),
                    if (dialogError != null) ...[
                      const SizedBox(height: 12),
                      Text(dialogError!, style: GoogleFonts.inter(fontSize: 12, color: AppTheme.red)),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text('Cancel', style: GoogleFonts.inter(color: AppTheme.muted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.g600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: isResetting ? null : () async {
                    setDialogState(() {
                      dialogError = null;
                      isResetting = true;
                    });
                    try {
                      final email   = resetEmailCtrl.text.trim();
                      final pass    = newPassCtrl.text;
                      final confirm = confirmPassCtrl.text;

                      if (email.isEmpty || pass.isEmpty || confirm.isEmpty) {
                        setDialogState(() {
                          dialogError = 'Please fill in all fields.';
                          isResetting = false;
                        });
                        return;
                      }
                      if (pass.length < 8) {
                        setDialogState(() {
                          dialogError = 'Password must be at least 8 characters.';
                          isResetting = false;
                        });
                        return;
                      }
                      if (pass != confirm) {
                        setDialogState(() {
                          dialogError = 'Passwords do not match.';
                          isResetting = false;
                        });
                        return;
                      }

                      final res = await ApiService.resetPassword(email: email, newPassword: pass);
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(res['message'] ?? 'Password reset successfully!'),
                          backgroundColor: AppTheme.g700,
                        ),
                      );
                    } on ApiException catch (e) {
                      setDialogState(() {
                        dialogError = e.message;
                        isResetting = false;
                      });
                    } catch (_) {
                      setDialogState(() {
                        dialogError = 'Cannot connect to server. Please start python backend.';
                        isResetting = false;
                      });
                    }
                  },
                  child: isResetting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text('Reset Password', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      backgroundColor: isWide ? AppTheme.cream : null,
      body: Column(
        children: [
          GradientHeader(
            showNavigation: false,
            bgAsset: 'assets/images/tools_bg.jpg',
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: const Center(
                            child: Icon(AppIcons.back, size: 18, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isSignup ? 'Create Account' : 'Welcome Back',
                    style: GoogleFonts.nunito(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isSignup
                        ? 'Set up your BloomBoost garden profile'
                        : 'Sign in to your garden dashboard',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isWide ? 500 : double.infinity,
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(isWide ? 32 : 24),
                  child: isWide
                      ? Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppTheme.g700.withValues(alpha: 0.08),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.g900.withValues(alpha: 0.08),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              if (_isSignup) ...[
                                _field('Full Name', 'e.g. Vihangi Chandrasekara', _nameCtrl),
                                _field('Email Address', 'you@email.com', _emailCtrl, type: TextInputType.emailAddress),
                                _field('Password', 'Min. 8 characters', _passCtrl, obscure: _obscurePass, isPassword: true, onToggleObscure: () => setState(() => _obscurePass = !_obscurePass)),
                                _field('Confirm Password', 'Re-enter password', _confirmPassCtrl, obscure: _obscureConfirmPass, isPassword: true, onToggleObscure: () => setState(() => _obscureConfirmPass = !_obscureConfirmPass)),
                                _field('District / City', 'e.g. Kurunegala, Colombo, Anuradhapura', _locationCtrl),
                                Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.g600.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppTheme.g600.withValues(alpha: 0.2)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.auto_awesome, color: AppTheme.g600, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Your climate zone (Wet, Dry, or Intermediate) will be automatically detected based on your district.',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppTheme.g700,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ] else ...[
                                _field('Email Address', 'you@email.com', _emailCtrl, type: TextInputType.emailAddress),
                                _field('Password', 'Your password', _passCtrl, obscure: _obscurePass, isPassword: true, onToggleObscure: () => setState(() => _obscurePass = !_obscurePass)),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: Checkbox(
                                            value: _rememberMe,
                                            activeColor: AppTheme.g600,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                            onChanged: (val) => setState(() => _rememberMe = val ?? false),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () => setState(() => _rememberMe = !_rememberMe),
                                          child: Text(
                                            'Remember Me',
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: AppTheme.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    TextButton(
                                      onPressed: _showForgotPasswordDialog,
                                      child: Text(
                                        'Forgot password?',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.g600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (_errorMessage != null) ...[  
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFEBEB),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFFFB3B3)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Color(0xFFD32F2F), size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            color: const Color(0xFFD32F2F),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              AppButton(
                                label: _isLoading
                                    ? (_isSignup ? 'Creating account…' : 'Signing in…')
                                    : (_isSignup ? 'Create Account' : 'Sign In'),
                                onTap: _isLoading ? () {} : _submit,
                              ),
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: () => setState(() => _isSignup = !_isSignup),
                                child: RichText(
                                  text: TextSpan(
                                    style: GoogleFonts.inter(fontSize: 13, color: AppTheme.mid),
                                    children: [
                                      TextSpan(
                                        text: _isSignup
                                            ? 'Already have an account? '
                                            : "Don't have an account? ",
                                      ),
                                      TextSpan(
                                        text: _isSignup ? 'Sign In' : 'Create Account',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.g600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            if (_isSignup) ...[
                              _field('Full Name', 'e.g. Vihangi Chandrasekara', _nameCtrl),
                              _field('Email Address', 'you@email.com', _emailCtrl, type: TextInputType.emailAddress),
                              _field('Password', 'Min. 8 characters', _passCtrl, obscure: _obscurePass, isPassword: true, onToggleObscure: () => setState(() => _obscurePass = !_obscurePass)),
                              _field('Confirm Password', 'Re-enter password', _confirmPassCtrl, obscure: _obscureConfirmPass, isPassword: true, onToggleObscure: () => setState(() => _obscureConfirmPass = !_obscureConfirmPass)),
                              _field('District / City', 'e.g. Kurunegala, Colombo, Anuradhapura', _locationCtrl),
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppTheme.g600.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppTheme.g600.withValues(alpha: 0.2)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.auto_awesome, color: AppTheme.g600, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Your climate zone (Wet, Dry, or Intermediate) will be automatically detected based on your district.',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: AppTheme.g700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              _field('Email Address', 'you@email.com', _emailCtrl, type: TextInputType.emailAddress),
                              _field('Password', 'Your password', _passCtrl, obscure: _obscurePass, isPassword: true, onToggleObscure: () => setState(() => _obscurePass = !_obscurePass)),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: Checkbox(
                                          value: _rememberMe,
                                          activeColor: AppTheme.g600,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                          onChanged: (val) => setState(() => _rememberMe = val ?? false),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: () => setState(() => _rememberMe = !_rememberMe),
                                        child: Text(
                                          'Remember Me',
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton(
                                    onPressed: _showForgotPasswordDialog,
                                    child: Text(
                                      'Forgot password?',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.g600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (_errorMessage != null) ...[  
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEBEB),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFFFB3B3)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline, color: Color(0xFFD32F2F), size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: const Color(0xFFD32F2F),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            AppButton(
                              label: _isLoading
                                  ? (_isSignup ? 'Creating account…' : 'Signing in…')
                                  : (_isSignup ? 'Create Account' : 'Sign In'),
                              onTap: _isLoading ? () {} : _submit,
                            ),
                            const SizedBox(height: 16),
                            GestureDetector(
                              onTap: () => setState(() => _isSignup = !_isSignup),
                              child: RichText(
                                text: TextSpan(
                                  style: GoogleFonts.inter(fontSize: 13, color: AppTheme.mid),
                                  children: [
                                    TextSpan(
                                      text: _isSignup
                                          ? 'Already have an account? '
                                          : "Don't have an account? ",
                                    ),
                                    TextSpan(
                                      text: _isSignup ? 'Sign In' : 'Create Account',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.g600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, String hint, TextEditingController ctrl,
      {bool obscure = false,
      TextInputType type = TextInputType.text,
      VoidCallback? onToggleObscure,
      bool isPassword = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: GoogleFonts.inter(
            fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.mid, letterSpacing: 0.6,
          )),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl, obscureText: obscure, keyboardType: type,
            style: GoogleFonts.inter(fontSize: 14, color: AppTheme.ink),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.inter(fontSize: 14, color: AppTheme.muted),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.faint, width: 1.5)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.faint, width: 1.5)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.g500, width: 1.5)),
              suffixIcon: isPassword && onToggleObscure != null
                  ? IconButton(
                      icon: Icon(
                        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: AppTheme.muted,
                        size: 20,
                      ),
                      onPressed: onToggleObscure,
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
