import 'package:material_ui/material_ui.dart';

import '../models/bowling_models.dart';
import '../state/bowling_controller.dart';
import '../theme/bowling_theme.dart';

class PlayersScreen extends StatelessWidget {
  const PlayersScreen({
    super.key,
    required this.controller,
    required this.onHome,
    required this.onHistory,
  });

  final BowlingController controller;
  final VoidCallback onHome;
  final VoidCallback onHistory;

  Future<void> _showAddDialog(BuildContext context) async {
    final nameController = TextEditingController();
    String selectedAvatar = BowlingColors.avatars.first;
    final isId = controller.isId;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isId ? 'Pemain baru' : 'New player'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: isId ? 'Nama' : 'Name',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: BowlingColors.avatars
                    .map(
                      (a) => InkWell(
                        onTap: () => setDialogState(() => selectedAvatar = a),
                        customBorder: const CircleBorder(),
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: selectedAvatar == a
                              ? BowlingColors.lime
                              : const Color(0xff263b42),
                          child: Text(a, style: const TextStyle(fontSize: 17)),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(isId ? 'Batal' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                await controller.addPlayer(name, avatar: selectedAvatar);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: Text(isId ? 'Tambah' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(BuildContext context, Player player) async {
    final nameController = TextEditingController(text: player.name);
    String selectedAvatar = player.avatar;
    final isId = controller.isId;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isId ? 'Ubah pemain' : 'Edit player'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: isId ? 'Nama' : 'Name',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: BowlingColors.avatars
                    .map(
                      (a) => InkWell(
                        onTap: () => setDialogState(() => selectedAvatar = a),
                        customBorder: const CircleBorder(),
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: selectedAvatar == a
                              ? BowlingColors.lime
                              : const Color(0xff263b42),
                          child: Text(a, style: const TextStyle(fontSize: 17)),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(isId ? 'Batal' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                await controller.updatePlayer(
                  player.copyWith(name: name, avatar: selectedAvatar),
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: Text(isId ? 'Simpan' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context, Player player) async {
    final isId = controller.isId;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isId ? 'Hapus pemain?' : 'Remove player?'),
        content: Text(
          isId
              ? 'Pemain yang sudah memiliki riwayat game akan diarsipkan secara aman agar statistik dan riwayat tetap utuh.'
              : 'Players with existing game history will be safely archived so past scores and stats remain intact.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(isId ? 'Batal' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await controller.deleteOrArchivePlayer(player.id);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: Text(isId ? 'Hapus' : 'Remove'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isId = controller.isId;
        final players = controller.players;

        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 100),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            controller.tr(
                              'PENGELOLAAN PEMAIN',
                              'PLAYER MANAGEMENT',
                            ),
                            style: const TextStyle(
                              color: BowlingColors.lime,
                              fontSize: 12,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: controller.toggleDarkMode,
                          icon: CircleAvatar(
                            radius: 18,
                            child: Icon(
                              controller.dark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                              size: 17,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      controller.tr('Pemain tersimpan', 'Saved players'),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      controller.tr(
                        'Pilih avatar yang akan tampil di papan skor arena.',
                        'Choose the avatar shown on the arena scoreboard.',
                      ),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...players.map((p) {
                      final avg = controller.averageForPlayer(p.id);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: const Color(0xff263b42),
                                    child: Text(p.avatar),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${avg ?? '—'} ${isId ? 'rata-rata' : 'average'} · ID ${p.id}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        _showEditDialog(context, p),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  PopupMenuButton<String>(
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text(
                                          controller.tr(
                                            'Hapus pemain',
                                            'Remove player',
                                          ),
                                        ),
                                      ),
                                    ],
                                    onSelected: (_) =>
                                        _showDeleteDialog(context, p),
                                    icon: const Icon(Icons.more_horiz),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                controller.tr('PILIH AVATAR', 'CHOOSE AVATAR'),
                                style: TextStyle(
                                  fontSize: 10,
                                  letterSpacing: 1.1,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: BowlingColors.avatars
                                    .map(
                                      (a) => InkWell(
                                        onTap: () => controller.updatePlayer(
                                          p.copyWith(avatar: a),
                                        ),
                                        customBorder: const CircleBorder(),
                                        child: CircleAvatar(
                                          radius: 17,
                                          backgroundColor: p.avatar == a
                                              ? BowlingColors.lime
                                              : const Color(0xff263b42),
                                          child: Text(
                                            a,
                                            style: const TextStyle(
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const Key('players_add_button'),
                      onPressed: () => _showAddDialog(context),
                      icon: const Icon(Icons.person_add),
                      label: Text(
                        controller.tr('Tambah pemain', 'Add player'),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 14,
                  child: BowlingBottomNav(
                    activeIndex: 2,
                    isId: isId,
                    onHistory: onHistory,
                    onHome: onHome,
                    onPlayers: () {},
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
