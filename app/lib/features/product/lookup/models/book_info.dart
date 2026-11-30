class BookInfo {
  final String? title;
  final List<String> authors;
  final String? publisher;
  final String? publishDate;
  final String? coverUrl;

  const BookInfo({
    this.title,
    this.authors = const [],
    this.publisher,
    this.publishDate,
    this.coverUrl,
  });

  factory BookInfo.fromJson(Map<String, dynamic> json) {
    final authors = <String>[];
    final authorEntries = json['authors'];
    if (authorEntries is List) {
      for (final author in authorEntries) {
        if (author is Map<String, dynamic>) {
          final name = author['name'];
          if (name is String) {
            authors.add(name);
          }
        } else if (author is String) {
          authors.add(author);
        }
      }
    }

    String? publisher;
    final publishers = json['publishers'];
    if (publishers is List && publishers.isNotEmpty) {
      final firstPublisher = publishers.first;
      if (firstPublisher is String) {
        publisher = firstPublisher;
      }
    }

    String? publishDate;
    final date = json['publish_date'];
    if (date is String) {
      publishDate = date;
    }

    String? coverUrl;
    final covers = json['covers'];
    if (covers is List && covers.isNotEmpty) {
      final coverId = covers.first;
      if (coverId is int) {
        coverUrl = 'https://covers.openlibrary.org/b/id/$coverId-L.jpg';
      } else if (coverId is String) {
        coverUrl = coverId;
      }
    }
    final cover = json['cover'];
    if (cover is Map<String, dynamic>) {
      final large = cover['large'];
      if (large is String) {
        coverUrl = large;
      }
    }

    return BookInfo(
      title: json['title'] as String?,
      authors: authors,
      publisher: publisher,
      publishDate: publishDate,
      coverUrl: coverUrl,
    );
  }
}
