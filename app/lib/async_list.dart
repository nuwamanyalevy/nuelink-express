import 'package:flutter/material.dart';

/// A pull-to-refresh list that loads its data from the server,
/// with loading, error, empty and optional header states built in.
class AsyncList<T> extends StatefulWidget {
  final Future<List<T>> Function() load;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget Function(BuildContext context, List<T> items)? header;
  final String emptyText;
  final IconData emptyIcon;
  const AsyncList({
    super.key,
    required this.load,
    required this.itemBuilder,
    this.header,
    required this.emptyText,
    required this.emptyIcon,
  });

  @override
  State<AsyncList<T>> createState() => _AsyncListState<T>();
}

class _AsyncListState<T> extends State<AsyncList<T>> with AutomaticKeepAliveClientMixin {
  late Future<List<T>> _future = widget.load();

  @override
  bool get wantKeepAlive => true;

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<T>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${snap.error}', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reload, child: const Text('Try again')),
              ],
            ),
          );
        }
        final items = snap.data!;
        final extra = widget.header == null ? 0 : 1;
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 120),
                    Icon(widget.emptyIcon, size: 64),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(widget.emptyText, textAlign: TextAlign.center),
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length + extra,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) {
                    if (extra == 1 && i == 0) return widget.header!(ctx, items);
                    return widget.itemBuilder(ctx, items[i - extra]);
                  },
                ),
        );
      },
    );
  }
}
