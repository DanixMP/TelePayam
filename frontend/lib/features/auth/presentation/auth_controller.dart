import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:university_messenger/core/network/api_exception.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/auth/domain/auth_repository.dart';

enum AuthFlowStage { booting, signedOut, codeRequested, authenticated }

class AuthState {
  const AuthState({
    this.stage = AuthFlowStage.booting,
    this.isBusy = false,
    this.isCheckingSession = false,
    this.phone,
    this.retryAfter = 0,
    this.developmentCode,
    this.account,
    this.errorCode,
    this.studentDraft,
    this.professorDraft,
    this.lastChecked,
  });

  final AuthFlowStage stage;
  final bool isBusy;
  final bool isCheckingSession;
  final String? phone;
  final int retryAfter;
  final String? developmentCode;
  final Account? account;
  final String? errorCode;
  final StudentProfileDraft? studentDraft;
  final ProfessorProfileDraft? professorDraft;
  final DateTime? lastChecked;

  AuthState copyWith({
    AuthFlowStage? stage,
    bool? isBusy,
    bool? isCheckingSession,
    String? phone,
    int? retryAfter,
    String? developmentCode,
    bool clearDevelopmentCode = false,
    Account? account,
    bool clearAccount = false,
    String? errorCode,
    bool clearError = false,
    StudentProfileDraft? studentDraft,
    bool clearStudentDraft = false,
    ProfessorProfileDraft? professorDraft,
    bool clearProfessorDraft = false,
    DateTime? lastChecked,
  }) => AuthState(
    stage: stage ?? this.stage,
    isBusy: isBusy ?? this.isBusy,
    isCheckingSession: isCheckingSession ?? this.isCheckingSession,
    phone: phone ?? this.phone,
    retryAfter: retryAfter ?? this.retryAfter,
    developmentCode: clearDevelopmentCode
        ? null
        : developmentCode ?? this.developmentCode,
    account: clearAccount ? null : account ?? this.account,
    errorCode: clearError ? null : errorCode ?? this.errorCode,
    studentDraft: clearStudentDraft ? null : studentDraft ?? this.studentDraft,
    professorDraft: clearProfessorDraft
        ? null
        : professorDraft ?? this.professorDraft,
    lastChecked: lastChecked ?? this.lastChecked,
  );
}

class AuthController extends ChangeNotifier {
  AuthController({
    required AuthRepository repository,
    required TokenStore tokenStore,
    required AccountCache accountCache,
  }) : _repository = repository,
       _tokenStore = tokenStore,
       _accountCache = accountCache {
    unawaited(_start());
  }

  final AuthRepository _repository;
  final TokenStore _tokenStore;
  final AccountCache _accountCache;
  final Completer<void> _localSessionReady = Completer<void>();
  StoredTokens? _tokens;
  AuthState _state = const AuthState();

  AuthState get state => _state;

  /// Completes once the locally cached session has been restored.
  Future<void> get localSessionReady => _localSessionReady.future;

  void _setState(AuthState value) {
    _state = value;
    notifyListeners();
  }

  Future<void> _start() async {
    await _restoreLocalSession();
    if (!_localSessionReady.isCompleted) _localSessionReady.complete();
    await _verifySession();
  }

  Future<void> _restoreLocalSession() async {
    try {
      _tokens = await _tokenStore.read();
    } catch (_) {
      _tokens = null;
    }
    if (_tokens == null) {
      _setState(const AuthState(stage: AuthFlowStage.signedOut));
      return;
    }
    Account? cachedAccount;
    try {
      cachedAccount = await _accountCache.read();
    } catch (_) {
      cachedAccount = null;
    }
    if (cachedAccount == null) {
      _setState(
        const AuthState(
          stage: AuthFlowStage.booting,
          isCheckingSession: true,
        ),
      );
      return;
    }
    _setState(
      AuthState(
        stage: AuthFlowStage.authenticated,
        account: cachedAccount,
        isCheckingSession: true,
      ),
    );
  }

