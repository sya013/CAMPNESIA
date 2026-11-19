import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../models/Product.dart';

class ProductImages extends StatefulWidget {
  const ProductImages({
    Key? key,
    required this.product,
  }) : super(key: key);

  final Product product;

  @override
  State<ProductImages> createState() => _ProductImagesState();
}

class _ProductImagesState extends State<ProductImages> {
  int selectedImage = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.product.images.isEmpty) {
      return const AspectRatio(
          aspectRatio: 1,
          child: Center(
              child: Icon(Icons.image_not_supported_outlined,
                  semanticLabel: 'Foto peralatan belum tersedia', size: 48)));
    }
    return Column(
      children: [
        // Gambar Utama Dibuat Responsif
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: context.layout.cardRadius,
              child: Image.network(
                widget.product.images[selectedImage],
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                        ? child
                        : const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  child: Center(
                    child: Icon(Icons.broken_image_outlined,
                        size: 50,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
            ),
          ),
        ),

        // LOGIKA: Thumbnail hanya muncul jika gambar lebih dari 1
        if (widget.product.images.length > 1)
          Wrap(
            alignment: WrapAlignment.center,
            runSpacing: 8,
            children: [
              ...List.generate(
                widget.product.images.length,
                (index) => Tooltip(
                    message: 'Pilih foto ${index + 1}',
                    child: SmallProductImage(
                      isSelected: index == selectedImage,
                      press: () {
                        setState(() {
                          selectedImage = index;
                        });
                      },
                      image: widget.product.images[index],
                    )),
              ),
            ],
          ),

        // Jarak aman di bawah gambar
        const SizedBox(height: 20),
      ],
    );
  }
}

class SmallProductImage extends StatefulWidget {
  const SmallProductImage(
      {super.key,
      required this.isSelected,
      required this.press,
      required this.image});

  final bool isSelected;
  final VoidCallback press;
  final String image;

  @override
  State<SmallProductImage> createState() => _SmallProductImageState();
}

class _SmallProductImageState extends State<SmallProductImage> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: OutlinedButton(
        onPressed: widget.press,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(56, 56),
          padding: const EdgeInsets.all(6),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
          side: BorderSide(
              color: widget.isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
              width: widget.isSelected ? 2 : 1),
          shape: RoundedRectangleBorder(
              borderRadius: context.layout.controlRadius),
        ),
        child: ClipRRect(
          borderRadius: context.layout.cardRadius,
          child: SizedBox(
              width: 40,
              height: 40,
              child: Image.network(
                widget.image,
                excludeFromSemantics: true,
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                        ? child
                        : const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.broken_image_outlined, size: 16),
              )),
        ),
      ),
    );
  }
}
