import 'package:inkling/common/app_theme.dart';
import 'package:inkling/common/genre.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/books_repository.dart';
import 'package:inkling/config/service/download_notifier.dart';
import 'package:inkling/config/service/library_notifier.dart';
import 'package:inkling/config/widget/snack_bar.dart';
import 'package:inkling/features/book-details/widgets/download_widget.dart';
import 'package:inkling/models/books.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BookDetails extends ConsumerStatefulWidget {
  final Book book;
  const BookDetails({super.key, required this.book});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _BookDetailsState();
}

class _BookDetailsState extends ConsumerState<BookDetails> {
  String? hasDownloadedLink;
  LibraryStatus? libraryStatus;
  Future<void> hasDownloadLink() async {
    var link = await ref
        .read(bookNotifierProvider.notifier)
        .checkDownload(
          authors: widget.book.authors!,
          title: widget.book.title!,
          openLibraryWorkId: widget.book.openLibraryWorkId,
        );
    setState(() {
      hasDownloadedLink = link;
    });
  }

  Future<void> checkLibraryStatus() async {
    var status = await ref
        .read(bookNotifierProvider.notifier)
        .checkLibrary(book: widget.book);
    setState(() {
      libraryStatus = status;
    });
  }
    bool showSnackBar = false;
      String text = '';



  Future<void> downloadBook() async {
    try {
      var record = await ref
          .read(bookNotifierProvider.notifier)
          .downloadBook(book: widget.book, downloadUrl: hasDownloadedLink!);
      ref.read(libraryProvider.notifier).upsert(record);
      setState(() {
        libraryStatus = LibraryStatus.onDevice;
        checkLibraryStatus();
      });
    } catch (e) {
      debugPrint('DOWNLOAD ERROR: $e');
      if (!mounted) return;
      setState(() {
        showSnackBar = true;
        text = 'Download failed. Please try again.';
      });
      // ScaffoldMessenger.of(context).showSnackBar(
      //   const SnackBar(content: Text('Download failed. Please try again.')),
      // );
    }
  }

  Future<void> check() async {}

  @override
  void initState() {
    super.initState();
    hasDownloadLink();
    checkLibraryStatus();
  }

  // final genres = extractGenres(widget.book.subjects);
  @override
  Widget build(BuildContext context) {
    final progressMap = ref.watch(downloadProgressProvider);

    final url = hasDownloadedLink;
    final isDownloading = url != null && progressMap.containsKey(url);
    final progress = url == null ? null : progressMap[url];
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SizedBox.expand(
              child: Padding(
                padding: EdgeInsetsGeometry.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              context.pop();
                            },
                            icon: Icon(Icons.arrow_back_ios),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.book.title!,
                              style: context.text.titleLarge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 20),
                      Center(
                        child: CachedNetworkImage(
                          imageUrl: widget.book.coverUrl ?? '',
                          placeholder: (context, url) => Container(
                            alignment: .center,
                            child: Image.network(url),
                          ),
                          errorWidget: (context, url, error) =>
                              Icon(Icons.error),
                        ),
                      ),
                      SizedBox(height: 20),
                      Center(
                        child: Text(
                          widget.book.title!,
                          textAlign: .center,
                          style: AppType.wordmark(context.colors.textPrimary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(height: 10),
                      Center(
                        child: Text(
                          widget.book.authors?.isNotEmpty == true ||
                                  widget.book.authors != null
                              ? widget.book.authors!.join(', ')
                              : 'Unknown Author',
                          textAlign: .center,
                        ),
                      ),

                      SizedBox(height: 20),
                      if (libraryStatus == LibraryStatus.onDevice) ...[
                        SizedBox(
                          height: 60,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () async {
                              final library = await ref
                                  .read(bookNotifierProvider.notifier)
                                  .getLibrary();

                              final entry = library
                                  .where(
                                    (item) =>
                                        widget.book.openLibraryWorkId != null &&
                                        item.book.openLibraryWorkId ==
                                            widget.book.openLibraryWorkId,
                                  )
                                  .firstOrNull;

                              if (entry == null || !context.mounted) return;

                              context.push('/reader', extra: entry);
                            },
                            child: Text("Open"),
                          ),
                        ),
                        SizedBox(height: 10),
                        SizedBox(
                          height: 60,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: context.colors.accentSoft,
                            ),
                            child: Text(
                              "Study this book",
                              style: TextStyle(color: context.colors.heroStart),
                            ),
                          ),
                        ),
                      ],

                      if (libraryStatus != LibraryStatus.onDevice) ...[
                        SizedBox(
                          width: double.infinity,
                          height: 60,
                          child: ElevatedButton(
                            onPressed:
                                hasDownloadedLink != null &&
                                    hasDownloadedLink!.isNotEmpty
                                ? () {
                                    downloadBook();
                                  }
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  hasDownloadedLink != null &&
                                      hasDownloadedLink != 'None'
                                  ? context.colors.accent
                                  : context.colors.accentSoft,
                            ),
                            child: buildDownloadAction(
                              hasDownloadedLink: hasDownloadedLink,
                              libraryStatus: libraryStatus,
                              isDownloading: isDownloading,
                              downloadBook: downloadBook,
                              progress: progress,
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: 20),
                      Text("Genre", style: context.text.titleLarge),
                      Wrap(
                        children: widget.book.subjects != null
                            ? extractGenres(widget.book.subjects)
                                  .map(
                                    (subject) => Padding(
                                      padding: const EdgeInsets.all(4.0),
                                      child: Chip(label: Text(subject)),
                                    ),
                                  )
                                  .toList()
                            : [],
                      ),
                      if (widget.book.subjects == null)
                        Center(
                          child: Text(
                            "No genre available",
                            //  style: context.text.bodyLarge,
                          ),
                        ),
                      SizedBox(height: 20),
                      Text("About", style: context.text.titleLarge),
                      SizedBox(height: 10),
                      Center(
                        child: Text(
                          widget.book.description ?? "No description available",
                        ),
                      ),
                      SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
            if (showSnackBar)
              SnackBarWidget(
                text: text,
                backgroundColor: Colors.red,
                onDismissed: () {
                  setState(() {
                    showSnackBar = false;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}
