import 'package:book/common/app_theme.dart';
import 'package:book/config/service/books_notifier.dart';
import 'package:book/config/service/books_repository.dart';
import 'package:book/models/books.dart';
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

  Future<void> downloadBook() async {
    await ref
        .read(bookNotifierProvider.notifier)
        .downloadBook(book: widget.book, downloadUrl: hasDownloadedLink!);

    setState(() {
      checkLibraryStatus();
    });
  }

  @override
  void initState() {
    super.initState();
    hasDownloadLink();
    checkLibraryStatus();
  }

  @override
  Widget build(BuildContext context) {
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
                          widget.book.authors!.join(', '),
                          textAlign: .center,
                        ),
                      ),

                      SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: ElevatedButton(
                          onPressed:
                              hasDownloadedLink != null &&
                                  hasDownloadedLink!.isNotEmpty
                              ? () {}
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                hasDownloadedLink != null &&
                                    hasDownloadedLink!.isNotEmpty
                                ? context.colors.accent
                                : context.colors.accentSoft,
                          ),
                          child: hasDownloadedLink == null
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        //  color: Colors.white,
                                        //      strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Text('Checking for download link...'),
                                  ],
                                )
                              : hasDownloadedLink == 'None'
                              ? Text('No download link available')
                              : Text('Download Free EPUB'),
                        ),
                      ),
                      SizedBox(height: 20),
                      Text("Genre", style: context.text.titleLarge),
                      Wrap(
                        children: widget.book.subjects != null
                            ? widget.book.subjects!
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
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
