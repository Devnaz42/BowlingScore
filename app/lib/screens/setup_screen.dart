import 'package:material_ui/material_ui.dart';

import '../models/bowling_models.dart';
import '../state/bowling_controller.dart';
import '../theme/bowling_theme.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.controller,
    required this.onStart,
  });

  final BowlingController controller;
  final void Function(List<Player> orderedPlayers, String? gameTitle) onStart;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final List<String> _selectedIds = [];
  final TextEditingController _gameNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedIds.addAll(widget.controller.players.take(3).map((p) => p.id));
  }

  @override
  void dispose() {
    _gameNameController.dispose();
    super.dispose();
  }

  Future<void> _createPlayer() async {
    final nameController = TextEditingController();
    String selectedAvatar = BowlingColors.avatars.first;
    final isId = widget.controller.isId;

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
                final created = await widget.controller.addPlayer(
                  name,
                  avatar: selectedAvatar,
                );
                if (mounted && _selectedIds.length < 6) {
                  setState(() => _selectedIds.add(created.id));
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: Text(isId ? 'Tambah' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _moveSelected(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _selectedIds.length) return;
    setState(() {
      final item = _selectedIds.removeAt(index);
      _selectedIds.insert(target, item);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final isId = widget.controller.isId;
        final players = widget.controller.players;
        final playerById = {for (final p in players) p.id: p};
        _selectedIds.removeWhere((id) => !playerById.containsKey(id));
        final orderedSelected = _selectedIds
            .map((id) => playerById[id]!)
            .toList();

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back),
                          ),
                          Expanded(
                            child: Text(
                              isId ? 'PILIH PEMAIN · 1—6' : 'CHOOSE PLAYERS · 1—6',
                              style: const TextStyle(
                                letterSpacing: 1.4,
                                color: BowlingColors.lime,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: widget.controller.toggleDarkMode,
                            icon: Icon(
                              widget.controller.dark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isId ? 'Siapa yang\nikut main?' : 'Who is\nplaying today?',
                        style: const TextStyle(
                          fontSize: 30,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isId
                            ? 'Beri nama permainan lalu pilih 1 sampai 6 pemain.'
                            : 'Name your game and choose 1 to 6 saved players.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('setup_game_name_field'),
                        controller: _gameNameController,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: isId
                              ? 'Nama permainan (opsional)'
                              : 'Game name (optional)',
                          hintText: isId
                              ? 'Contoh: Bowling Bareng Kelas'
                              : 'e.g. Friday Night Match',
                          prefixIcon: const Icon(Icons.edit_note_rounded),
                          suffixIcon: _gameNameController.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () => setState(
                                    () => _gameNameController.clear(),
                                  ),
                                  icon: const Icon(Icons.clear, size: 18),
                                )
                              : null,
                          filled: true,
                          fillColor: Theme.of(context).colorScheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...players.map((p) {
                        final orderIndex = _selectedIds.indexOf(p.id);
                        final active = orderIndex >= 0;
                        final avg = widget.controller.averageForPlayer(p.id);
                        return Card(
                          child: InkWell(
                            onTap: () => setState(() {
                              if (active) {
                                _selectedIds.remove(p.id);
                              } else if (_selectedIds.length < 6) {
                                _selectedIds.add(p.id);
                              }
                            }),
                            borderRadius: BorderRadius.circular(20),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: const Color(0xff263b42),
                                    child: Text(
                                      p.avatar,
                                      style: const TextStyle(fontSize: 20),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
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
                                          '${avg ?? '—'} ${isId ? 'rata-rata' : 'average'}',
                                          style: TextStyle(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (active)
                                    Chip(
                                      label: Text(
                                        '#${orderIndex + 1}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    )
                                  else
                                    const Icon(Icons.radio_button_unchecked),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _createPlayer,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: Text(
                          isId ? 'Buat pemain baru' : 'Create new player',
                        ),
                      ),
                      if (orderedSelected.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isId
                                      ? 'Urutan giliran (${orderedSelected.length}/6)'
                                      : 'Turn order (${orderedSelected.length}/6)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...orderedSelected.asMap().entries.map((entry) {
                                  final idx = entry.key;
                                  final player = entry.value;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 2,
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          '${idx + 1}. ${player.avatar} ${player.name}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed: idx > 0
                                              ? () => _moveSelected(idx, -1)
                                              : null,
                                          icon: const Icon(
                                            Icons.arrow_upward,
                                            size: 16,
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          onPressed:
                                              idx < orderedSelected.length - 1
                                              ? () => _moveSelected(idx, 1)
                                              : null,
                                          icon: const Icon(
                                            Icons.arrow_downward,
                                            size: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('setup_start_game_button'),
                      onPressed: orderedSelected.isEmpty
                          ? null
                          : () => widget.onStart(
                              orderedSelected,
                              _gameNameController.text.trim(),
                            ),
                      child: Text(
                        isId ? 'Mulai Permainan →' : 'Start Game →',
                      ),
                    ),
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
