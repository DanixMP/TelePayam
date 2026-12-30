import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class TvLibrary extends ConsumerStatefulWidget {
  const TvLibrary({required this.onVideo, super.key});
  final void Function(String id, String title) onVideo;
  @override
  ConsumerState<TvLibrary> createState() => _TvLibraryState();
}

class _TvLibraryState extends ConsumerState<TvLibrary> {
  late Future<List<dynamic>> _videos;
  late Future<List<dynamic>> _schedule;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final api = ref.read(apiClientProvider);
    _videos = api.getList('/tv/videos').then((r) => r.data!);
    _schedule = api.getList('/tv/channels/main/schedule').then((r) => r.data!);
  }

  Widget _list(Future<List<dynamic>> future, bool schedule) => FutureBuilder(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return TextButton(
          onPressed: () => setState(_load),
          child: Text(context.l10n.retry),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final rows = snapshot.data!;
      if (rows.isEmpty) return const Center(child: Text('—'));
      return Column(
        children: [
          for (final row in rows)
            ListTile(
              onTap: schedule
                  ? null
                  : () => widget.onVideo(
                      row['id'] as String,
                      row['title'] as String,
                    ),
              title: Text(
                schedule
                    ? ((row['video'] as Map?)?.containsKey('title') == true
                          ? (row['video'] as Map)['title'] as String
                          : context.l10n.tvChannel)
                    : row['title'] as String,
              ),
              subtitle: Text(
                schedule
                    ? context.l10n.jalaliDate(
                        DateTime.fromMillisecondsSinceEpoch(
                          (row['start'] as num).round(),
                        ),
                      )
                    : row['category'] as String,
              ),
              trailing: Text(
                schedule
                    ? MaterialLocalizations.of(context).formatTimeOfDay(
                        TimeOfDay.fromDateTime(
                          DateTime.fromMillisecondsSinceEpoch(
                            (row['start'] as num).round(),
                          ),
                        ),
                      )
                    : Duration(seconds: (row['duration'] as num).round())
                          .toString()
                          .split('.')
                          .first,
              ),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final fa = context.l10n.localeName == 'fa';
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: fa ? 'آرشیو' : 'Archive'),
              Tab(text: fa ? 'جدول پخش' : 'Schedule'),
            ],
          ),
          SizedBox(
            height: 360,
            child: TabBarView(
              children: [
                SingleChildScrollView(child: _list(_videos, false)),
                SingleChildScrollView(child: _list(_schedule, true)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
