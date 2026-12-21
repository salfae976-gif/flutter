import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/view/home_view.dart';
import 'package:ziesocial/view/register_view.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email dan password wajib diisi.'),
        ),
      );
      return;
    }

    final success = await context.read<LoginViewModel>().login(
          email: email,
          password: password,
        );

    if (!mounted) return;

    if (success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const HomeView(),
        ),
      );
    } else {
      final errorMessage = context.read<LoginViewModel>().errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage ?? 'Login gagal.'),
        ),
      );
    }
  }

  Future<void> _goToRegister() async {
    final registeredEmail = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => const RegisterView(),
      ),
    );
    if (registeredEmail != null && registeredEmail.isNotEmpty) {
      _emailController.text = registeredEmail;
      _passwordController.clear();
    }
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF7B7A8A),
        fontSize: 13.5,
      ),
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF9E9DAF),
        size: 19,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFF1C1B24),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF2E2C3B), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF8B5CF6), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<LoginViewModel>().isLoading;

    return Scaffold(
      backgroundColor: const Color(0xFF08070B),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 740;

                return ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 880 : 440),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF131218),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF252332),
                        width: 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: isWide
                        ? IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: _buildHeroPanel()),
                                Expanded(
                                    child: _buildFormPanel(isLoading, true)),
                              ],
                            ),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeroPanel(compact: true),
                              _buildFormPanel(isLoading, false),
                            ],
                          ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroPanel({bool compact = false}) {
    return Container(
      padding: EdgeInsets.all(compact ? 26 : 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF18122B),
            Color(0xFF3E1F82),
            Color(0xFF7C4DFF),
          ],
          stops: [0.0, 0.55, 1.0],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            compact ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
        children: [
          // Brand header
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'Z',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
              const Gap(12),
              const Text(
                'Ziesocial',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),

          if (compact) const Gap(24) else const Spacer(),

          // Hero headline & description
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Connect. Share.\nDiscover.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 26 : 32,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.5,
                ),
              ),
              const Gap(14),
              Text(
                'Ruang modern untuk berbagi cerita visual, mengikuti kreator favorit, dan tetap terhubung dengan lingkaranmu di setiap perangkat.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
            ],
          ),

          if (compact) const Gap(22) else const Spacer(),

          // Bottom overlapping avatar stack
          Row(
            children: [
              SizedBox(
                width: 68,
                height: 28,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      child: _buildMiniStackAvatar('A', const Color(0xFF9F7AEA)),
                    ),
                    Positioned(
                      left: 20,
                      child: _buildMiniStackAvatar('M', const Color(0xFF6D4AFF)),
                    ),
                    Positioned(
                      left: 40,
                      child: _buildMiniStackAvatar('Z', const Color(0xFF171522)),
                    ),
                  ],
                ),
              ),
              const Gap(8),
              const Flexible(
                child: Text(
                  'Bergabung bersama kreator Ziesocial',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStackAvatar(String letter, Color bg) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.8),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildFormPanel(bool isLoading, bool isWide) {
    return Container(
      color: const Color(0xFF131218),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 40 : 24,
        vertical: isWide ? 42 : 28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Selamat datang kembali',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const Gap(6),
          const Text(
            'Masuk ke akun Ziesocial Anda.',
            style: TextStyle(
              color: Color(0xFF8E8D9B),
              fontSize: 13,
            ),
          ),
          const Gap(24),

          const Text(
            'Email',
            style: TextStyle(
              color: Color(0xFFEAEAF0),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Gap(7),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.white, fontSize: 13.5),
            cursorColor: const Color(0xFF8B5CF6),
            decoration: _inputDecoration(
              hint: 'nama@email.com',
              icon: Icons.mail_outline_rounded,
            ),
          ),
          const Gap(16),

          const Text(
            'Password',
            style: TextStyle(
              color: Color(0xFFEAEAF0),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Gap(7),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onSubmitted: (_) => isLoading ? null : _login(),
            style: const TextStyle(color: Colors.white, fontSize: 13.5),
            cursorColor: const Color(0xFF8B5CF6),
            decoration: _inputDecoration(
              hint: '••••••••••',
              icon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: const Color(0xFF9E9DAF),
                  size: 19,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
            ),
          ),
          const Gap(10),

          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Silakan hubungi admin untuk reset password.'),
                  ),
                );
              },
              child: const Text(
                'Lupa password?',
                style: TextStyle(
                  color: Color(0xFF9B7BFF),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const Gap(20),

          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: isLoading ? null : _login,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B5CF6),
                disabledBackgroundColor:
                    const Color(0xFF8B5CF6).withValues(alpha: 0.5),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Masuk',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const Gap(20),

          const Row(
            children: [
              Expanded(child: Divider(color: Color(0xFF282636), height: 1)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'ATAU',
                  style: TextStyle(
                    color: Color(0xFF8E8D9B),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Expanded(child: Divider(color: Color(0xFF282636), height: 1)),
            ],
          ),
          const Gap(18),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Belum punya akun? ',
                style: TextStyle(
                  color: Color(0xFF8E8D9B),
                  fontSize: 13,
                ),
              ),
              GestureDetector(
                onTap: _goToRegister,
                child: const Text(
                  'Buat akun',
                  style: TextStyle(
                    color: Color(0xFF9B7BFF),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
