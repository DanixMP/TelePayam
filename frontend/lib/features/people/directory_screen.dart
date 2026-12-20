import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({this.initialQuery = '', super.key});
  final String initialQuery;
  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryState();
}

class _DirectoryState extends ConsumerState<DirectoryScreen> {
  late final _idQuery = TextEditingController(text: widget.initialQuery);
  final _phoneQuery = TextEditingController();
  bool _byPhone = false;
  int _requestId = 0;
  List<Map<String, dynamic>>? results;
  bool busy = false;
  String? errorCode;
  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) search();
      });
    }
  }

  @override
  void dispose() {
    _idQuery.dispose();
    _phoneQuery.dispose();
    super.dispose();
  }

  void _selectMode(int index) {
    if (_byPhone == (index == 1)) return;
    setState(() {
      _byPhone = index == 1;
      _requestId++;
      busy = false;
      errorCode = null;
      results = null;
    });
  }

  Future<void> search() async {
    if (busy) return;
    final byPhone = _byPhone;
    final term = byPhone
        ? normalizeIranianPhone(_phoneQuery.text)
        : _idQuery.text.trim().replaceFirst(RegExp(r'^@'), '');
    if (byPhone ? !isValidIranianPhone(term) : term.length < 2) {
      setState(() {
        errorCode = byPhone ? 'invalid_phone' : 'query_too_short';
        results = null;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    final requestId = ++_requestId;
    setState(() {
      busy = true;
      errorCode = null;
      results = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final List<Map<String, dynamic>> matches;
      if (byPhone) {
        final response = await api.post('/search/phone', data: {'phone': term});
        matches = [?response.data];
      } else {
        final response = await api.dio.get<List<dynamic>>(
          '/search',
          queryParameters: {'q': term},
        );
        matches = response.data!.cast<Map<String, dynamic>>();
      }
      if (mounted && requestId == _requestId) setState(() => results = matches);
    } catch (error) {
      if (mounted && requestId == _requestId) {
        setState(() => errorCode = apiErrorCode(error) ?? 'request_failed');
      }
    } finally {
      if (mounted && requestId == _requestId) setState(() => busy = false);
    }
  }

  Future<void> open(Map<String, dynamic> result) async {
    if (busy) return;
    final id = result['id'] as String;
    if (result['kind'] != 'user') {
      await context.push('/home/communities/$id');
      return;
    }
    final requestId = ++_requestId;
    setState(() {
      busy = true;
      errorCode = null;
    });
    try {
      final chat = await ref.read(chatRepositoryProvider).openDm(id);
      if (mounted && requestId == _requestId) {
        unawaited(context.push<void>('/home/chat/$chat'));
      }
    } catch (error) {
      if (mounted && requestId == _requestId) {
        setState(() => errorCode = apiErrorCode(error) ?? 'request_failed');
      }
    } finally {
      if (mounted && requestId == _requestId) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final openedFromAnotherPage = ModalRoute.canPopOf(context) ?? false;
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l.contacts),
        leading: AppBackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                AppTabs(
                  index: _byPhone ? 1 : 0,
                  onChanged: _selectMode,
                  tabs: [Text(l.findById), Text(l.findByPhone)],
                ),
                const SizedBox(height: 16),
                AppTextFormField(
                  key: ValueKey(_byPhone),
                  controller: _byPhone ? _phoneQuery : _idQuery,
                  readOnly: busy,
                  autofocus: openedFromAnotherPage,
                  autocorrect: false,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.search,
                  keyboardType: _byPhone
                      ? TextInputType.phone
                      : TextInputType.text,
                  onSubmitted: (_) => search(),
                  label: _byPhone ? l.phoneLabel : l.directoryIdLabel,
                  description: _byPhone ? l.searchPhoneHint : l.searchIdHint,
                  errorText: switch (errorCode) {
                    'query_too_short' => l.searchIdHint,
                    'invalid_phone' => l.invalidPhone,
                    _ => null,
                  },
                  onChanged: (_) {
                    if (errorCode == null && results == null) return;
                    setState(() {
                      errorCode = null;
                      results = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: shadcn.PrimaryButton(
                      leading: const AppIcon(
                        Icons.search_rounded,
                        size: AppIconSize.md,
                      ),
                      onPressed: busy ? null : search,
                      child: Text(l.directorySearch),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (busy) const shadcn.LinearProgressIndicator(),
                if (errorCode != null &&
                    errorCode != 'query_too_short' &&
                    errorCode != 'invalid_phone')
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      errorCode == 'search_rate_limited'
                          ? l.directorySearchRateLimited
                          : localizedApiError(l, errorCode),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (results?.isEmpty == true)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(_byPhone ? l.noPhoneMatches : l.noIdMatches),
                    ),
                  ),
                for (final item in results ?? const <Map<String, dynamic>>[])
                  _resultRow(context, item),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _resultRow(BuildContext context, Map<String, dynamic> item) {
    final id = item['id'] as String;
    final title = item['title'] as String?;
    final handle = item['handle'] as String?;
    final isUser = item['kind'] == 'user';
    return AppActionRow(
      leading: isUser
          ? PresenceAvatar(
              userId: id,
              id: item['avatar_id'] as String?,
              isOnline: item['is_online'] == true,
              fallback: const CircleAvatar(
                child: AppIcon(Icons.person_outline),
              ),
            )
          : ContactAvatar(
              id: item['avatar_id'] as String?,
              fallback: const CircleAvatar(
                child: AppIcon(Icons.forum_outlined),
              ),
            ),
      title: Text(
        title == null || title.trim().isEmpty ? context.l10n.account : title,
      ),
      subtitle: Text(
        handle == null ? id : '@$handle',
        textDirection: TextDirection.ltr,
      ),
      trailing: AppIcon(
        isUser ? Icons.chat_bubble_outline : Icons.navigate_next_rounded,
      ),
      onPressed: busy ? null : () => open(item),
    );
  }
}
