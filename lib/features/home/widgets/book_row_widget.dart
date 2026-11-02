import 'package:cached_network_image/cached_network_image.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/models/books.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class BookRowWidget extends StatelessWidget {
  final List<Book> books;

  const BookRowWidget({super.key, required this.books});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    if (books.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 30).copyWith(bottom: 0),
        child: Center(child: Text('Books list empty')),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: books.length > 10 ? 10 : books.length,
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: width * 0.5,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: height / 1600,
      ),
      itemBuilder: (context, index) {
        final book = books[index];

        return GestureDetector(
          onTap: () {
            context.push('/book-details', extra: book);
          },
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.surface,
              //    color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cover image: approximately half of the card.
                Container(
                  height: height * 0.19,
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: book.coverUrl != null && book.coverUrl!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: book.coverUrl!,
                            fit: BoxFit.fill,
                            alignment: Alignment.topCenter,
                            placeholder: (context, url) =>
                                _buildCoverPlaceholder(context),
                            errorWidget: (context, url, error) =>
                                _buildCoverPlaceholder(context),
                          )
                        : _buildCoverPlaceholder(context),
                  ),
                ),

                // Book details.
                Expanded(
                  //  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title?.trim().isNotEmpty == true
                              ? book.title!
                              : 'Untitled',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          book.authors?.isNotEmpty == true
                              ? book.authors!.join(', ')
                              : 'Unknown author',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color
                                    ?.withValues(alpha: 0.7),
                              ),
                        ),
                        const Spacer(),
                        if (book.pageCount != null && book.pageCount! > 0)
                          Row(
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                size: 14,
                                color: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.color,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${book.pageCount} pages',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCoverPlaceholder(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.menu_book_rounded,
        size: 40,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
