import 'package:book/common/app_theme.dart';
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
                      CachedNetworkImage(
                        imageUrl: widget.book.coverUrl ?? '',
                        placeholder: (context, url) => Container(
                          alignment: .center,
                          child: Image.network(url),
                        ),
                        errorWidget: (context, url, error) => Icon(Icons.error),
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
                          onPressed: () {},
                          child: Text('Download Free EPUB'),
                        ),
                      ),
                      SizedBox(height: 20),
                      Text("Genre", style: context.text.titleLarge),
                      Wrap(
                        children: widget.book.subjects!
                            .map(
                              (subject) => Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: Chip(label: Text(subject)),
                              ),
                            )
                            .toList(),
                      ),
                      SizedBox(height: 20),
                      Text("About", style: context.text.titleLarge),
                      SizedBox(height: 10),
                      Text(
                        widget.book.description ?? "No description available",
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
