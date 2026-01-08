import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../../services/auth_bloc.dart';
import '../../services/supabase_service.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  File? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isLoading = false;
  String? _currentAvatarUrl;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _loadUserData() async {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      final user = authState.user;
      _emailController.text = user.email ?? '';

      // ใช้ชื่อจาก metadata หรือ email
      if (user.userMetadata != null &&
          user.userMetadata!['full_name'] != null) {
        _nameController.text = user.userMetadata!['full_name'];
      } else {
        final emailParts = user.email?.split('@') ?? ['User'];
        _nameController.text = emailParts[0];
      }

      // โหลดรูปโปรไฟล์จากตาราง users
      try {
        final supabase = SupabaseService();
        final userData = await supabase.getUserData(user.id);

        if (userData != null) {
          // ใช้ชื่อจากตาราง users ถ้ามี
          if (userData['full_name'] != null) {
            _nameController.text = userData['full_name'];
          }

          // ใช้รูปโปรไฟล์จากคอลัมน์ google_picture
          if (userData['google_picture'] != null) {
            _currentAvatarUrl = userData['google_picture'];
            print('Loaded avatar URL from users table: $_currentAvatarUrl');
          } else {
            print('No google_picture found in users table');
          }
        }
      } catch (e) {
        print('Error loading user data: $e');
        // ถ้าโหลดไม่สำเร็จ ให้ใช้จาก metadata
        if (user.userMetadata != null &&
            user.userMetadata!['avatar_url'] != null) {
          _currentAvatarUrl = user.userMetadata!['avatar_url'];
        }
      }

      // อัปเดต UI หลังจากโหลดข้อมูลเสร็จ
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );

    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _selectedImageBytes = bytes;
        if (!kIsWeb) {
          _selectedImage = File(image.path);
        }
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        final user = authState.user;
        String? avatarUrl = _currentAvatarUrl;

        // อัปโหลดรูปถ้ามีการเลือกใหม่
        if (_selectedImageBytes != null) {
          final supabase = SupabaseService();

          try {
            // สร้างไฟล์ชั่วคราวจาก bytes
            final tempDir = await Directory.systemTemp.createTemp(
              'avatar_upload',
            );
            final tempFile = File('${tempDir.path}/temp_avatar.jpg');
            await tempFile.writeAsBytes(_selectedImageBytes!);

            // ใช้ฟังก์ชัน uploadUserProfilePicture ที่จะบันทึกลงในคอลัมน์ google_picture
            avatarUrl = await supabase.uploadUserProfilePicture(
              tempFile,
              user.id,
            );

            // ลบไฟล์ชั่วคราว
            await tempFile.delete();
            await tempDir.delete();

            if (avatarUrl == null) {
              // ถ้าอัปโหลดไม่สำเร็จ ให้ใช้ URL เดิม
              avatarUrl = _currentAvatarUrl;
            }
          } catch (e) {
            print('Error uploading avatar: $e');
            // ถ้าอัปโหลดไม่สำเร็จ ให้ใช้ URL เดิม
            avatarUrl = _currentAvatarUrl;
          }
        }

        // อัปเดตข้อมูลผู้ใช้ในตาราง users
        await SupabaseService().client
            .from('users')
            .update({
              'full_name': _nameController.text.trim(),
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', user.id);

        // อัปเดต metadata ของ auth user ด้วย
        final updatedMetadata = {
          ...user.userMetadata ?? {},
          'full_name': _nameController.text.trim(),
          if (avatarUrl != null) 'avatar_url': avatarUrl,
        };

        await SupabaseService().client.auth.updateUser(
          UserAttributes(data: updatedMetadata),
        );

        // รีเฟรชข้อมูลผู้ใช้
        context.read<AuthBloc>().add(AuthCheckRequested());

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('บันทึกข้อมูลสำเร็จ'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF0BC514);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            _buildHeader(context, primaryColor),
            const SizedBox(height: 32),

            // Profile Form
            _buildProfileForm(context, primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(
                Icons.arrow_back_rounded,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'ตั้งค่าโปรไฟล์',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'จัดการข้อมูลส่วนตัวและรูปโปรไฟล์',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildProfileForm(BuildContext context, Color primaryColor) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Avatar Section
              _buildAvatarSection(context, primaryColor),
              const SizedBox(height: 32),

              // Form Fields
              _buildFormFields(context, primaryColor),
              const SizedBox(height: 32),

              // Save Button
              _buildSaveButton(context, primaryColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection(BuildContext context, Color primaryColor) {
    return Column(
      children: [
        // Avatar Display
        Stack(
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: primaryColor.withValues(alpha: 0.3),
                  width: 3,
                ),
              ),
              child: ClipOval(
                child: _selectedImageBytes != null
                    ? Image.memory(_selectedImageBytes!, fit: BoxFit.cover)
                    : _currentAvatarUrl != null
                    ? Image.network(
                        _currentAvatarUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildDefaultAvatar(context, primaryColor);
                        },
                      )
                    : _buildDefaultAvatar(context, primaryColor),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primaryColor, primaryColor.withValues(alpha: 0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Avatar Actions
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _pickImage,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      primaryColor.withValues(alpha: 0.1),
                      primaryColor.withValues(alpha: 0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.2),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.photo_library_rounded,
                        color: primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'เลือกรูปโปรไฟล์',
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDefaultAvatar(BuildContext context, Color primaryColor) {
    return Container(
      color: primaryColor.withValues(alpha: 0.1),
      child: Icon(Icons.person_rounded, size: 60, color: primaryColor),
    );
  }

  Widget _buildFormFields(BuildContext context, Color primaryColor) {
    return Column(
      children: [
        // Name Field
        TextFormField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: 'ชื่อ',
            hintText: 'ใส่ชื่อของคุณ',
            prefixIcon: Icon(Icons.person_rounded, color: primaryColor),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: primaryColor.withValues(alpha: 0.3),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 2),
            ),
            filled: true,
            fillColor: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'กรุณาใส่ชื่อ';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // Email Field (Read-only)
        TextFormField(
          controller: _emailController,
          enabled: false,
          decoration: InputDecoration(
            labelText: 'อีเมล',
            prefixIcon: Icon(
              Icons.email_rounded,
              color: primaryColor.withValues(alpha: 0.5),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: primaryColor.withValues(alpha: 0.2),
              ),
            ),
            filled: true,
            fillColor: Theme.of(
              context,
            ).colorScheme.surfaceVariant.withValues(alpha: 0.1),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton(BuildContext context, Color primaryColor) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Text(
                'บันทึกการเปลี่ยนแปลง',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}
