import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final ValueNotifier<bool> _obscurePass = ValueNotifier<bool>(true);
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _obscurePass.dispose();
    super.dispose();
  }

  int _computeStrength(String p) {
    int score = 0;
    if (p.length >= 6) score++;
    if (p.length >= 8 && RegExp(r'[A-Z0-9]').hasMatch(p)) score++;
    if (p.length >= 10 && RegExp(r'[^A-Za-z0-9]').hasMatch(p)) score++;
    return score;
  }

  Future<void> _register() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim().toLowerCase();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty ||
        username.isEmpty ||
        email.isEmpty ||
        password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Nama lengkap, username, email, dan password wajib diisi.'),
        ),
      );
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password minimal harus 6 karakter.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final success = await context.read<LoginViewModel>().register(
          name: name,
          username: username,
          email: email,
          password: password,
          bio: '',
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Pendaftaran berhasil! Silakan masuk dengan akun baru Anda.'),
        ),
      );
      Navigator.pop(context, email);
    } else {
      final errorMessage = context.read<LoginViewModel>().errorMessage;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage ?? 'Pendaftaran gagal.'),
        ),
      );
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

  Widget _buildStrengthBar(int score, int segmentIndex) {
    final active = score >= segmentIndex;
    Color color = const Color(0xFF282636);
    if (active) {
      if (score == 1) {
        color = const Color(0xFFEF4444);
      } else if (score == 2) {
        color = const Color(0xFFF59E0B);
      } else {
        color = const Color(0xFF22C55E);
      }
    }
    return Expanded(
      child: Container(
        height: 3.5,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  String _strengthLabel(String text, int score) {
    if (text.isEmpty) return 'Kekuatan';
    if (score <= 1) return 'Lemah';
    if (score == 2) return 'Sedang';
    return 'Kuat';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final useTwoCols = screenWidth >= 420;

    final nameField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nama Lengkap',
          style: TextStyle(
            color: Color(0xFFEAEAF0),
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Gap(7),
        TextField(
          controller: _nameController,
          textInputAction: TextInputAction.next,
          style: const TextStyle(color: Colors.white, fontSize: 13.5),
          cursorColor: const Color(0xFF8B5CF6),
          decoration: _inputDecoration(
            hint: 'Alex Rivera',
            icon: Icons.person_outline_rounded,
          ),
        ),
      ],
    );

    final usernameField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Username',
          style: TextStyle(
            color: Color(0xFFEAEAF0),
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Gap(7),
        TextField(
          controller: _usernameController,
          textInputAction: TextInputAction.next,
          style: const TextStyle(color: Colors.white, fontSize: 13.5),
          cursorColor: const Color(0xFF8B5CF6),
          decoration: _inputDecoration(
            hint: 'alex.rivera',
            icon: Icons.alternate_email_rounded,
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: const Color(0xFF08070B),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(34),
                decoration: BoxDecoration(
                  color: const Color(0xFF131218),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF252332),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFF8B5CF6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Z',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              height: 1,
                            ),
                          ),
                        ),
                        const Gap(11),
                        const Text(
                          'Ziesocial',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                    const Gap(20),

                    const Text(
                      'Buat akun baru',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Gap(5),
                    const Text(
                      'Connect. Share. Discover.',
                      style: TextStyle(
                        color: Color(0xFF8E8D9B),
                        fontSize: 13,
                      ),
                    ),
                    const Gap(22),

                    if (useTwoCols)
                      Row(
                        children: [
                          Expanded(child: nameField),
                          const Gap(14),
                          Expanded(child: usernameField),
                        ],
                      )
                    else ...[
                      nameField,
                      const Gap(14),
                      usernameField,
                    ],
                    const Gap(16),

                    const Text(
                      'Alamat Email',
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
                      textInputAction: TextInputAction.next,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 13.5),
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
                    ValueListenableBuilder<bool>(
                      valueListenable: _obscurePass,
                      builder: (context, obscure, _) {
                        return TextField(
                          controller: _passwordController,
                          obscureText: obscure,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _isSubmitting ? null : _register(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13.5),
                          cursorColor: const Color(0xFF8B5CF6),
                          decoration: _inputDecoration(
                            hint: 'Buat password (min. 6 karakter)',
                            icon: Icons.lock_outline_rounded,
                            suffixIcon: IconButton(
                              icon: Icon(
                                obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: const Color(0xFF9E9DAF),
                                size: 19,
                              ),
                              onPressed: () => _obscurePass.value = !obscure,
                            ),
                          ),
                        );
                      },
                    ),
                    const Gap(10),

                    // Hanya indikator kekuatan password yang rebuild saat mengetik
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _passwordController,
                      builder: (context, value, _) {
                        final score = _computeStrength(value.text);
                        return Row(
                          children: [
                            _buildStrengthBar(score, 1),
                            const Gap(6),
                            _buildStrengthBar(score, 2),
                            const Gap(6),
                            _buildStrengthBar(score, 3),
                            const Gap(10),
                            Text(
                              _strengthLabel(value.text, score),
                              style: const TextStyle(
                                color: Color(0xFF9E9DAF),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const Gap(20),

                    SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _register,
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
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Buat Akun',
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
                        Expanded(
                          child: Divider(color: Color(0xFF282636), height: 1),
                        ),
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
                        Expanded(
                          child: Divider(color: Color(0xFF282636), height: 1),
                        ),
                      ],
                    ),
                    const Gap(18),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Sudah punya akun? ',
                          style: TextStyle(
                            color: Color(0xFF8E8D9B),
                            fontSize: 13,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Text(
                            'Masuk',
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
