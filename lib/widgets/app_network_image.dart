import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

/// A robust image rendering widget that automatically handles:
/// 1. Base64 data URIs (`data:image/...;base64,...`) on BOTH Web and Native Android/iOS.
/// 2. HTTP/HTTPS network URLs with caching (`CachedNetworkImage`).
/// 3. Fallback placeholder & error widgets.
class AppNetworkImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget Function(BuildContext, String)? placeholder;
  final Widget Function(BuildContext, String, dynamic)? errorWidget;

  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.errorWidget,
  });

  Widget _defaultPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceVariant,
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: AppColors.textHint,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmedUrl = imageUrl.trim();

    if (trimmedUrl.isEmpty) {
      return errorWidget?.call(context, imageUrl, 'Empty URL') ??
          _defaultPlaceholder();
    }

    // 1. Handle Base64 Data URIs (e.g. data:image/jpeg;base64,...)
    if (trimmedUrl.startsWith('data:')) {
      try {
        final commaIndex = trimmedUrl.indexOf(',');
        final base64Str = commaIndex != -1
            ? trimmedUrl.substring(commaIndex + 1)
            : trimmedUrl;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (ctx, err, stack) {
            return errorWidget?.call(ctx, imageUrl, err) ??
                _defaultPlaceholder();
          },
        );
      } catch (e) {
        return errorWidget?.call(context, imageUrl, e) ??
            _defaultPlaceholder();
      }
    }

    // 2. Handle HTTP/HTTPS URLs with CachedNetworkImage
    if (trimmedUrl.startsWith('http://') || trimmedUrl.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: trimmedUrl,
        width: width,
        height: height,
        fit: fit,
        placeholder: placeholder != null
            ? (ctx, url) => placeholder!(ctx, url)
            : null,
        errorWidget: errorWidget != null
            ? (ctx, url, err) => errorWidget!(ctx, url, err)
            : (_, __, ___) => _defaultPlaceholder(),
      );
    }

    // 3. Fallback for unexpected format
    return errorWidget?.call(context, imageUrl, 'Invalid URL scheme') ??
        _defaultPlaceholder();
  }
}
