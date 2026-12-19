import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/network/api_exception.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/async_primary_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/admin/admin_api.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});
  static const path = '/home/admin';

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  final _phone = TextEditingController();
  String? _phoneError, _approving;
  bool _adding = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _announce(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _approve(StudentRequest student) async {
    if (_approving != null) return;
    setState(() => _approving = student.id);
    try {
      await ref.read(adminApiProvider).approve(student.id);
      if (!mounted) return;
      _announce(context.l10n.studentApproved);
      ref.invalidate(studentRequestsProvider);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'approval_not_found') {
        _announce(context.l10n.requestAlreadyReviewed);
        ref.invalidate(studentRequestsProvider);
      } else {
        _announce(context.l10n.genericError);
      }
    } finally {
      if (mounted) setState(() => _approving = null);
    }
  }

  Future<void> _create() async {
    if (_adding) return;
    if (!isValidIranianPhone(_phone.text)) {
      setState(() => _phoneError = context.l10n.invalidPhone);
      return;
    }
    setState(() {
      _adding = true;
      _phoneError = null;
    });
    try {
      await ref
          .read(adminApiProvider)
          .createAdmin(normalizeIranianPhone(_phone.text));
      if (!mounted) return;
      _phone.clear();
      _announce(context.l10n.adminCreated);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(
        () => _phoneError = switch (error.code) {
          'phone_exists' => context.l10n.phoneAlreadyRegistered,
          'invalid_phone' => context.l10n.invalidPhone,
          _ => context.l10n.genericError,
        },
      );
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(authControllerProvider).state.account;
    final l = context.l10n;
    if (account?.status != AccountStatus.active ||
        account?.role.isAdmin != true) {
      return Scaffold(body: Center(child: Text(l.adminAccessRequired)));
    }
    final superAdmin = account!.role == UserRole.superAdmin;
    final queue = ref.watch(studentRequestsProvider);
    return Scaffold(
      appBar: IslandAppBar(
        stackTitle: CenteredToolbar.needsStack(
          MediaQuery.sizeOf(context).width,
          3,
        ),
        leading: AppIconButton(
          tooltip: l.chats,
          icon: const AppIcon(Icons.forum_outlined),
          onPressed: () => context.go('/home'),
        ),
        title: Text(superAdmin ? l.superAdminPanel : l.adminPanel),
        actions: [
          AppIconButton(
            tooltip: l.settings,
            icon: const AppIcon(Icons.settings_outlined),
            onPressed: () => context.push(SettingsScreen.path),
          ),
          AppIconButton(
            tooltip: l.refreshRequests,
            icon: const AppIcon(Icons.refresh),
            onPressed: queue.isLoading
                ? null
                : () => ref.invalidate(studentRequestsProvider),
          ),
          AppIconButton(
            tooltip: l.logout,
            icon: const AppIcon(Icons.logout),
            onPressed: ref.read(authControllerProvider).logout,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: CustomScrollView(
              slivers: [
                if (superAdmin)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverToBoxAdapter(
                      child: shadcn.Accordion(
                        items: [
                          shadcn.AccordionItem(
                            trigger: shadcn.AccordionTrigger(
                              child: Row(
                                spacing: 10,
                                children: [
                                  const AppIcon(
                                    Icons.person_add_alt_1_outlined,
                                    size: AppIconSize.md,
                                  ),
                                  Flexible(child: Text(l.addAdmin)),
                                ],
                              ),
                            ),
                            content: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 12,
                              children: [
                                Text(l.newAdminHint),
                                AppTextFormField(
                                  label: l.phoneLabel,
                                  errorText: _phoneError,
                                  controller: _phone,
                                  enabled: !_adding,
                                  keyboardType: TextInputType.phone,
                                  textDirection: TextDirection.ltr,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _create(),
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: AsyncPrimaryButton(
                                    label: l.createAdmin,
                                    isLoading: _adding,
                                    onPressed: _create,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                    child: Text(
                      l.studentRequests,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                queue.when(
                  skipLoadingOnRefresh: false,
                  loading: () => const SliverToBoxAdapter(
                    child: shadcn.LinearProgressIndicator(),
                  ),
                  error: (_, _) => SliverToBoxAdapter(
                    child: Column(
                      children: [
                        Text(l.genericError),
                        shadcn.GhostButton(
                          onPressed: () =>
                              ref.invalidate(studentRequestsProvider),
                          child: Text(l.retry),
                        ),
                      ],
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(l.noStudentRequests),
                          ),
                        )
                      : SliverList.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final student = items[index];
                            return Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    10,
                                    16,
                                    6,
                                  ),
                                  child: AppItemRow(
                                    title: Text(
                                      student.name.isEmpty
                                          ? student.universityId
                                          : student.name,
                                    ),
                                    subtitle: Text(
                                      '${localizedDegree(l, student.degree)} · ${student.department}\n${l.universityId}: \u2066${student.universityId}\u2069\n${l.nationalId}: \u2066${student.maskedNationalId}\u2069',
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 16,
                                    bottom: 8,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: shadcn.SecondaryButton(
                                      onPressed: _approving == null
                                          ? () => _approve(student)
                                          : null,
                                      child: Text(l.approveStudent),
                                    ),
                                  ),
                                ),
                                const shadcn.Divider(),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
