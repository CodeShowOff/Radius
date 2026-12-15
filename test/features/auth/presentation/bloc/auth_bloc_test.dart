import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:radius/core/error/failures.dart';
import 'package:radius/features/auth/domain/entities/user.dart';
import 'package:radius/features/auth/domain/repositories/i_auth_repository.dart';
import 'package:radius/features/auth/presentation/bloc/auth_bloc.dart';

class MockAuthRepository extends Mock implements IAuthRepository {}

void main() {
  late MockAuthRepository mockAuthRepository;

  AuthBloc buildAuthBloc() => AuthBloc(
        authRepository: mockAuthRepository,
        clearAppData: () async {},
        setFirestoreNetworkEnabled: (_) async {},
      );

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    when(() => mockAuthRepository.authStateChanges)
        .thenAnswer((_) => const Stream.empty());
  });

  group('AuthBloc', () {
    final testUser = User(
      id: 'test-id',
      email: 'test@example.com',
      displayName: 'Test User',
      username: 'testuser',
      createdAt: DateTime.now(),
    );

    test('initial state is AuthInitial', () async {
      final authBloc = buildAuthBloc();
      expect(authBloc.state, isA<AuthInitial>());
      await authBloc.close();
    });

    blocTest<AuthBloc, AuthState>(
      'emits [AuthAuthenticated] when AuthCheckRequested succeeds with verified user',
      build: () {
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => Right(testUser));
        when(() => mockAuthRepository.isEmailVerified).thenReturn(true);
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [
        isA<AuthAuthenticated>().having((s) => s.user, 'user', testUser),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthUnauthenticated] when AuthCheckRequested returns null',
      build: () {
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Right(null));
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [
        isA<AuthUnauthenticated>(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthAwaitingEmailVerification] when user email not verified',
      build: () {
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => Right(testUser));
        when(() => mockAuthRepository.isEmailVerified).thenReturn(false);
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [
        isA<AuthAwaitingEmailVerification>()
            .having((s) => s.email, 'email', testUser.email)
            .having((s) => s.user, 'user', testUser),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthUnauthenticated] when AuthCheckRequested fails',
      build: () {
        when(() => mockAuthRepository.getCurrentUser())
            .thenAnswer((_) async => const Left(ServerFailure(message: 'Connection error')));
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthCheckRequested()),
      expect: () => [
        isA<AuthUnauthenticated>(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthUnauthenticated] when sign out succeeds',
      build: () {
        when(() => mockAuthRepository.signOut())
            .thenAnswer((_) async => const Right(null));
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthUnauthenticated>(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthError] when sign out fails',
      build: () {
        when(() => mockAuthRepository.signOut())
            .thenAnswer((_) async => const Left(ServerFailure(message: 'Sign out failed')));
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthError>().having((s) => s.message, 'message', 'Sign out failed'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthAuthenticated] when sign in succeeds with verified email',
      build: () {
        when(() => mockAuthRepository.signInWithEmail(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenAnswer((_) async => Right(testUser));
        when(() => mockAuthRepository.isEmailVerified).thenReturn(true);
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthSignInRequested(
        email: 'test@example.com',
        password: 'password123',
      )),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthAuthenticated>().having((s) => s.user, 'user', testUser),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthError] when sign in fails',
      build: () {
        when(() => mockAuthRepository.signInWithEmail(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenAnswer((_) async => const Left(AuthFailure(message: 'Invalid credentials')));
        return buildAuthBloc();
      },
      act: (bloc) => bloc.add(const AuthSignInRequested(
        email: 'test@example.com',
        password: 'wrongpassword',
      )),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthError>().having((s) => s.message, 'message', 'Invalid credentials'),
      ],
    );
  });
}
