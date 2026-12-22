import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/aac_models.dart';
import '../services/media_library.dart';
import '../widgets/aac_grid_button.dart';
import '../widgets/app_colors.dart';
import '../widgets/localized.dart';
import '../widgets/recording_field.dart';
import 'picture_picker.dart';

/// What the helper decided to do with a button.
sealed class ButtonEdit {
  const ButtonEdit();
}

class SaveButtonEdit extends ButtonEdit {
  final AACButton button;
  final bool isCoreWord;

  const SaveButtonEdit(this.button, {required this.isCoreWord});
}

class DeleteButtonEdit extends ButtonEdit {
  const DeleteButtonEdit();
}

class MoveButtonEdit extends ButtonEdit {
  const MoveButtonEdit();
}

class OpenFolderEdit extends ButtonEdit {
  const OpenFolderEdit();
}

/// Changes one button, or makes a new one. Returns a [ButtonEdit].
class ButtonEditor extends StatefulWidget {
  /// For a new button, an empty one with the id it should get.
  final AACButton button;
  final bool isNew;
  final bool isCoreWord;

  /// Why the core word switch can't be changed, or null if it can.
  final String? coreWordLocked;

  /// Says the button as it would be saved now.
  final ValueChanged<AACButton> onListen;

  const ButtonEditor({
    super.key,
    required this.button,
    required this.isNew,
    required this.isCoreWord,
    this.coreWordLocked,
    required this.onListen,
  });

  @override
  State<ButtonEditor> createState() => _ButtonEditorState();
}

class _ButtonEditorState extends State<ButtonEditor> {
  static const _typeNames = {
    WordType.noun: 'Thing, person or place',
    WordType.verb: 'Action',
    WordType.adjective: 'Describing word',
    WordType.pronoun: 'I, you, he, she...',
    WordType.social: 'Social word or phrase',
    WordType.question: 'Question word',
    WordType.preposition: 'Where (in, on, here)',
    WordType.adverb: 'How or when (now, not)',
    WordType.other: 'Small word (a, the, and)',
  };

  late final _label = TextEditingController(text: widget.button.label.en);
  late final _korean = TextEditingController(
    text: widget.button.label.ko ?? '',
  );
  late final _speech = TextEditingController(
    text: widget.button.speech?.en ?? '',
  );
  late PictureRef? _picture = widget.button.picture;
  late WordType _type = widget.button.wordType;
  late int? _color = widget.button.color;
  late String? _audio = widget.button.audioFile;
  late bool _hidden = widget.button.hidden;
  late ButtonAction _action = widget.button.action;
  late bool _core = widget.isCoreWord;
  bool _triedToSave = false;
  final GlobalKey<RecordingFieldState> _recording = GlobalKey();

  late final String _before = _snapshot();

  bool get _isFolder => _action == ButtonAction.openFolder;
  bool get _isWord => _action == ButtonAction.speak;

  /// The Korean word also stands in for a missing English one.
  String get _word {
    final word = _label.text.trim();
    return word.isEmpty ? _korean.text.trim() : word;
  }

  @override
  void initState() {
    super.initState();
    _before;
  }

  @override
  void dispose() {
    _label.dispose();
    _korean.dispose();
    _speech.dispose();
    super.dispose();
  }

  String _snapshot() => jsonEncode([_result().toJson(), _core]);

  AACButton _result() {
    final speech = _speech.text.trim();
    final korean = _korean.text.trim();
    final old = widget.button;
    // A changed Korean word is said as it is written.
    final koreanSpeech = korean == (old.label.ko ?? '') ? old.speech?.ko : null;
    final hasSpeech = speech.isNotEmpty && speech != _word;
    return AACButton(
      id: old.id,
      label: LocalizedText(_word, ko: korean.isEmpty ? null : korean),
      speech: _isWord && (hasSpeech || koreanSpeech != null)
          ? LocalizedText(hasSpeech ? speech : _word, ko: koreanSpeech)
          : null,
      picture: _picture,
      wordType: _type,
      color: _color,
      action: _action,
      targetPageId: old.targetPageId,
      audioFile: _isWord ? _audio : null,
      hidden: _hidden,
    );
  }

  /// Kept out of the way of people who only use English.
  bool get _showKorean =>
      widget.button.label.ko != null ||
      Localizations.localeOf(context).languageCode == AppLanguage.korean.code;

  void _tell(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    await _recording.currentState?.finish();
    if (!mounted) return;
    if (_word.isEmpty) {
      setState(() => _triedToSave = true);
      return;
    }
    Navigator.pop<ButtonEdit>(
      context,
      SaveButtonEdit(_result(), isCoreWord: _core && _isWord),
    );
  }

