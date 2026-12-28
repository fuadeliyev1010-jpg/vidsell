import 'dart:io';
import 'package:flutter/material.dart';
import 'package:vidsell/features/cabinet/pages/media_picker_bottom_sheet.dart';
import 'package:vidsell/features/cabinet/widgets/circle_crop_overlay_painter.dart';
import 'package:vidsell/l10n/app_localizations_extensions.dart';

class ListingPhotos extends StatelessWidget {
  const ListingPhotos({
    super.key,
    required this.photos,
    required this.onAdd,
    required this.onRemove,
  });
  final List<String> photos;
  final ValueChanged<String> onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        context.l10n.marketPhotos,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < photos.length; i++)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox.square(
                dimension: 96,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image(
                      image: photos[i].startsWith('http')
                          ? NetworkImage(photos[i])
                          : FileImage(File(photos[i])) as ImageProvider,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton.filled(
                        tooltip: context.l10n.delete,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                        ),
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => onRemove(i),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SizedBox.square(
            dimension: 96,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => showMediaPickerBottomSheet(
                context: context,
                cropShape: ImageCropShape.square,
                onImageSelected: (file) {
                  if (context.mounted) onAdd(file.path);
                },
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_photo_alternate_outlined),
                  Text(
                    context.l10n.addListingPhoto,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
