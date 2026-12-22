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
  Map<WordType, String> get _typeNames {
    final l10n = context.l10n;
    return {
      WordType.noun: l10n.typeNoun,
      WordType.verb: l10n.typeVerb,
      WordType.adjective: l10n.typeAdjective,
      WordType.pronoun: l10n.typePronoun,
      WordType.social: l10n.typeSocial,
      WordType.question: l10n.typeQuestion,
      WordType.preposition: l10n.typePreposition,
      WordType.adverb: l10n.typeAdverb,
      WordType.other: l10n.typeOther,
    };
  }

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
          title: context.l10n.leaveTitle,
          text: context.l10n.leaveText,
          action: context.l10n.leave,
        )) {
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final confirmed = await _confirm(
      title: l10n.deleteWordTitle(widget.button.label.on(context)),
      text: _isFolder ? l10n.deleteFolderText : l10n.deleteButtonText,
      action: l10n.delete,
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
            child: Text(context.l10n.cancel),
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
      if (mounted) _tell(context.l10n.photoFailed);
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
          title: Text(
            widget.isNew ? context.l10n.newButton : context.l10n.changeButton,
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.all(4),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.speak),
                onPressed: _save,
                child: Text(context.l10n.save),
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
                  ..._nameFields(),
                  if (_isWord) ..._wordFields(),
                  const SizedBox(height: 20),
                  _colorChoice(),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: Text(context.l10n.hideButton),
                    subtitle: Text(context.l10n.hideButtonDetail),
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

  /// The app's own language comes first.
  List<Widget> _nameFields() {
    final l10n = context.l10n;
    final showKorean = _showKorean;
    final koreanFirst =
        showKorean &&
        Localizations.localeOf(context).languageCode == AppLanguage.korean.code;
    Widget field(
      TextEditingController controller,
      String label, {
      required bool first,
    }) => TextField(
      key: ObjectKey(controller),
      controller: controller,
      autofocus: first && widget.isNew,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        errorText: first && _triedToSave && _word.isEmpty ? l10n.needed : null,
      ),
      onChanged: (_) => setState(() {}),
    );
    final english = field(
      _label,
      showKorean
          ? l10n.wordInEnglish
          : _isFolder
          ? l10n.folderName
          : l10n.wordOrPhrase,
      first: !koreanFirst,
    );
    if (!showKorean) return [english];
    final korean = field(_korean, l10n.wordInKorean, first: koreanFirst);
    return [
      koreanFirst ? korean : english,
      const SizedBox(height: 12),
      koreanFirst ? english : korean,
    ];
  }

  Widget _kindChoice() {
    return SegmentedButton<ButtonAction>(
      segments: [
        ButtonSegment(
          value: ButtonAction.speak,
          icon: const Icon(Icons.chat_bubble_outline_rounded),
          label: Text(context.l10n.word),
        ),
        ButtonSegment(
          value: ButtonAction.openFolder,
          icon: const Icon(Icons.folder_outlined),
          label: Text(context.l10n.folder),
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
                label: Text(context.l10n.findPicture),
              ),
              if (canKeepFiles) ...[
                OutlinedButton.icon(
                  onPressed: () => _takePhoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: Text(context.l10n.takePhoto),
                ),
                OutlinedButton.icon(
                  onPressed: () => _takePhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: Text(context.l10n.choosePhoto),
                ),
              ],
              if (_isWord)
                OutlinedButton.icon(
                  onPressed: _word.isEmpty
                      ? null
                      : () => widget.onListen(_result()),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: Text(context.l10n.listen),
                ),
              if (_picture != null)
                TextButton(
                  onPressed: () => setState(() => _picture = null),
                  child: Text(context.l10n.noPicture),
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
      decoration: InputDecoration(
        labelText: context.l10n.sayDifferent,
        helperText: context.l10n.sayDifferentHelp,
        border: const OutlineInputBorder(),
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
      decoration: InputDecoration(
        labelText: context.l10n.kindOfWord,
        border: const OutlineInputBorder(),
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
      title: Text(context.l10n.showInEveryFolder),
      subtitle: Text(
        widget.coreWordLocked ?? context.l10n.showInEveryFolderDetail,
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
        Text(context.l10n.color),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ChoiceChip(
              label: Text(
                _isFolder ? context.l10n.white : context.l10n.colorByKind,
              ),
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
      label: context.l10n.color,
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
            label: Text(context.l10n.openFolderInside),
          ),
        OutlinedButton.icon(
          onPressed: () =>
              Navigator.pop<ButtonEdit>(context, const MoveButtonEdit()),
          icon: const Icon(Icons.drive_file_move_outlined),
          label: Text(context.l10n.moveToFolder),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.alert),
          onPressed: _delete,
          icon: const Icon(Icons.delete_rounded),
          label: Text(context.l10n.delete),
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