  Future<void> _verifySession() async {
    final tokens = _tokens;
    if (tokens == null) {
      _setState(const AuthState(stage: AuthFlowStage.signedOut));
      return;
    }
    final hasCachedAccount =
        _state.stage == AuthFlowStage.authenticated && _state.account != null;
    if (hasCachedAccount) {
      if (!_state.isCheckingSession) {
        _setState(_state.copyWith(isCheckingSession: true));
      }
    } else {
      _setState(
        _state.copyWith(
          stage: AuthFlowStage.booting,
          isCheckingSession: true,
          clearError: true,
        ),
      );
    }
    try {
      final account = await _repository.getMe(tokens.accessToken);
      if (!identical(_tokens, tokens)) return;
      await _cacheAccount(account);
      if (!identical(_tokens, tokens)) return;
      _setState(
        AuthState(
          stage: AuthFlowStage.authenticated,
          account: account,
          lastChecked: DateTime.now(),
        ),
      );
    } on ApiException catch (error) {
      if (!identical(_tokens, tokens)) return;
      if (error.code == 'network_error') {
        _handleNetworkFailure(cached: hasCachedAccount);
        return;
      }
      if (error.statusCode != 401 && error.code != 'invalid_access_token') {
        _handleNetworkFailure(cached: hasCachedAccount);
        return;
      }
      try {
        final session = await _repository.refresh(tokens.refreshToken);
        if (!identical(_tokens, tokens)) return;
        await _acceptSession(session);
      } on ApiException catch (refreshError) {
        if (!identical(_tokens, tokens)) return;
        if (refreshError.code == 'network_error') {
          _handleNetworkFailure(cached: hasCachedAccount);
          return;
        }
        await _clearExpiredSession();
      } catch (_) {
        if (!identical(_tokens, tokens)) return;
        _handleNetworkFailure(cached: hasCachedAccount);
      }
    } catch (_) {
      if (!identical(_tokens, tokens)) return;
      _handleNetworkFailure(cached: hasCachedAccount);
    }
  }

  void _handleNetworkFailure({required bool cached}) {
    if (cached) {
      _setState(
        _state.copyWith(
          isCheckingSession: false,
          errorCode: 'network_error',
        ),
      );
    } else {
      _setState(
        const AuthState(
          stage: AuthFlowStage.booting,
          errorCode: 'network_error',
        ),
      );
    }
  }

  Future<void> _clearExpiredSession() async {
    await _tokenStore.clear();
    await _accountCache.clear();
    _tokens = null;
    _setState(
      const AuthState(
        stage: AuthFlowStage.signedOut,
        errorCode: 'session_expired',
      ),
    );
  }

  Future<void> retryBootstrap() async {
    if (!_localSessionReady.isCompleted) {
      await _localSessionReady.future;
    }
    if (_state.isCheckingSession) return;
    await _verifySession();
  }

  Future<bool> requestOtp(String phone) async {
    _setState(_state.copyWith(isBusy: true, clearError: true));
    try {
      final challenge = await _repository.requestOtp(phone);
      _setState(
        _state.copyWith(
          stage: AuthFlowStage.codeRequested,
          isBusy: false,
          phone: phone,
          retryAfter: challenge.retryAfter,
          developmentCode: challenge.developmentCode,
          clearError: true,
        ),
      );
      return true;
    } on ApiException catch (error) {
      _setState(_state.copyWith(isBusy: false, errorCode: error.code));
      return false;
    } catch (_) {
      _setState(_state.copyWith(isBusy: false, errorCode: 'network_error'));
      return false;
    }
  }

  Future<bool> verifyOtp(String code) async {
    final phone = _state.phone;
    if (phone == null) return false;
    _setState(_state.copyWith(isBusy: true, clearError: true));
    try {
      final session = await _repository.verifyOtp(
        phone: phone,
        code: code,
        platform: defaultTargetPlatform.name,
        deviceName: defaultTargetPlatform.name,
      );
      await _acceptSession(session);
      return true;
    } on ApiException catch (error) {
      _setState(_state.copyWith(isBusy: false, errorCode: error.code));
      return false;
    } catch (_) {
      _setState(_state.copyWith(isBusy: false, errorCode: 'network_error'));
      return false;
    }
  }