  Future<void> _confirmLeave() async {
    await _recording.currentState?.finish();
    if (!mounted) return;
    if (_snapshot() == _before ||
        await _confirm(
          title: 'Leave without saving?',
          text: 'Your changes to this button will be lost.',
          action: 'Leave',
        )) {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final confirmed = await _confirm(
      title: 'Delete "${widget.button.label.on(context)}"?',
      text: _isFolder
          ? 'Everything inside this folder is deleted too. You can take this '
                'back with Undo.'
          : 'You can take this back with Undo. To keep its place empty for '
                'now, hide it instead.',
      action: 'Delete',
    );
    if (confirmed && mounted) {
      Navigator.pop<ButtonEdit>(context, const DeleteButtonEdit());
    }
  }

  Future<bool> _confirm({
    required String title,
    required String text,
    required String action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _findPicture() async {
    final picture = await Navigator.of(context).push(
      MaterialPageRoute<PictureRef>(
        builder: (_) => PicturePicker(search: _word),
      ),
    );
    if (picture != null && mounted) setState(() => _picture = picture);
  }

  Future<void> _takePhoto(ImageSource source) async {
    try {
      final photo = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (photo == null) return;
      final name = await MediaLibrary.instance.keepPhoto(
        await photo.readAsBytes(),
      );
      if (!mounted) return;
      setState(() => _picture = PictureRef(PictureSource.photo, name));
    } catch (e) {
      debugPrint('Adding a photo failed: $e');
      if (mounted) _tell('That photo could not be added.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isNew ? 'New button' : 'Change button'),
          actions: [
            Padding(
              padding: const EdgeInsets.all(4),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.speak),
                onPressed: _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.isNew) ...[
                    _kindChoice(),
                    const SizedBox(height: 16),
                  ],
                  _pictureSection(),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _label,
                    autofocus: widget.isNew,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: _isFolder ? 'Folder name' : 'Word or phrase',
                      border: const OutlineInputBorder(),
                      errorText: _triedToSave && _word.isEmpty
                          ? 'This is needed'
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_showKorean) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _korean,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'In Korean (한국어)',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                  if (_isWord) ..._wordFields(),
                  const SizedBox(height: 20),
                  _colorChoice(),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Hide this button'),
                    subtitle: const Text(
                      'Leaves an empty place, so other buttons do not move.',
                    ),
                    value: _hidden,
                    onChanged: (on) => setState(() => _hidden = on),
                  ),
                  if (!widget.isNew) ..._otherActions(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _kindChoice() {
    return SegmentedButton<ButtonAction>(
      segments: const [
        ButtonSegment(
          value: ButtonAction.speak,
          icon: Icon(Icons.chat_bubble_outline_rounded),
          label: Text('Word'),
        ),
        ButtonSegment(
          value: ButtonAction.openFolder,
          icon: Icon(Icons.folder_outlined),
          label: Text('Folder'),
        ),
      ],
      selected: {_action},
      onSelectionChanged: (choice) => setState(() => _action = choice.single),
    );
  }

  Widget _pictureSection() {
    final canKeepFiles = MediaLibrary.instance.canKeepFiles;
    return Wrap(
      spacing: 20,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(width: 170, height: 130, child: AACTile(_result())),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _findPicture,
                icon: const Icon(Icons.search_rounded),
                label: const Text('Find a picture'),
              ),
              if (canKeepFiles) ...[
                OutlinedButton.icon(
                  onPressed: () => _takePhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Take a photo'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _takePhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Choose a photo'),
                ),
              ],
              if (_isWord)
                OutlinedButton.icon(
                  onPressed: _word.isEmpty
                      ? null
                      : () => widget.onListen(_result()),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: const Text('Listen'),
                ),
              if (_picture != null)
                TextButton(
                  onPressed: () => setState(() => _picture = null),
                  child: const Text('No picture'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _wordFields() => [
    const SizedBox(height: 16),
    TextField(
      controller: _speech,
      decoration: const InputDecoration(
        labelText: 'Say something different (optional)',
        helperText: 'For example, "Break" could say "I need a break, please."',
        border: OutlineInputBorder(),
      ),
      onChanged: (_) => setState(() {}),
    ),
    if (MediaLibrary.instance.canKeepFiles) ...[
      const SizedBox(height: 16),
      RecordingField(
        key: _recording,
        file: _audio,
        onChanged: (file) => setState(() => _audio = file),
      ),
    ],
    const SizedBox(height: 20),
    DropdownButtonFormField<WordType>(
      initialValue: _type,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Kind of word',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final MapEntry(key: type, value: name) in _typeNames.entries)
          DropdownMenuItem(
            value: type,
            child: Row(
              spacing: 10,
              children: [
                _Swatch(AppColors.forWordType(type), size: 22),
                Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
      ],
      onChanged: (type) => setState(() => _type = type!),
    ),
    const SizedBox(height: 12),
    SwitchListTile(
      title: const Text('Show in every folder'),
      subtitle: Text(
        widget.coreWordLocked ??
            'Adds it to the row of core words at the top of folders.',
      ),
      value: _core,
      onChanged: widget.coreWordLocked == null
          ? (on) => setState(() => _core = on)
          : null,
    ),
  ];

  Widget _colorChoice() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const Text('Color'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(_isFolder ? 'White' : 'By kind of word'),
              selected: _color == null,
              onSelected: (_) => setState(() => _color = null),
            ),
            for (final type in WordType.values)
              _colorButton(AppColors.forWordType(type)),
          ],
        ),
      ],
    );
  }

  Widget _colorButton(Color color) {
    final value = color.toARGB32();
    final selected = _color == value;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Color',
      child: InkResponse(
        onTap: () => setState(() => _color = value),
        child: _Swatch(color, size: 40, selected: selected),
      ),
    );
  }

  List<Widget> _otherActions() => [
    const Divider(height: 32),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_isFolder)
          OutlinedButton.icon(
            onPressed: () =>
                Navigator.pop<ButtonEdit>(context, const OpenFolderEdit()),
            icon: const Icon(Icons.folder_open_rounded),
            label: const Text('Open to edit inside'),
          ),
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pop<ButtonEdit>(context, const MoveButtonEdit()),
          icon: const Icon(Icons.drive_file_move_outlined),
          label: const Text('Move to another folder'),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.alert),
          onPressed: _delete,
          icon: const Icon(Icons.delete_rounded),
          label: const Text('Delete'),
        ),
      ],
    ),
  ];
}

class _Swatch extends StatelessWidget {
  final Color color;
  final double size;
  final bool selected;

  const _Swatch(this.color, {required this.size, this.selected = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: selected ? AppColors.text : AppColors.line,
          width: selected ? 3 : 1,
        ),
      ),
      child: selected ? const Icon(Icons.check_rounded, size: 20) : null,
    );
  }
}
