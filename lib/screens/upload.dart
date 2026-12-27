// Pick photos, then upload with progress.
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Page;
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen(this.event, {super.key});
  final Event event;

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _picker = ImagePicker();
  final _caption = TextEditingController();
  final _files = <Uint8List>[];
  var _uploading = false;
  var _done = 0;
  var _total = 0;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  // Resizing here keeps uploads small and saves storage.
  Future<void> _pick(ImageSource source) => guard(context, () async {
        final List<XFile> picked;
        if (source == ImageSource.gallery) {
          picked = await _picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
        } else {
          final shot = await _picker.pickImage(
              source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
          picked = [?shot];
        }
        final bytes = [for (final file in picked) await file.readAsBytes()];
        if (mounted) setState(() => _files.addAll(bytes));
      });

  Future<void> _upload() async {
    setState(() {
      _uploading = true;
      _done = 0;
      _total = _files.length;
    });
    final repo = AppScope.of(context);
    final ok = await guard(context, () async {
      while (_files.isNotEmpty) {
        await repo.uploadPhoto(widget.event.id, _files.first, _caption.text.trim());
        if (!mounted) return;
        setState(() {
          _files.removeAt(0);
          _done++;
        });
      }
    });
    if (!mounted) return;
    setState(() => _uploading = false);
    if (ok) {
      showMessage(context,
          widget.event.requireApproval ? 'Sent. The host may need to approve them.' : 'Shared!');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_uploading,
        child: Page(
          title: 'Add photos',
          bottom: FilledButton(
            onPressed: _files.isEmpty || _uploading ? null : _upload,
            child: Text(_uploading ? 'Uploading...' : 'Upload ${_files.length} photos'),
          ),
          children: [
            Text('Up to ${widget.event.photoLimit} photos per guest'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _uploading ? null : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _uploading ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Camera'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_uploading) ...[
              Text('Uploading ${_done + 1 > _total ? _total : _done + 1} of $_total'),
              LinearProgressIndicator(value: _total == 0 ? 0 : _done / _total, color: coral),
              const SizedBox(height: 12),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _files.length; i++)
                  InputChip(
                    avatar: CircleAvatar(backgroundImage: MemoryImage(_files[i])),
                    label: Text('Photo ${i + 1}'),
                    onDeleted: _uploading ? null : () => setState(() => _files.removeAt(i)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _caption,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Caption (optional)'),
            ),
          ],
        ),
      );
}
