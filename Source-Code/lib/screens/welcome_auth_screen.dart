import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../repositories/auth_repository.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class WelcomeAuthScreen extends StatefulWidget {
  const WelcomeAuthScreen({super.key});

  @override
  State<WelcomeAuthScreen> createState() => _WelcomeAuthScreenState();
}

class _WelcomeAuthScreenState extends State<WelcomeAuthScreen> {
  bool _showForm = false;
  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    final appState = context.read<AppState>();
    try {
      if (_isRegister) {
        await appState.register(
          _nameCtrl.text,
          _emailCtrl.text,
          _passwordCtrl.text,
        );
      } else {
        await appState.signIn(_emailCtrl.text, _passwordCtrl.text);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _continueDemo() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await context.read<AppState>().continueAsDemoGuest();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: _showForm
                  ? _buildAuthForm(colorScheme, textTheme)
                  : _buildWelcome(colorScheme, textTheme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome(ColorScheme colorScheme, TextTheme textTheme) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.volunteer_activism_rounded,
            size: 58,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'CaregiverCare',
          style: textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Care for Others, Care for Yourself',
          style: textTheme.titleMedium?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Gentle tools to organize care, protect your rest, and stay supported each day.',
          style: textTheme.bodyLarge?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'Local Demo Mode - Stored privately on this device',
            style: textTheme.labelMedium?.copyWith(
              color: colorScheme.onSecondaryContainer,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          label: 'Get Started',
          icon: Icons.arrow_forward_rounded,
          onPressed: _continueDemo,
          isLoading: _submitting,
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          label: 'Sign In / Create Account',
          icon: Icons.login_rounded,
          onPressed: () {
            setState(() {
              _showForm = true;
              _isRegister = false;
              _error = null;
            });
          },
        ),
      ],
    );
  }

  Widget _buildAuthForm(ColorScheme colorScheme, TextTheme textTheme) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _showForm = false),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Back'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _isRegister ? 'Create Local Account' : 'Welcome Back',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Demo authentication stores a salted SHA-256 hash on this device only (no backend configured).',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_isRegister) ...[
            AppTextField(
              controller: _nameCtrl,
              label: 'Display Name',
              hint: 'e.g. Maya',
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.trim().length < 2) {
                  return 'Please enter at least 2 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppTextField(
            controller: _emailCtrl,
            label: 'Email',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.isEmpty || !value.contains('@')) {
                return 'Please enter a valid email address.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _passwordCtrl,
            label: 'Password',
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            validator: (v) {
              if (v == null || v.length < 6) {
                return 'Password must be at least 6 characters.';
              }
              return null;
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_error!, style: TextStyle(color: colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: _isRegister ? 'Create Account' : 'Sign In',
            onPressed: _submit,
            isLoading: _submitting,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => setState(() {
              _isRegister = !_isRegister;
              _error = null;
            }),
            child: Text(
              _isRegister
                  ? 'Already have an account? Sign In'
                  : 'Need an account? Register',
            ),
          ),
        ],
      ),
    );
  }
}
