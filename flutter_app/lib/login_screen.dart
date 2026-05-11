import 'package:flutter/material.dart';

import 'api_client.dart';
import 'session_store.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onSuccess});

  final VoidCallback onSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController(text: 'admin');
  final _pass = TextEditingController(text: 'admin123');
  final _nick = TextEditingController();
  bool _busy = false;
  bool _register = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _nick.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final path = _register ? '/api/auth/register' : '/api/auth/login';
      final body = {
        'username': _user.text.trim(),
        'password': _pass.text,
        if (_register) 'nickname': _nick.text.trim().isEmpty ? _user.text.trim() : _nick.text.trim(),
      };
      final d = await ApiClient.instance.post(path, body) as Map<String, dynamic>;
      final token = d['token'] as String;
      final userId = (d['userId'] as num).toInt();
      final nickname = d['nickname'] as String? ?? '';
      final role = d['role'] as String? ?? 'USER';
      final username = d['username'] as String? ?? '';
      ApiClient.instance.token = token;
      await SessionStore.save(
        token: token,
        userId: userId,
        nickname: nickname,
        role: role,
        username: username,
      );
      widget.onSuccess();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F2FF),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFB7185), Color(0xFF7C3AED), Color(0xFF1D4ED8)],
            stops: [0.0, 0.48, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HeroSection(registerMode: _register),
                      const SizedBox(height: 18),
                      _AuthCard(
                        registerMode: _register,
                        busy: _busy,
                        hidePassword: _hidePassword,
                        userController: _user,
                        passController: _pass,
                        nickController: _nick,
                        onTogglePassword: () => setState(() => _hidePassword = !_hidePassword),
                        onSubmit: _submit,
                        onToggleMode: _busy ? null : () => setState(() => _register = !_register),
                      ),
                      const SizedBox(height: 16),
                      const _TrustStrip(),
                      const SizedBox(height: 18),
                      Text(
                        '默认管理员：admin / admin123（后端首次启动自动创建）',
                        style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.registerMode});

  final bool registerMode;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(
          registerMode ? '创建你的社交圈' : '每个瞬间都值得被连接',
          style: const TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w800, height: 1.08),
        ),
        const SizedBox(height: 12),
        Text(
          registerMode
              ? '完善资料，认识兴趣相投的人，开启有意义的交流。'
              : '分享你的生活，发现新鲜观点，把每个故事都留在身边。',
          style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 20),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _ModeSwitcher extends StatelessWidget {
  const _ModeSwitcher({required this.registerMode, required this.onToggleMode});

  final bool registerMode;
  final VoidCallback? onToggleMode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.16)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabChip(
              label: 'Sign in',
              selected: !registerMode,
              onTap: onToggleMode,
            ),
          ),
          Expanded(
            child: _TabChip(
              label: 'Register',
              selected: registerMode,
              onTap: onToggleMode,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 220),
          style: TextStyle(
            color: selected ? const Color(0xFF7C3AED) : Colors.white.withOpacity(0.82),
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          child: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack();

  @override
  Widget build(BuildContext context) {
    const avatars = [
      Color(0xFFF9A8D4),
      Color(0xFFFDE68A),
      Color(0xFFBFDBFE),
      Color(0xFFA7F3D0),
    ];
    return SizedBox(
      height: 44,
      width: 144,
      child: Stack(
        children: [
          for (var i = 0; i < avatars.length; i++)
            Positioned(
              left: i * 30,
              child: CircleAvatar(
                radius: 20,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: avatars[i],
                  child: Icon(Icons.person_rounded, color: Colors.white.withOpacity(0.92), size: 18),
                ),
              ),
            ),
          Positioned(
            left: 4 * 30,
            child: CircleAvatar(
              radius: 20,
              backgroundColor: Colors.white.withOpacity(0.25),
              child: const Text('12K+', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({
    required this.registerMode,
    required this.busy,
    required this.hidePassword,
    required this.userController,
    required this.passController,
    required this.nickController,
    required this.onTogglePassword,
    required this.onSubmit,
    required this.onToggleMode,
  });

  final bool registerMode;
  final bool busy;
  final bool hidePassword;
  final TextEditingController userController;
  final TextEditingController passController;
  final TextEditingController nickController;
  final VoidCallback onTogglePassword;
  final Future<void> Function() onSubmit;
  final VoidCallback? onToggleMode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.20),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.24)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.14), blurRadius: 30, offset: const Offset(0, 20))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ModeSwitcher(
            registerMode: registerMode,
            onToggleMode: onToggleMode,
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Column(
              key: ValueKey(registerMode),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(registerMode ? '创建你的社交圈' : '欢迎回来', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  registerMode ? '完善资料，认识兴趣相投的人，开启有意义的交流。' : '登录后继续你的社交之旅。',
                  style: TextStyle(color: Colors.white.withOpacity(0.84), fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _Field(controller: userController, label: 'Username', icon: Icons.person_outline_rounded, textInputAction: TextInputAction.next),
          const SizedBox(height: 12),
          _Field(
            controller: passController,
            label: 'Password',
            icon: Icons.lock_outline_rounded,
            obscureText: hidePassword,
            suffixIcon: IconButton(
              onPressed: onTogglePassword,
              icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white.withOpacity(0.82)),
            ),
          ),
          if (registerMode) ...[
            const SizedBox(height: 12),
            _Field(controller: nickController, label: 'Nickname (optional)', icon: Icons.badge_outlined, textInputAction: TextInputAction.done),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : () {},
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('忘记密码？'),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: busy ? null : onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFB7185),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                  : Text(registerMode ? 'Create account' : 'Log in', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: registerMode
                ? Container(
                    key: const ValueKey('register-hint'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withOpacity(0.14)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '注册后可以创建主页、关注好友、点赞和发帖。',
                            style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 13, height: 1.3),
                          ),
                        ),
                      ],
                    ),
                  )
                : Row(
                    key: const ValueKey('login-divider'),
                    children: [
                      Expanded(child: Container(height: 1, color: Colors.white.withOpacity(0.18))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('其他登录方式', style: TextStyle(color: Colors.white.withOpacity(0.84))),
                      ),
                      Expanded(child: Container(height: 1, color: Colors.white.withOpacity(0.18))),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(registerMode ? '已有账号？' : '还没有账号？', style: TextStyle(color: Colors.white.withOpacity(0.84))),
              GestureDetector(
                onTap: onToggleMode,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    registerMode ? '去登录' : '去注册',
                    key: ValueKey(registerMode ? 'to-login' : 'to-register'),
                    style: const TextStyle(color: Color(0xFFFDE68A), fontWeight: FontWeight.w700),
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

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.obscureText = false,
    this.textInputAction,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      textInputAction: textInputAction,
      style: const TextStyle(color: Colors.white),
      cursorColor: Colors.white,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.white.withOpacity(0.78)),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.82)),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withOpacity(0.14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.16)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Colors.white, width: 1.2),
        ),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.16)),
      ),
      child: const Row(
        children: [
          Expanded(child: _TrustItem(icon: Icons.security_rounded, title: '安全与隐私', subtitle: '端到端保护')),
          SizedBox(width: 12),
          Expanded(child: _TrustItem(icon: Icons.groups_rounded, title: '百万用户信赖', subtitle: '为真实社区而生')),
          SizedBox(width: 12),
          Expanded(child: _TrustItem(icon: Icons.verified_user_rounded, title: '隐私优先', subtitle: '你掌控自己的数据')),
        ],
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
        const SizedBox(height: 4),
        Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.82), fontSize: 11, height: 1.3)),
      ],
    );
  }
}
