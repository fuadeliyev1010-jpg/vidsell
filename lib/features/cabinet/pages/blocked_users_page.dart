import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vidsell/core/constants/app_color.dart';
import 'package:vidsell/features/discover/repositories/engagement_repository.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';
import 'package:vidsell/models/social/blocked_user.dart';

class BlockedUsersPage extends StatefulWidget {
  const BlockedUsersPage({super.key});
  @override
  State<BlockedUsersPage> createState() => _BlockedUsersPageState();
}

class _BlockedUsersPageState extends State<BlockedUsersPage> {
  late final repo = context.read<EngagementRepository>();
  late Future<List<BlockedUser>> users = repo.fetchBlockedUsers();
  String? pending;
  void reload() => setState(() => users = repo.fetchBlockedUsers());
  Future<void> unblock(BlockedUser user, List<BlockedUser> current) async {
    if (pending != null) return;
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.confirmUnblock),
        content: Text(user.fullName),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.unblockUser),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() => pending = user.id);
    try {
      await repo.unblockUser(user.id);
      if (!mounted) return;
      users = Future.value(current.where((u) => u.id != user.id).toList());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.userUnblocked)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.localizedApiError(e))));
      }
    } finally {
      if (mounted) setState(() => pending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      backgroundColor: AppColor.primaryColor,
      appBar: AppBar(
        title: Text(l.blockedUsersTitle),
        foregroundColor: Colors.white,
        backgroundColor: AppColor.primaryColor,
      ),
      body: SafeArea(
        child: FutureBuilder<List<BlockedUser>>(
          future: users,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: TextButton.icon(
                  onPressed: reload,
                  icon: const Icon(Icons.refresh),
                  label: Text(l.retry),
                ),
              );
            }
            final items = snapshot.data!;
            if (items.isEmpty) {
              return Center(
                child: Text(
                  l.blockedUsersEmpty,
                  style: const TextStyle(color: Colors.white70),
                ),
              );
            }
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final u = items[index];
                return ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(
                    u.fullName,
                    style: const TextStyle(color: Colors.white),
                  ),
                  trailing: pending == u.id
                      ? const CircularProgressIndicator()
                      : IconButton(
                          tooltip: l.unblockUser,
                          onPressed: pending == null && u.id.isNotEmpty
                              ? () => unblock(u, items)
                              : null,
                          icon: const Icon(
                            Icons.person_add_alt_1,
                            color: Colors.white,
                          ),
                        ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
