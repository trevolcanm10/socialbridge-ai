import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/theme.dart';
import 'illustration.dart';
import 'session.dart';

enum AuthPage {
  welcome('/welcome'),
  login('/sign-in'),
  register('/create-account');

  const AuthPage(this.path);
  final String path;
}

class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key, required this.page, required this.session});
  final AuthPage page;
  final Session session;
  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final form = GlobalKey<FormState>();
  bool busy = false, hidden = true;
  String? error;
  bool get welcome => widget.page == AuthPage.welcome;
  bool get register => widget.page == AuthPage.register;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool demo = false}) async {
    if (busy || (!demo && !form.currentState!.validate())) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    final session = widget.session;
    final credentials = demo
        ? null
        : {'email': email.text.trim(), 'password': password.text};
    bool created = false;
    try {
      if (register && !demo) {
        await session.client.identity('register', credentials: credentials);
        created = true;
        if (!mounted) return;
      }
      await session.signIn(credentials: credentials, active: () => mounted);
    } on IdentityError catch (e) {
      if (mounted) {
        setState(
          () =>
              error = created ? 'Account created. Please sign in.' : e.message,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final title = welcome
        ? 'A calmer way to connect every day.'
        : register
        ? 'Create your space'
        : 'Welcome back';
    final action = register ? 'Create account' : 'Sign in';
    final warning =
        error ??
        (welcome && widget.session.expired
            ? 'Session expired. Please sign in again.'
            : null);
    Widget button(
      String label,
      VoidCallback onTap, {
      Color color = AppColors.primary,
      IconData? icon,
    }) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: color == AppColors.primary
              ? Colors.white
              : AppColors.textPrimary,
          minimumSize: const Size(48, 52),
          textStyle: theme.titleMedium,
          side: color == Colors.white
              ? const BorderSide(color: AppColors.primaryFixed)
              : null,
        ),
        onPressed: busy ? null : onTap,
        icon: icon == null ? null : Icon(icon, size: 20),
        label: Text(label, textAlign: TextAlign.center),
      );
    }

    final demo = button(
      welcome ? 'Explore demo space' : 'Continue with demo access',
      () => submit(demo: true),
      color: widget.page == AuthPage.login ? Colors.white : AppColors.planner,
      icon: Icons.explore_outlined,
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (welcome)
                      const _Brand()
                    else
                      Row(
                        children: [
                          IconButton.filledTonal(
                            tooltip: 'Back to welcome',
                            onPressed: busy
                                ? null
                                : () => context.go('/welcome'),
                            icon: const Icon(Icons.arrow_back),
                          ),
                          const Expanded(
                            child: Text(
                              'SocialBridge AI',
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),
                    const SizedBox(height: 24),
                    if (welcome) ...[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(32),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xfff5f3ef),
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: const AspectRatio(
                            aspectRatio: 1.65,
                            child: CustomPaint(painter: WelcomeArt()),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    Semantics(
                      header: true,
                      child: Text(title, style: theme.displaySmall),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      welcome
                          ? 'Make room for wellbeing, academic planning and participation at your own pace.'
                          : register
                          ? 'Set up your account with a sample email address.'
                          : 'Pick up your daily rhythm right where you left off.',
                      style: theme.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                    if (welcome) ...[
                      const _Highlights(),
                      const SizedBox(height: 24),
                      button(
                        'Create account',
                        () => context.go('/create-account'),
                      ),
                      const SizedBox(height: 12),
                      button(
                        'Sign in',
                        () => context.go('/sign-in'),
                        color: Colors.white,
                      ),
                    ] else
                      Form(
                        key: form,
                        child: Card(
                          margin: EdgeInsets.zero,
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: email,
                                  enabled: !busy,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  decoration: decoration(
                                    'Email',
                                    Icons.mail_outline,
                                  ),
                                  validator: (v) =>
                                      RegExp(
                                        r'^[^@\s]+@[^@\s]+$',
                                      ).hasMatch(v!.trim())
                                      ? null
                                      : 'Enter a valid email address.',
                                ),
                                const SizedBox(height: 18),
                                TextFormField(
                                  controller: password,
                                  enabled: !busy,
                                  obscureText: hidden,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  onFieldSubmitted: (_) => submit(),
                                  decoration:
                                      decoration(
                                        'Password',
                                        Icons.lock_outline,
                                      ).copyWith(
                                        helperText: register
                                            ? '12 to 128 characters'
                                            : null,
                                        suffixIcon: IconButton(
                                          tooltip: hidden
                                              ? 'Show password'
                                              : 'Hide password',
                                          onPressed: () =>
                                              setState(() => hidden = !hidden),
                                          icon: Icon(
                                            hidden
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                          ),
                                        ),
                                      ),
                                  validator: (v) {
                                    if (v!.isEmpty) {
                                      return 'Enter your password.';
                                    }
                                    if (register &&
                                        (v.runes.length < 12 ||
                                            v.runes.length > 128)) {
                                      return 'Use 12 to 128 characters.';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),
                                button(action, () => submit()),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (busy)
                      const LinearProgressIndicator(
                        semanticsLabel: 'Connecting',
                      ),
                    if (warning != null)
                      Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            warning,
                            style: const TextStyle(color: Color(0xff92233a)),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (widget.page == AuthPage.login)
                      Card(
                        color: AppColors.planner,
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Want to explore first?',
                                style: theme.titleMedium,
                              ),
                              const Text(
                                'Try a separate demo space without an account.',
                              ),
                              const SizedBox(height: 12),
                              demo,
                            ],
                          ),
                        ),
                      )
                    else
                      demo,
                    if (!welcome)
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            register
                                ? 'Already have an account?'
                                : 'New to SocialBridge?',
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => context.go(
                                    register ? '/sign-in' : '/create-account',
                                  ),
                            child: Text(
                              register ? 'Sign in' : 'Create account',
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),
                    Text(
                      'Use sample data only. SocialBridge AI is not a medical diagnostic tool.',
                      style: theme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    fillColor: AppColors.background,
    prefixIcon: Icon(icon),
    errorMaxLines: 3,
    errorStyle: const TextStyle(color: Color(0xff92233a)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.textTertiary),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  );
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.wellbeing,
            child: Icon(Icons.spa_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'SocialBridge AI',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.inclusion,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Text('Neuro-inclusive'),
      ),
    ],
  );
}

class _Highlights extends StatelessWidget {
  const _Highlights();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stack =
          box.maxWidth < 310 || MediaQuery.textScalerOf(context).scale(12) > 15;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in const [
            ('Calm rhythm', Icons.today_outlined, AppColors.wellbeing),
            ('Energy care', Icons.favorite_outline, AppColors.planner),
            ('Inclusion', Icons.groups_outlined, AppColors.inclusion),
          ])
            Container(
              width: stack ? box.maxWidth : (box.maxWidth - 16) / 3,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: item.$3,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(item.$2, size: 20),
                  const SizedBox(height: 5),
                  Text(item.$1, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
        ],
      );
    },
  );
}
