import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:developer' as developer;
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import '../../services/zone_service.dart';

class AddAdminScreen extends StatefulWidget {
  const AddAdminScreen({super.key});

  @override
  State<AddAdminScreen> createState() => _AddAdminScreenState();
}

class _AddAdminScreenState extends State<AddAdminScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isSuperAdmin = false;
  final Color _primaryColor = const Color(0xFF0BC514);

  List<Zone> _availableZones = [];
  List<String> _selectedZoneIds = [];
  bool _loadingZones = true;
  bool _currentUserIsSuperAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkCurrentUserStatus();
    _loadZones();
  }

  Future<void> _checkCurrentUserStatus() async {
    try {
      final zoneService = ZoneService();
      final isSuperAdmin = await zoneService.isSuperAdmin();
      setState(() {
        _currentUserIsSuperAdmin = isSuperAdmin;
      });
    } catch (e) {
      developer.log('Error checking user status: $e', name: 'AddAdminScreen');
    }
  }

  Future<void> _loadZones() async {
    try {
      final zoneService = ZoneService();
      // If current user is Super Admin, load all zones
      // Otherwise, load only their assigned zones
      final zones = _currentUserIsSuperAdmin
          ? await zoneService.getAllZones()
          : await zoneService.getAdminZones();
      setState(() {
        _availableZones = zones;
        _loadingZones = false;
      });
    } catch (e) {
      developer.log('Error loading zones: $e', name: 'AddAdminScreen');
      setState(() {
        _loadingZones = false;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _addAdmin() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate zone selection for non-super admins
    if (!_isSuperAdmin && _selectedZoneIds.isEmpty) {
      final message = _currentUserIsSuperAdmin
          ? 'กรุณาเลือกโซนอย่างน้อย 1 โซน หรือตั้งเป็น Super Admin'
          : 'กรุณาเลือกโซนอย่างน้อย 1 โซน';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      developer.log(
        'AddAdminScreen: Adding admin user',
        name: 'AddAdminScreen',
      );

      final supabaseService = SupabaseService();

      // สร้าง admin user โดยตรงในฐานข้อมูล
      final response = await supabaseService.client.rpc(
        'create_admin_user',
        params: {
          'p_email': _emailController.text.trim(),
          'p_password': _passwordController.text,
          'p_full_name': _nameController.text.trim(),
        },
      );

      final result = response as Map<String, dynamic>;

      if (result['success'] == true) {
        final userId = result['user_id'] as String;

        developer.log(
          'AddAdminScreen: Admin user created successfully with ID: $userId',
          name: 'AddAdminScreen',
        );

        // Set Super Admin status if checked
        if (_isSuperAdmin) {
          await supabaseService.updateAdminSuperStatus(userId, true);
          developer.log(
            'AddAdminScreen: Set as Super Admin',
            name: 'AddAdminScreen',
          );
        } else {
          // Assign zones for non-super admins
          final zoneService = ZoneService();
          for (final zoneId in _selectedZoneIds) {
            await zoneService.assignZoneToAdmin(userId, zoneId);
          }
          developer.log(
            'AddAdminScreen: Assigned ${_selectedZoneIds.length} zones',
            name: 'AddAdminScreen',
          );
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'เพิ่มแอดมินสำเร็จ'),
              backgroundColor: _primaryColor,
            ),
          );

          // ล้างฟอร์ม
          _formKey.currentState!.reset();
          _emailController.clear();
          _nameController.clear();
          _passwordController.clear();
          setState(() {
            _selectedZoneIds.clear();
            _isSuperAdmin = false;
          });
        }
      } else {
        throw Exception(result['message'] ?? 'Failed to create admin user');
      }
    } catch (e) {
      developer.log(
        'AddAdminScreen: Error adding admin: $e',
        name: 'AddAdminScreen',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาด: ${e.toString()}'),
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
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('เพิ่มแอดมิน'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
        iconTheme: IconThemeData(color: _primaryColor),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Section
            _buildHeader(),
            const SizedBox(height: 32),

            // Content
            _buildContent(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'เพิ่มแอดมินใหม่',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'กรอกข้อมูลแอดมินที่ต้องการเพิ่ม',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: _primaryColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // ชื่อ
              _buildTextField(
                controller: _nameController,
                labelText: 'ชื่อ-นามสกุล',
                icon: Icons.person_rounded,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'กรุณากรอกชื่อ-นามสกุล';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // อีเมล
              _buildTextField(
                controller: _emailController,
                labelText: 'อีเมล',
                icon: Icons.email_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'กรุณากรอกอีเมล';
                  }
                  if (!RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  ).hasMatch(value)) {
                    return 'กรุณากรอกอีเมลให้ถูกต้อง';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // รหัสผ่าน
              _buildPasswordField(),
              const SizedBox(height: 24),

              // Super Admin Toggle (only for Super Admins)
              if (_currentUserIsSuperAdmin) _buildSuperAdminToggle(),
              if (_currentUserIsSuperAdmin) const SizedBox(height: 16),

              // Zone Selection
              // For Super Admins: show only if not Super Admin toggle is off
              // For Regular Admins: always show (they can only add admins for their zones)
              if (_currentUserIsSuperAdmin && !_isSuperAdmin ||
                  !_currentUserIsSuperAdmin)
                _buildZoneSelection(),
              if (_currentUserIsSuperAdmin && !_isSuperAdmin ||
                  !_currentUserIsSuperAdmin)
                const SizedBox(height: 24),

              // ปุ่มเพิ่มแอดมิน
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          prefixIcon: Icon(icon, color: _primaryColor),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildPasswordField() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      child: TextFormField(
        controller: _passwordController,
        obscureText: _obscurePassword,
        decoration: InputDecoration(
          labelText: 'รหัสผ่าน',
          labelStyle: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          prefixIcon: Icon(Icons.lock_rounded, color: _primaryColor),
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              color: _primaryColor,
            ),
            onPressed: () {
              setState(() {
                _obscurePassword = !_obscurePassword;
              });
            },
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'กรุณากรอกรหัสผ่าน';
          }
          if (value.length < 6) {
            return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildSuperAdminToggle() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.admin_panel_settings_rounded, color: _primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Super Admin',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  'สามารถเข้าถึงทุกโซนและจัดการแอดมินอื่นได้',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isSuperAdmin,
            onChanged: (value) {
              setState(() {
                _isSuperAdmin = value;
                if (value) {
                  _selectedZoneIds.clear();
                }
              });
            },
            activeColor: _primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildZoneSelection() {
    if (_loadingZones) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _primaryColor.withValues(alpha: 0.2)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_rounded, color: _primaryColor, size: 20),
              const SizedBox(width: 8),
              Text(
                _currentUserIsSuperAdmin
                    ? 'เลือกโซนที่ดูแล'
                    : 'เลือกโซนที่ดูแล (เฉพาะโซนของคุณ)',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _availableZones.map((zone) {
              final isSelected = _selectedZoneIds.contains(zone.id);
              return FilterChip(
                label: Text(zone.name),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedZoneIds.add(zone.id);
                    } else {
                      _selectedZoneIds.remove(zone.id);
                    }
                  });
                },
                selectedColor: _primaryColor.withValues(alpha: 0.2),
                checkmarkColor: _primaryColor,
                labelStyle: TextStyle(
                  color: isSelected
                      ? _primaryColor
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
                side: BorderSide(
                  color: isSelected
                      ? _primaryColor
                      : Colors.grey.withValues(alpha: 0.3),
                ),
              );
            }).toList(),
          ),
          if (_selectedZoneIds.isNotEmpty) const SizedBox(height: 8),
          if (_selectedZoneIds.isNotEmpty)
            Text(
              'เลือกแล้ว ${_selectedZoneIds.length} โซน',
              style: TextStyle(
                fontSize: 12,
                color: _primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _addAdmin,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Theme.of(context).colorScheme.surface,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Text(
                'เพิ่มแอดมิน',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}
