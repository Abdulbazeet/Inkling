import 'package:book/common/app_theme.dart';
import 'package:book/models/books.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ListSearch extends ConsumerStatefulWidget {
  final List<Book> books;
  const ListSearch({super.key, required this.books});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ListSearchState();
}

class _ListSearchState extends ConsumerState<ListSearch> {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      itemBuilder: (context, index) {
        final book = widget.books[index];
        return Container(
          margin: EdgeInsets.only(bottom: 10),

          child: Row(
            children: [
              if (book.coverUrl != null)
                Image.network(
                  book.coverUrl!,
                  height: 120,
                  width: 80,
                  fit: BoxFit.cover,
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
        );
      },
      separatorBuilder: (context, index) => Divider(),
      itemCount: widget.books.length,
    );
  }
}
