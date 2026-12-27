import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class PhotoViewScreen extends StatefulWidget {
  const PhotoViewScreen({super.key, required this.event, required this.photos, required this.index});
  final Event event;
  final List<Photo> photos;
  final int index;

  @override
  State<PhotoViewScreen> createState() => _PhotoViewScreenState();
}

class _PhotoViewScreenState extends State<PhotoViewScreen> {
  late var _index = widget.index;
  late final _controller = PageController(initialPage: widget.index);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final photo = widget.photos[_index];
    final canDelete = photo.userId == repo.user!.id || widget.event.hostId == repo.user!.id;
    return Scaffold(
      backgroundColor: plum,
      appBar: AppBar(backgroundColor: plum, foregroundColor: Colors.white),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.photos.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => InteractiveViewer(
                  child: PhotoImage(widget.photos[i], fit: BoxFit.contain)),
            ),
          ),
          Material(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: ListTile(
                title: Text(photo.uploader),
                subtitle: Text(photo.caption.isEmpty ? formatDate(photo.createdAt) : photo.caption),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.event.allowLikes) ...[
                      IconButton(
                        tooltip: 'Like',
                        icon: Icon(photo.liked ? Icons.favorite : Icons.favorite_border, color: coral),
                        onPressed: () async {
                          await guard(context, () => repo.toggleLike(photo));
                          if (mounted) setState(() {});
                        },
                      ),
                      Text('${photo.likes}'),
                    ],
                    if (widget.event.allowDownloads && (photo.url ?? '').isNotEmpty)
                      IconButton(
                        tooltip: 'Copy download link (valid 1 hour)',
                        icon: const Icon(Icons.link),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: photo.url!));
                          if (context.mounted) showMessage(context, 'Link copied. Open it in a browser to save.');
                        },
                      ),
                    if (canDelete)
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await guard(context, () => repo.deletePhoto(photo));
                          if (ok && context.mounted) Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
