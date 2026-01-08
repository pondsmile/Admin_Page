import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'dart:developer' as developer;
import '../../constants/app_constants.dart';
import '../../constants/routes.dart';
import '../../services/auth_bloc.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;

  // สีเขียวสำหรับหน้า login
  static const Color loginPrimaryColor = Color(0xFF0BC514);

  @override
  void initState() {
    super.initState();
    developer.log('LoginScreen: initState called', name: 'LoginScreen');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    developer.log('LoginScreen: _handleLogin called', name: 'LoginScreen');
    if (_formKey.currentState!.validate()) {
      developer.log('LoginScreen: Form validation passed', name: 'LoginScreen');
      developer.log(
        'LoginScreen: Attempting login with email: ${_emailController.text.trim()}',
        name: 'LoginScreen',
      );
      context.read<AuthBloc>().add(
        AuthLoginRequested(
          _emailController.text.trim(),
          _passwordController.text,
        ),
      );
    } else {
      developer.log('LoginScreen: Form validation failed', name: 'LoginScreen');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth > 900;

    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          developer.log(
            'LoginScreen: AuthBloc state changed to ${state.runtimeType}',
            name: 'LoginScreen',
          );
          if (state is AuthError) {
            developer.log(
              'LoginScreen: Auth error - ${state.message}',
              name: 'LoginScreen',
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppConstants.errorColor,
              ),
            );
          } else if (state is AuthAuthenticated) {
            developer.log(
              'LoginScreen: User authenticated successfully',
              name: 'LoginScreen',
            );
            // Navigate to dashboard after successful authentication
            WidgetsBinding.instance.addPostFrameCallback((_) {
              context.go(AppRoutes.dashboard);
            });
          } else if (state is AuthLoading) {
            developer.log(
              'LoginScreen: Authentication in progress',
              name: 'LoginScreen',
            );
          }
        },
        child: _buildLoginContent(context, isWideScreen),
      ),
    );
  }

  Widget _buildLoginContent(BuildContext context, bool isWideScreen) {
    return Container(
      color: AppConstants.backgroundPrimary,
      child: Row(
        children: [
          // Left Panel - Information Section
          if (isWideScreen)
            Expanded(
              flex: 5,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      loginPrimaryColor,
                      loginPrimaryColor.withValues(alpha: 0.8),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(48.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Logo
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 80,
                            height: 80,
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Welcome Text
                        Text(
                          'ยินดีต้อนรับสู่',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 24,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppConstants.appName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ระบบจัดการและควบคุมทุกอย่างในที่เดียว',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 18,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 48),

                        // Features List
                        _buildFeatureItem(
                          Icons.dashboard_rounded,
                          'แดชบอร์ดที่ครบครัน',
                          'ติดตามและจัดการข้อมูลทั้งหมดได้อย่างมีประสิทธิภาพ',
                        ),
                        const SizedBox(height: 24),
                        _buildFeatureItem(
                          Icons.security_rounded,
                          'ความปลอดภัยสูง',
                          'ระบบรักษาความปลอดภัยข้อมูลระดับสูง',
                        ),
                        const SizedBox(height: 24),
                        _buildFeatureItem(
                          Icons.speed_rounded,
                          'ใช้งานง่ายและรวดเร็ว',
                          'ออกแบบมาเพื่อการใช้งานที่สะดวกและรวดเร็ว',
                        ),
                        const SizedBox(height: 24),
                        _buildFeatureItem(
                          Icons.analytics_rounded,
                          'รายงานและวิเคราะห์',
                          'ข้อมูลเชิงลึกและรายงานแบบเรียลไทม์',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Right Panel - Login Form
          Expanded(
            flex: isWideScreen ? 4 : 1,
            child: Container(
              color: Colors.white,
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(
                      isWideScreen ? 48.0 : AppConstants.paddingLarge,
                    ),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 450),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Mobile Logo (only shown on small screens)
                          if (!isWideScreen) ...[
                            Center(
                              child: Image.asset(
                                'assets/images/logo.png',
                                width: 64,
                                height: 64,
                              ),
                            ),
                            const SizedBox(height: AppConstants.paddingLarge),
                          ],

                          // Title
                          Text(
                            'เข้าสู่ระบบ',
                            style: Theme.of(context).textTheme.headlineLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppConstants.textPrimary,
                                  fontSize: 32,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'กรุณาเข้าสู่ระบบเพื่อดำเนินการต่อ',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: AppConstants.textSecondary,
                                  fontWeight: FontWeight.w400,
                                ),
                          ),
                          const SizedBox(height: 40),

                          // Login Form
                          Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Email Label
                                Text(
                                  'อีเมล',
                                  style: TextStyle(
                                    color: AppConstants.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Email Field
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      AppConstants.borderRadiusMedium,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.grey.withValues(
                                          alpha: 0.1,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    cursorColor: loginPrimaryColor,
                                    decoration: InputDecoration(
                                      hintText: 'example@email.com',
                                      prefixIcon: Icon(
                                        Icons.email_outlined,
                                        color: AppConstants.textSecondary,
                                        size: 20,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.borderRadiusMedium,
                                        ),
                                        borderSide: BorderSide(
                                          color: AppConstants.textSecondary
                                              .withValues(alpha: 0.2),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.borderRadiusMedium,
                                        ),
                                        borderSide: BorderSide(
                                          color: AppConstants.textSecondary
                                              .withValues(alpha: 0.2),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.borderRadiusMedium,
                                        ),
                                        borderSide: BorderSide(
                                          color: loginPrimaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      filled: true,
                                      fillColor: AppConstants.surfaceColor,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 16,
                                          ),
                                    ),
                                    validator: (value) {
                                      developer.log(
                                        'LoginScreen: Validating email: $value',
                                        name: 'LoginScreen',
                                      );
                                      if (value == null || value.isEmpty) {
                                        developer.log(
                                          'LoginScreen: Email validation failed - empty',
                                          name: 'LoginScreen',
                                        );
                                        return 'กรุณากรอกอีเมล';
                                      }
                                      if (!RegExp(
                                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                      ).hasMatch(value)) {
                                        developer.log(
                                          'LoginScreen: Email validation failed - invalid format',
                                          name: 'LoginScreen',
                                        );
                                        return 'กรุณากรอกอีเมลให้ถูกต้อง';
                                      }
                                      developer.log(
                                        'LoginScreen: Email validation passed',
                                        name: 'LoginScreen',
                                      );
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Password Label
                                Text(
                                  'รหัสผ่าน',
                                  style: TextStyle(
                                    color: AppConstants.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Password Field
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      AppConstants.borderRadiusMedium,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.grey.withValues(
                                          alpha: 0.1,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: TextFormField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    cursorColor: loginPrimaryColor,
                                    decoration: InputDecoration(
                                      hintText: 'กรอกรหัสผ่านของคุณ',
                                      prefixIcon: Icon(
                                        Icons.lock_outline,
                                        color: AppConstants.textSecondary,
                                        size: 20,
                                      ),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: AppConstants.textSecondary,
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          developer.log(
                                            'LoginScreen: Toggle password visibility',
                                            name: 'LoginScreen',
                                          );
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.borderRadiusMedium,
                                        ),
                                        borderSide: BorderSide(
                                          color: AppConstants.textSecondary
                                              .withValues(alpha: 0.2),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.borderRadiusMedium,
                                        ),
                                        borderSide: BorderSide(
                                          color: AppConstants.textSecondary
                                              .withValues(alpha: 0.2),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppConstants.borderRadiusMedium,
                                        ),
                                        borderSide: BorderSide(
                                          color: loginPrimaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      filled: true,
                                      fillColor: AppConstants.surfaceColor,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 16,
                                          ),
                                    ),
                                    validator: (value) {
                                      developer.log(
                                        'LoginScreen: Validating password: ${value != null ? '*' * value.length : 'null'}',
                                        name: 'LoginScreen',
                                      );
                                      if (value == null || value.isEmpty) {
                                        developer.log(
                                          'LoginScreen: Password validation failed - empty',
                                          name: 'LoginScreen',
                                        );
                                        return 'กรุณากรอกรหัสผ่าน';
                                      }
                                      if (value.length < 6) {
                                        developer.log(
                                          'LoginScreen: Password validation failed - too short (${value.length} chars)',
                                          name: 'LoginScreen',
                                        );
                                        return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
                                      }
                                      developer.log(
                                        'LoginScreen: Password validation passed',
                                        name: 'LoginScreen',
                                      );
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Remember Me & Forgot Password Row
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: Checkbox(
                                            value: _rememberMe,
                                            activeColor: loginPrimaryColor,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            onChanged: (value) {
                                              developer.log(
                                                'LoginScreen: Remember me changed to: $value',
                                                name: 'LoginScreen',
                                              );
                                              setState(() {
                                                _rememberMe = value ?? false;
                                              });
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'จดจำการเข้าสู่ระบบ',
                                          style: TextStyle(
                                            color: AppConstants.textSecondary,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        developer.log(
                                          'LoginScreen: Forgot password button pressed',
                                          name: 'LoginScreen',
                                        );
                                        // TODO: Implement forgot password
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: loginPrimaryColor,
                                        padding: EdgeInsets.zero,
                                      ),
                                      child: Text(
                                        'ลืมรหัสผ่าน?',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 32),

                                // Login Button
                                BlocBuilder<AuthBloc, AuthState>(
                                  builder: (context, state) {
                                    return SizedBox(
                                      width: double.infinity,
                                      height: 56,
                                      child: ElevatedButton(
                                        onPressed: state is AuthLoading
                                            ? null
                                            : _handleLogin,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: loginPrimaryColor,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppConstants.borderRadiusMedium,
                                            ),
                                          ),
                                          elevation: 0,
                                          shadowColor: Colors.transparent,
                                        ),
                                        child: state is AuthLoading
                                            ? const SizedBox(
                                                width: 24,
                                                height: 24,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.white),
                                                ),
                                              )
                                            : Text(
                                                'เข้าสู่ระบบ',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
