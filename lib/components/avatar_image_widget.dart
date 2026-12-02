import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class AvatarImageWidget extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;

  const AvatarImageWidget({
    Key? key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final fallback = placeholder ??
        Container(
          width: width,
          height: height,
          color: Colors.grey.shade300,
          alignment: Alignment.center,
          child: Icon(
            Icons.person,
            size: (width != null ? width! * 0.5 : 24.0),
            color: Colors.white,
          ),
        );

    final rawUrl = imageUrl?.trim() ?? '';
    if (rawUrl.isEmpty) {
      return fallback;
    }

    // Support for Base64 Data URI or raw Base64 string
    final isBase64 = rawUrl.startsWith('data:image') ||
        (!rawUrl.startsWith('http://') &&
            !rawUrl.startsWith('https://') &&
            rawUrl.length > 100);

    if (isBase64) {
      try {
        final cleanBase64 = (rawUrl.contains(',')
                ? rawUrl.split(',').last
                : rawUrl)
            .replaceAll(RegExp(r'\s+'), '');
        final Uint8List bytes = base64Decode(cleanBase64);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => fallback,
        );
      } catch (_) {
        return fallback;
      }
    }

    if (kIsWeb) {
      return Image.network(
        rawUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return placeholder ??
              Container(
                width: width,
                height: height,
                color: Colors.grey.shade200,
              );
        },
      );
    }

    // Standard HTTP / HTTPS network image
    return CachedNetworkImage(
      imageUrl: rawUrl,
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      errorWidget: (_, __, ___) => fallback,
      placeholder: (_, __) =>
          placeholder ??
          Container(
            width: width,
            height: height,
            color: Colors.grey.shade200,
          ),
    );
  }
}
