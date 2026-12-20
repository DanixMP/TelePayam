import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_tabs.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/services/domain/service_models.dart';
import 'package:university_messenger/features/services/presentation/service_widgets.dart';
import 'package:university_messenger/features/services/services_providers.dart';
import 'package:university_messenger/features/services/services_routes.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class ServicesHomeScreen extends ConsumerStatefulWidget {
  const ServicesHomeScreen({super.key});

  @override
  ConsumerState<ServicesHomeScreen> createState() => _ServicesHomeScreenState();
}

class _ServicesHomeScreenState extends ConsumerState<ServicesHomeScreen> {
  int _tab = 0;

  void _selectTab(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.watch(serviceRealtimeSyncProvider);
    final role = ref.watch(authControllerProvider).state.account?.role;
    if (role == UserRole.staff) return const StaffQueueScreen();
    if (role != UserRole.student) {
      return Scaffold(
        appBar: _ServicesAppBar(title: l10n.services),
        body: ServiceEmptyState(
          icon: Icons.lock_outline_rounded,
          title: l10n.services,
          body: l10n.serviceUnsupportedRole,
        ),
      );
    }

    final wide = MediaQuery.sizeOf(context).width >= 760;
    final pages = [
      const ServiceCatalogScreen(),
      StudentRequestListScreen(onBrowseCatalog: () => _selectTab(0)),
    ];
    final labels = [l10n.serviceCatalog, l10n.serviceMyRequests];
    final destinations = [
      _tab == 0 ? Icons.widgets_rounded : Icons.widgets_outlined,
      _tab == 1 ? Icons.receipt_long_rounded : Icons.receipt_long_outlined,
    ];
    return Scaffold(
      appBar: _ServicesAppBar(title: l10n.services),
      body: SafeArea(
        top: false,
        child: Row(
          children: [
            if (wide) ...[
              shadcn.NavigationRail(
                alignment: shadcn.NavigationRailAlignment.start,
                labelType: shadcn.NavigationLabelType.all,
                selectedKey: ValueKey(_tab),
                onSelected: (key) {
                  if (key case ValueKey<int>(:final value)) _selectTab(value);
                },
                children: [
                  for (var i = 0; i < labels.length; i++)
                    shadcn.NavigationItem(
                      key: ValueKey(i),
                      label: Text(labels[i]),
                      child: AppIcon(destinations[i]),
                    ),
                ],
              ),
              const shadcn.VerticalDivider(),
            ],
            Expanded(
              child: Column(
                children: [
                  if (!wide)
                    AppTabs(
                      index: _tab,
                      onChanged: _selectTab,
                      tabs: [for (final label in labels) Text(label)],
                    ),
                  Expanded(
                    child: IndexedStack(index: _tab, children: pages),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ServiceCatalogScreen extends ConsumerWidget {
  const ServiceCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final catalog = ref.watch(serviceCatalogProvider);
    return catalog.when(
      loading: () => const Center(child: shadcn.CircularProgressIndicator()),
      error: (error, _) => ServiceErrorState(
        title: l10n.serviceLoadServicesError,
        error: error,
        onRetry: () => ref.invalidate(serviceCatalogProvider),
      ),
      data: (services) {
        if (services.isEmpty) {
          return ServiceEmptyState(
            icon: Icons.widgets_outlined,
            title: l10n.serviceNoServices,
            body: l10n.serviceNoServicesBody,
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(serviceCatalogProvider.future),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 12),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    l10n.serviceCatalog,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 420,
                    mainAxisExtent: 190,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _ServiceCatalogItem(
                      service: services[index],
                      onTap: () => context.push(
                        ServiceRoutes.newRequest(services[index].id),
                      ),
                    ),
                    childCount: services.length,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ServiceCatalogItem extends StatelessWidget {
  const _ServiceCatalogItem({required this.service, required this.onTap});

  final ServiceType service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return shadcn.Button(
      style: const shadcn.ButtonStyle.outline()
          .withBackgroundColor(color: scheme.surfaceContainerLow)
          .withPadding(padding: const EdgeInsets.all(18)),
      onPressed: onTap,
      alignment: AlignmentDirectional.topStart,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(Icons.description_outlined, color: scheme.primary),
              const Spacer(),
              AppIcon(
                Icons.arrow_forward_rounded,
                color: scheme.onSurfaceVariant,
                textDirection: Directionality.of(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            service.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              service.description ?? l10n.serviceFieldHelp,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          if (service.slaHours case final hours?)
            Text(
              l10n.serviceEstimatedTime(hours),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: scheme.primary),
            ),
        ],
      ),
    );
  }
}

class StudentRequestListScreen extends ConsumerWidget {
  const StudentRequestListScreen({this.onBrowseCatalog, super.key});

  final VoidCallback? onBrowseCatalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final requests = ref.watch(serviceRequestsProvider);
    final catalog = ref.watch(serviceCatalogProvider).valueOrNull ?? const [];
    return requests.when(
      loading: () => const Center(child: shadcn.CircularProgressIndicator()),
      error: (error, _) => ServiceErrorState(
        title: l10n.serviceLoadRequestsError,
        error: error,
        onRetry: () => ref.invalidate(serviceRequestsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return ServiceEmptyState(
            icon: Icons.receipt_long_outlined,
            title: l10n.serviceNoRequests,
            body: l10n.serviceNoRequestsBody,
            action: shadcn.PrimaryButton(
              onPressed:
                  onBrowseCatalog ?? () => context.push(ServiceRoutes.root),
              leading: const AppIcon(Icons.add_rounded, size: AppIconSize.md),
              child: Text(l10n.serviceNewRequest),
            ),
          );
        }
        return _RequestList(
          title: l10n.serviceMyRequests,
          requests: items,
          catalog: catalog,
          onRefresh: () => ref.refresh(serviceRequestsProvider.future),
          onTap: (request) =>
              context.push(ServiceRoutes.requestDetail(request.id)),
        );
      },
    );
  }
}

class StaffQueueScreen extends ConsumerStatefulWidget {
  const StaffQueueScreen({super.key});

  @override
  ConsumerState<StaffQueueScreen> createState() => _StaffQueueScreenState();
}

class _StaffQueueScreenState extends ConsumerState<StaffQueueScreen> {
  var _tab = 0;
  String? _claimingId;

  Future<void> _claim(ServiceRequest request) async {
    if (_claimingId != null) return;
    setState(() => _claimingId = request.id);
    try {
      await ref.read(servicesApiProvider).claim(request.id);
      ref.invalidate(serviceRequestsProvider);
      ref.invalidate(serviceRequestDetailProvider(request.id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.serviceRequestClaimed)),
      );
      await context.push(ServiceRoutes.requestDetail(request.id));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(serviceErrorMessage(context.l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _claimingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final requests = ref.watch(serviceRequestsProvider);
    final catalog = ref.watch(serviceCatalogProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: _ServicesAppBar(title: l10n.serviceStaffQueue),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
              child: AppTabs(
                tabs: [
                  Text(l10n.serviceAvailable),
                  Text(l10n.serviceAssignedToMe),
                ],
                index: _tab,
                onChanged: (value) => setState(() => _tab = value),
              ),
            ),
            Expanded(
              child: requests.when(
                loading: () =>
                    const Center(child: shadcn.CircularProgressIndicator()),
                error: (error, _) => ServiceErrorState(
                  title: l10n.serviceLoadRequestsError,
                  error: error,
                  onRetry: () => ref.invalidate(serviceRequestsProvider),
                ),
                data: (items) {
                  final filtered = items
                      .where(
                        (request) => _tab == 0
                            ? !request.isAssigned
                            : request.isAssigned,
                      )
                      .toList();
                  if (filtered.isEmpty) {
                    return ServiceEmptyState(
                      icon: _tab == 0
                          ? Icons.inbox_outlined
                          : Icons.assignment_ind_outlined,
                      title: _tab == 0
                          ? l10n.serviceNoQueue
                          : l10n.serviceNoAssigned,
                      body: _tab == 0
                          ? l10n.serviceNoQueueBody
                          : l10n.serviceNoAssignedBody,
                    );
                  }
                  return _RequestList(
                    requests: filtered,
                    catalog: catalog,
                    onRefresh: () =>
                        ref.refresh(serviceRequestsProvider.future),
                    onTap: (request) => request.isAssigned
                        ? context.push(ServiceRoutes.requestDetail(request.id))
                        : _claim(request),
                    action: (request) => request.isAssigned
                        ? null
                        : ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: 48,
                              maxWidth: 128,
                            ),
                            child: shadcn.SecondaryButton(
                              onPressed: _claimingId == null
                                  ? () => _claim(request)
                                  : null,
                              child: _claimingId == request.id
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: shadcn.CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      l10n.serviceClaimRequest,
                                      textAlign: TextAlign.center,
                                    ),
                            ),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({
    required this.requests,
    required this.catalog,
    required this.onRefresh,
    required this.onTap,
    this.title,
    this.action,
  });

  final List<ServiceRequest> requests;
  final List<ServiceType> catalog;
  final Future<void> Function() onRefresh;
  final ValueChanged<ServiceRequest> onTap;
  final String? title;
  final Widget? Function(ServiceRequest request)? action;

  @override
  Widget build(BuildContext context) {
    final names = {for (final service in catalog) service.id: service.name};
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 32),
        itemCount: requests.length + (title == null ? 0 : 1),
        separatorBuilder: (_, index) => index == 0 && title != null
            ? const SizedBox(height: 12)
            : const shadcn.Divider(height: 16),
        itemBuilder: (context, index) {
          if (title != null && index == 0) {
            return Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, bottom: 6),
              child: Text(
                title!,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            );
          }
          final request = requests[index - (title == null ? 0 : 1)];
          final endAction = action?.call(request);
          final row = AppActionRow(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: const AppIcon(Icons.description_outlined),
            ),
            title: Text(
              names[request.serviceTypeId] ??
                  context.l10n.serviceUnknownService,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ServiceStatusChip(status: request.status),
                Text(formatServiceDate(context, request.updatedAt)),
              ],
            ),
            trailing: endAction == null
                ? const AppIcon(Icons.arrow_forward_rounded)
                : null,
            onPressed: () => onTap(request),
          );
          return endAction == null
              ? row
              : Row(
                  spacing: 6,
                  children: [
                    Expanded(child: row),
                    endAction,
                  ],
                );
        },
      ),
    );
  }
}

class _ServicesAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ServicesAppBar({required this.title});

  final String title;
  @override
  Size get preferredSize => const Size.fromHeight(IslandAppBar.height);

  @override
  Widget build(BuildContext context) => IslandAppBar(
    title: Text(title),
    leading: MediaQuery.sizeOf(context).width >= 900 && !context.canPop()
        ? AppBackButton(onPressed: () => context.go('/home'))
        : null,
  );
}
