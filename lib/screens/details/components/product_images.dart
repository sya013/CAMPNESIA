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
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
          child: AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.network(
                widget.product.images[selectedImage],
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                        ? child
                        : const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: Icon(Icons.broken_image_outlined,
                        size: 50, color: Colors.grey),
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
                (index) => SmallProductImage(
                  isSelected: index == selectedImage,
                  press: () {
                    setState(() {
                      selectedImage = index;
                    });
                  },
                  image: widget.product.images[index],
                ),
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
    return GestureDetector(
      onTap: widget.press,
      child: AnimatedContainer(
        duration: defaultDuration,
        margin:
            const EdgeInsets.symmetric(horizontal: 8), // Jarak antar thumbnail
        padding: const EdgeInsets.all(8),
        height: 50,
        width: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: kPrimaryColor.withValues(alpha: widget.isSelected ? 1 : 0),
              width: 2), // Border lebih tebal saat dipilih
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            widget.image,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) =>
                loadingProgress == null
                    ? child
                    : const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
            errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.broken_image_outlined, size: 16),
          ),
        ),
      ),
    );
  }
}