  Future<void> _acceptSession(AuthSession session) async {
    _tokens = StoredTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    await _tokenStore.write(_tokens!);
    await _cacheAccount(session.account);
    _setState(
      _state.copyWith(
        stage: AuthFlowStage.authenticated,
        isBusy: false,
        isCheckingSession: false,
        account: session.account,
        clearError: true,
      ),
    );
  }

  void stageStudentProfile(StudentProfileDraft draft) {
    _setState(_state.copyWith(studentDraft: draft, clearError: true));
  }

  void stageProfessorProfile(ProfessorProfileDraft draft) {
    _setState(_state.copyWith(professorDraft: draft, clearError: true));
  }

  Future<bool> submitStudentProfile() => _submitProfile(
    () => _repository.submitStudentProfile(
      _tokens!.accessToken,
      _state.studentDraft!,
    ),
  );

  Future<bool> submitProfessorProfile() => _submitProfile(
    () => _repository.submitProfessorProfile(
      _tokens!.accessToken,
      _state.professorDraft!,
    ),
  );

  Future<bool> _submitProfile(Future<Account> Function() request) async {
    _setState(_state.copyWith(isBusy: true, clearError: true));
    try {
      final account = await request();
      await _cacheAccount(account);
      _setState(
        _state.copyWith(
          account: account,
          isBusy: false,
          clearStudentDraft: true,
          clearProfessorDraft: true,
          clearError: true,
        ),
      );
      return true;
    } on ApiException catch (error) {
      _setState(_state.copyWith(isBusy: false, errorCode: error.code));
      return false;
    } catch (_) {
      _setState(_state.copyWith(isBusy: false, errorCode: 'network_error'));
      return false;
    }
  }

  Future<bool> refreshStatus() async {
    final tokens = _tokens;
    if (tokens == null) return false;
    final previous = _state.account;
    _setState(_state.copyWith(isBusy: true, clearError: true));
    try {
      final account = await _repository.getMe(tokens.accessToken);
      if (!identical(_tokens, tokens)) return false;
      // A profile save may have completed while the status request was in flight.
      final useResponse = identical(_state.account, previous);
      final cacheWrite = useResponse ? _cacheAccount(account) : null;
      _setState(
        _state.copyWith(
          account: useResponse ? account : null,
          isBusy: false,
          lastChecked: DateTime.now(),
          clearError: true,
        ),
      );
      await cacheWrite;
      return true;
    } on ApiException catch (error) {
      if (identical(_tokens, tokens)) {
        _setState(_state.copyWith(isBusy: false, errorCode: error.code));
      }
      return false;
    } catch (_) {
      if (identical(_tokens, tokens)) {
        _setState(_state.copyWith(isBusy: false, errorCode: 'network_error'));
      }
      return false;
    }
  }

  Future<void> applyProfile(Account account) async {
    if (_tokens == null || _state.account?.id != account.id) return;
    _setState(_state.copyWith(account: account));
    await _cacheAccount(account);
  }

  Future<void> _cacheAccount(Account account) async {
    try {
      await _accountCache.write(account);
    } catch (error, stackTrace) {
      // The cache enables offline startup, but it must never invalidate a
      // session that the server has already authenticated successfully.
      debugPrint('Account cache write failed: $error\n$stackTrace');
    }
  }

  void restartPhoneEntry() {
    _setState(const AuthState(stage: AuthFlowStage.signedOut));
  }

  void clearError() => _setState(_state.copyWith(clearError: true));

  Future<void> logout() async {
    final tokens = _tokens;
    _tokens = null;
    _setState(_state.copyWith(isBusy: true, clearError: true));
    if (tokens != null) {
      try {
        await _repository.logout(tokens.accessToken, tokens.refreshToken);
      } catch (_) {
        // Local logout must still complete when the session is already invalid.
      }
    }
    await _tokenStore.clear();
    await _accountCache.clearSessionData();
    _setState(const AuthState(stage: AuthFlowStage.signedOut));
  }
}
