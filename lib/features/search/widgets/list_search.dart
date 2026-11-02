import 'package:cached_network_image/cached_network_image.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/models/books.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ListSearch extends ConsumerStatefulWidget {
  final List<Book> books;
  const ListSearch({super.key, required this.books});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ListSearchState();
}

class _ListSearchState extends ConsumerState<ListSearch> {
  @override
  Widget build(BuildContext context) {
    return widget.books != null && widget.books != []
        ? ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              final book = widget.books[index];
              return InkWell(
                onTap: () {
                  // Handle tap on the book
                  context.push('/book-details', extra: book);
                },
                child: Container(
                  margin: EdgeInsets.only(bottom: 10),

                  child: Row(
                    children: [
                      book.coverUrl != null
                          ? CachedNetworkImage(
                              imageUrl: book.coverUrl!,
                              height: 120,
                              width: 80,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                height: 120,
                                width: 80,
                                color: Colors.grey.shade300,
                              ),
                              errorWidget: (context, url, error) => Container(
                                height: 120,
                                width: 80,
                                color: Colors.grey.shade300,
                                alignment: Alignment.center,
                                child: const Icon(Icons.menu_book_rounded),
                              ),
                            )
                          : Container(
                              height: 120,
                              width: 80,
                              color: Colors.grey.shade300,
                            ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              book.title ?? 'No Title',
                              style: context.text.titleMedium,
                            ),
                            if (book.authors != null)
                              Text(
                                book.authors!.join(', '),
                                style: context.text.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            separatorBuilder: (context, index) => Divider(),
            itemCount: widget.books.length,
          )
        : Column(
            children: [
              SizedBox(height: 20),
              Text(
                'No books found',
                //  style: context.text.bodyLarge,
              ),
            ],
          );
  }
}
