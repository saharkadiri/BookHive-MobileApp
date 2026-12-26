import 'dart:typed_data';

import 'package:flutter/material.dart';

class ReaderPhoto extends StatelessWidget {
  final String url;
  final double size;
  final Widget placeholder;

  const ReaderPhoto({
    super.key,
    required this.url,
    required this.size,
    required this.placeholder,
  });

  static (String, Uint8List)? _decoded;

  static Uint8List? _savedPhoto(String url) {
    if (!url.startsWith('data:')) return null;
    if (_decoded?.$1 != url) {
      _decoded = (url, Uri.parse(url).data!.contentAsBytes());
    }
    return _decoded!.$2;
  }

  @override
  Widget build(BuildContext context) {
    final saved = _savedPhoto(url);
    if (saved != null) {
      return Image.memory(
        saved,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : placeholder,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}
