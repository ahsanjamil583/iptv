import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;

class OptimizedImageWidget extends StatefulWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String? errorIcon;
  
  const OptimizedImageWidget({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.errorIcon,
  });

  @override
  State<OptimizedImageWidget> createState() => _OptimizedImageWidgetState();
}

class _OptimizedImageWidgetState extends State<OptimizedImageWidget> {
  Uint8List? _optimizedImage;
  bool _isLoading = true;
  bool _hasError = false;
  
  @override
  void initState() {
    super.initState();
    _loadAndOptimizeImage();
  }
  
  Future<void> _loadAndOptimizeImage() async {
    try {
      // Load image from network
      final byteData = await NetworkAssetBundle(Uri.parse(widget.url)).load('');
      final originalBytes = byteData.buffer.asUint8List();
      
      // Optimize image
      final image = img.decodeImage(originalBytes);
      if (image != null) {
        // Resize if too large
        const maxSize = 200;
        img.Image optimized;
        
        if (image.width > maxSize || image.height > maxSize) {
          optimized = img.copyResize(image, width: maxSize);
        } else {
          optimized = image;
        }
        
        // Encode as JPEG with quality 85
        _optimizedImage = img.encodeJpg(optimized, quality: 85);
      }
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('[Image] Error loading/optimizing: $e');
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    
    if (_hasError || _optimizedImage == null) {
      return _buildErrorWidget();
    }
    
    return Image.memory(
      _optimizedImage!,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      cacheWidth: widget.width?.toInt(),
      cacheHeight: widget.height?.toInt(),
    );
  }
  
  Widget _buildErrorWidget() {
    return Container(
      width: widget.width ?? 40,
      height: widget.height ?? 40,
      color: Colors.grey[900],
      child: Icon(
        Icons.broken_image,
        color: Colors.white54,
        size: (widget.width ?? 40) * 0.5,
      ),
    );
  }
}