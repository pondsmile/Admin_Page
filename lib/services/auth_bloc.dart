import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import 'supabase_service.dart';
import 'session_manager.dart';

// Events
abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginRequested(this.email, this.password);

  @override
  List<Object?> get props => [email, password];
}

class AuthLogoutRequested extends AuthEvent {}

class AuthCheckRequested extends AuthEvent {}

// States
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final User user;

  const AuthAuthenticated(this.user);

  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

// Bloc
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SupabaseService _supabaseService;
  final SessionManager _sessionManager = SessionManager();

  AuthBloc(this._supabaseService) : super(AuthInitial()) {
    on<AuthLoginRequested>(_onAuthLoginRequested);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
    on<AuthCheckRequested>(_onAuthCheckRequested);
  }

  Future<void> _onAuthLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final response = await _supabaseService.signInWithEmail(
        event.email,
        event.password,
      );

      if (response.user != null) {
        // Check if user is admin
        try {
          developer.log(
            'AuthBloc: Checking admin user with ID: ${response.user!.id}',
            name: 'AuthBloc',
          );

          // ตรวจสอบด้วย email แทน id
          final userData = await _supabaseService.client
              .from('users')
              .select()
              .eq('email', response.user!.email ?? '')
              .eq('role', 'admin')
              .maybeSingle();

          developer.log(
            'AuthBloc: User data found: ${userData != null}',
            name: 'AuthBloc',
          );

          if (userData != null) {
            developer.log(
              'AuthBloc: Admin user found, logging in',
              name: 'AuthBloc',
            );
            await _supabaseService.logLogin();
            // Save login date for daily auto-logout
            await _sessionManager.saveLoginDate();
            emit(AuthAuthenticated(response.user!));
          } else {
            developer.log(
              'AuthBloc: Admin user not found, signing out',
              name: 'AuthBloc',
            );
            // Log failed login - not an admin
            await _supabaseService.logLoginFailure(
              event.email,
              'User is not an admin',
            );
            await _supabaseService.signOut();
            emit(const AuthError('คุณไม่มีสิทธิ์เข้าถึงระบบ Admin'));
          }
        } catch (e) {
          developer.log(
            'AuthBloc: Error checking admin user: $e',
            name: 'AuthBloc',
          );
          // Log failed login - error checking admin
          await _supabaseService.logLoginFailure(
            event.email,
            'Error checking admin user: $e',
          );
          await _supabaseService.signOut();
          emit(const AuthError('คุณไม่มีสิทธิ์เข้าถึงระบบ Admin'));
        }
      } else {
        // Log failed login - invalid credentials
        await _supabaseService.logLoginFailure(
          event.email,
          'Invalid email or password',
        );
        emit(const AuthError('อีเมลหรือรหัสผ่านไม่ถูกต้อง'));
      }
    } catch (e) {
      // Log failed login - authentication error
      await _supabaseService.logLoginFailure(
        event.email,
        'Authentication error: $e',
      );
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      // Log logout activity before signing out
      await _supabaseService.logLogout();

      // ออกจากระบบ Supabase
      await _supabaseService.signOut();

      // Clear login date
      await _sessionManager.clearLoginDate();

      // Clear zone selection from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('selected_zone_id');

      // รอสักครู่เพื่อให้ Supabase จัดการ session เรียบร้อย
      await Future.delayed(const Duration(milliseconds: 200));

      // ตรวจสอบว่า session ถูกลบแล้วจริงๆ
      final isStillAuthenticated = await _supabaseService.isAuthenticated();

      if (!isStillAuthenticated) {
        emit(AuthUnauthenticated());
      } else {
        // ถ้ายังมี session อยู่ ให้ลองอีกครั้ง
        await Future.delayed(const Duration(milliseconds: 500));
        await _supabaseService.signOut();
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      // แม้จะเกิด error ก็ให้ออกจากระบบ
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final user = _supabaseService.currentUser;
      if (user != null) {
        // Check if user is admin
        try {
          final userData = await _supabaseService.client
              .from('users')
              .select()
              .eq('id', user.id)
              .eq('role', 'admin')
              .maybeSingle();

          if (userData != null) {
            emit(AuthAuthenticated(user));
          } else {
            await _supabaseService.signOut();
            emit(AuthUnauthenticated());
          }
        } catch (e) {
          await _supabaseService.signOut();
          emit(AuthUnauthenticated());
        }
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthUnauthenticated());
    }
  }
}
