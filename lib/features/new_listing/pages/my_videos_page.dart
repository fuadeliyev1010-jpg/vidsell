import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/core/pager/context_go.dart';
import 'package:vidsell/core/services/listing_refresh_notifier.dart';
import 'package:vidsell/features/cabinet/repositories/user_listing_repository.dart';
import 'package:vidsell/features/new_listing/repositories/video_library.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/enums/product_status.dart';
import 'package:vidsell/models/product/product.dart';

class MyVideosPage extends StatefulWidget {
  const MyVideosPage({super.key, this.videoId, this.title});
  final String? videoId, title;
  @override
  State<MyVideosPage> createState() => _MyVideosPageState();
}

class _MyVideosPageState extends State<MyVideosPage> {
  late final library = context.read<VideoLibrary>();
  List<UploadRecord> records = [];
  List<Product> listings = [];
  List<String> tags = [];
  bool loading = true, busy = false;
  Object? error;
  String? owner;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final repo = context.read<UserListingRepository>();
      owner ??= await library.owner();
      if (owner != await library.owner()) throw StateError('Account changed');
      if (widget.videoId case final id?) {
        tags = await library.api.taggedProducts(id);
        listings = await repo.fetchMyListings();
      } else {
        records = await library.records();
      }
    } catch (e) {
      error = e;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<bool> confirm(
    String title, {
    String? body,
    required String action,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: body == null ? null : Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                action,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> run(Future<void> Function() action, {bool close = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (await library.owner() != owner) throw StateError('Account changed');
      await action();
      ListingRefreshNotifier.instance.refresh();
      if (!mounted) return;
      if (close) {
        context.goBack();
      } else {
        await load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.localizedApiError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open(UploadRecord item) async {
    await context.goTo(MyVideosPage(videoId: item.videoId, title: item.title));
    if (mounted) await load();
  }

  Widget libraryView() {
    final l = context.l10n;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l.marketVideosHint, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 18),
        if (records.isEmpty) Center(child: Text(l.marketEmpty)),
        for (final item in records)
          Card(
            color: AppColor.bgSurfaceColor,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    item.complete
                        ? Icons.movie_outlined
                        : Icons.cloud_off_outlined,
                    color: AppColor.activeColor,
                  ),
                  title: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: item.complete ? null : Text(l.marketPending),
                  trailing: item.complete
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          tooltip: l.marketDiscard,
                          icon: const Icon(Icons.close),
                          onPressed: () async {
                            if (await confirm(
                                  l.marketDiscardConfirm,
                                  action: l.marketDiscard,
                                ) &&
                                mounted) {
                              await run(() => library.discard(item));
                            }
                          },
                        ),
                  onTap: item.complete ? () => open(item) : null,
                ),
                if (!item.complete)
                  TextButton.icon(
                    onPressed: () => run(() async {
                      await library.attach(item);
                    }),
                    icon: const Icon(Icons.refresh),
                    label: Text(l.marketResume),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget detail(String id) {
    final l = context.l10n;
    final names = {for (final p in listings) p.id: p.title};
    final available = listings.where(
      (p) =>
          !tags.contains(p.id) &&
          p.status != ProductStatus.deleted &&
          p.status != ProductStatus.sold,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(l.marketTagged, style: Theme.of(context).textTheme.titleMedium),
        if (tags.isEmpty) ListTile(title: Text(l.marketTagEmpty)),
        for (final tag in tags)
          ListTile(
            title: Text(names[tag] ?? tag),
            trailing: IconButton(
              tooltip: l.marketUntag,
              icon: const Icon(Icons.link_off),
              onPressed: () async {
                if (await confirm(
                      l.marketRemoveConfirm,
                      action: l.marketUntag,
                    ) &&
                    mounted) {
                  await run(() => library.api.untagProduct(id, tag));
                }
              },
            ),
          ),
        const Divider(),
        Text(l.marketTag, style: Theme.of(context).textTheme.titleMedium),
        if (available.isEmpty) ListTile(title: Text(l.noResults)),
        for (final p in available)
          ListTile(
            title: Text(p.title),
            trailing: IconButton(
              tooltip: l.marketTag,
              icon: const Icon(Icons.add_link),
              onPressed: () => run(() => library.api.tagProduct(id, p.id)),
            ),
          ),
        const Divider(),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
          onPressed: () async {
            if (await confirm(
                  l.marketDeleteVideo,
                  body: l.marketDeleteBody,
                  action: l.delete,
                ) &&
                mounted) {
              await run(() => library.delete(id), close: true);
            }
          },
          icon: const Icon(Icons.delete_outline),
          label: Text(l.marketDeleteVideo),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColor.primaryColor,
    appBar: AppBar(
      title: Text(widget.title ?? context.l10n.marketVideos),
      actions: [
        IconButton(
          onPressed: busy || loading ? null : load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (busy) const LinearProgressIndicator(),
          Expanded(
            child: AbsorbPointer(
              absorbing: busy,
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error != null
                  ? Center(
                      child: TextButton(
                        onPressed: load,
                        child: Text(context.l10n.retry),
                      ),
                    )
                  : widget.videoId == null
                  ? libraryView()
                  : detail(widget.videoId!),
            ),
          ),
        ],
      ),
    ),
  );
}
