import 'package:inkling/config/service/books_repository.dart';
import 'package:flutter/material.dart';

Widget buildDownloadAction({
  required String? hasDownloadedLink,
  required LibraryStatus? libraryStatus,
  required bool isDownloading,
  required void Function() downloadBook,
  required double? progress,
}) {
  {
    final percent = progress == null ? null : (progress * 100).round();

    // 1. A download is running: show your progress widget.
    if (isDownloading) {
      return Text('Downloading ${percent ?? '0.0'}%...');
    }

    // 2. Already on this device: show your Read widget.
    //    This must come BEFORE the link check, because the link is not
    //    looked up for books that are already on the device.
    // if (libraryStatus == LibraryStatus.onDevice) {
    //   return
    // }

    // 3. Still checking. If libraryStatus can be null while loading, include
    //    it here so a Download button doesn't flash before it turns into Read.
    //    If it is never null, drop the first condition.
    if (libraryStatus == null || hasDownloadedLink == null) {
      return const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(width: 20, height: 20, child: CircularProgressIndicator()),
          SizedBox(width: 10),
          Text('Checking for download link...'),
        ],
      );
    }

    // 4. No EPUB exists for this book.
    if (hasDownloadedLink == 'None') {
      return const Text('No download link available');
    }

    // 5. A link exists. If the book is in the library but its file is not on
    //    this device (new device, or after sign-out), say so.
    return Text(
      libraryStatus == LibraryStatus.notOnDevice
          ? 'Download again'
          : 'Download Free EPUB',
    );
  }
}
