import 'package:material_ui/material_ui.dart';

import '../models/wm_preset.dart';
import '../state/app_controller.dart';

/// Menu preset buatan sendiri: pakai, hapus, atau simpan susunan sekarang.
class PresetMenu extends StatelessWidget {
  const PresetMenu({
    super.key,
    required this.controller,
    required this.enabled,
  });

  final AppController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      enabled: enabled,
      tooltip: 'Preset tersimpan',
      onSelected: (action) => action(),
      itemBuilder: (menuContext) => [
        for (final preset in controller.presets) _item(menuContext, preset),
        if (controller.presets.isNotEmpty) const PopupMenuDivider(),
        PopupMenuItem(
          value: () => _askName(context),
          child: const Text('Simpan kotak sekarang...'),
        ),
      ],
      child: const Padding(
        padding: EdgeInsets.all(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text('Preset saya'), Icon(Icons.arrow_drop_down)],
        ),
      ),
    );
  }

  PopupMenuItem<VoidCallback> _item(BuildContext menu, WmPreset preset) =>
      PopupMenuItem(
        value: () => controller.applySaved(preset),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(preset.name),
            const SizedBox(width: 12),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Hapus preset ${preset.name}',
              onPressed: () {
                Navigator.pop(menu);
                controller.deletePreset(preset.name);
              },
            ),
          ],
        ),
      );

  Future<void> _askName(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _NameDialog(),
    );
    if (name != null) controller.savePreset(name);
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nama preset'),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 40,
      decoration: const InputDecoration(hintText: 'mis. 1080p uploader X'),
      onSubmitted: (_) => _submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      TextButton(onPressed: _submit, child: const Text('Simpan')),
    ],
  );
}
