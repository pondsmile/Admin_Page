import 'dart:async';
import 'package:flutter/material.dart';
import '../../constants/app_constants.dart';
import '../../services/supabase_service.dart';
import 'rider_locations_map_view.dart';

class RiderLocationsScreen extends StatefulWidget {
  const RiderLocationsScreen({super.key});

  @override
  State<RiderLocationsScreen> createState() => _RiderLocationsScreenState();
}

class _RiderLocationsScreenState extends State<RiderLocationsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<Map<String, dynamic>> _locations = [];
  bool _isLoading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadLocations(); // โหลดครั้งแรก แสดง loading
    // Auto-refresh ทุก 10 วินาที (ไม่แสดง loading)
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _loadLocations(showLoading: false);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadLocations({bool showLoading = true}) async {
    try {
      if (showLoading) {
        setState(() {
          _isLoading = true;
        });
      }

      // ดึงตำแหน่งล่าสุดของแต่ละไรเดอร์โดยใช้ SQL Function
      final response = await _supabaseService.client.rpc(
        'get_latest_rider_locations',
      );

      setState(() {
        _locations = List<Map<String, dynamic>>.from(response);
        if (showLoading) {
          _isLoading = false;
        }
      });
    } catch (e) {
      print('Error loading rider locations: $e');
      if (showLoading) {
        setState(() {
          _isLoading = false;
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('เกิดข้อผิดพลาดในการโหลดข้อมูล: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundPrimary,
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('กำลังโหลดข้อมูล...'),
                ],
              ),
            )
          : RiderLocationsMapView(locations: _locations, selectedStatus: 'all'),
    );
  }
}
