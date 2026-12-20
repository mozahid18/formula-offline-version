import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';

import 'database.dart';
import 'selection_data.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  List<OfflineBook>? _books;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    setState(() => _loading = true);
    try {
      final books = await _buildBooksList();
      if (!mounted) return;
      setState(() {
        _books = books;
        _loading = false;
      });
    } catch (e) {
      debugPrint('BooksScreen load error → $e');
      if (!mounted) return;
      setState(() {
        _books = [];
        _loading = false;
      });
    }
  }

  /// Build book list from:
  ///   1. Distinct institutes in DB (ground truth)
  ///   2. Optional `books.json` metadata (pretty names)
  Future<List<OfflineBook>> _buildBooksList() async {
    final institutes =
        await OfflineQBDB.instance.getDistinctInstitutes();
    final metadata = await QbSeeder.getBooksMetadata();

    final books = <OfflineBook>[];
    int autoId = 1;

    for (final institute in institutes) {
      final meta = metadata[institute];
      final questionCount =
          await OfflineQBDB.instance.getQuestionCount(institute);

      final rawCategory = meta?['category'] as String?;
      final category = (rawCategory == null || rawCategory.isEmpty)
          ? 'all'
          : rawCategory;

      final defaultName = '$institute প্রশ্নব্যাংক';
      final defaultDesc = '$institute এর $questionCount টি প্রশ্ন';

      books.add(OfflineBook(
        id: (meta?['id'] as num?)?.toInt() ?? autoId,
        category: category,
        instituteName: institute,
        qbName: (meta?['qb_name'] as String?) ?? defaultName,
        description: (meta?['description'] as String?) ?? defaultDesc,
        imageUrl: (meta?['image_url'] as String?) ?? '',
        priority: (meta?['priority'] as num?)?.toInt() ?? 0,
      ));
      autoId++;
    }

    // Sort: priority > 0 first (ascending), then by institute name
    books.sort((a, b) {
      if (a.priority == 0 && b.priority == 0) {
        return a.instituteName.compareTo(b.instituteName);
      }
      if (a.priority == 0) return 1;
      if (b.priority == 0) return -1;
      return a.priority.compareTo(b.priority);
    });

    return books;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<OfflineBook> get _filteredBooks {
    final all = _books ?? [];
    final q = _searchQuery.toLowerCase().trim();
    if (q.isEmpty) return all;
    return all.where((b) {
      return b.qbName.toLowerCase().contains(q) ||
          b.instituteName.toLowerCase().contains(q) ||
          b.description.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final books = _filteredBooks;
    final hasAnyBook = (_books?.isNotEmpty ?? false);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3F0),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Color(0xFF1E293B)),
                    onPressed: () => context.go('/home'),
                  ),
                  const Expanded(
                    child: Text(
                      'প্রশ্নব্যাংক',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search field
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'প্রশ্নব্যাংক খুঁজুন...',
                  prefixIcon:
                      const Icon(Icons.search, color: Color(0xFF086512)),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close,
                              color: Color(0xFF086512)),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
            ),

            // Body
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadBooks,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : books.isEmpty
                        ? Center(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 80),
                              child: Text(
                                hasAnyBook
                                    ? 'কোনো প্রশ্নব্যাংক পাওয়া যায়নি'
                                    : 'কোনো প্রশ্নব্যাংক পাওয়া যায়নি\n\n'
                                        'assets/questionbank/ এ\n'
                                        '*.json.gz ফাইল রাখুন\n'
                                        '(যেমন: RU.json.gz)',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF64748B),
                                  height: 1.6,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            physics:
                                const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 12),
                            itemCount: books.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 18),
                                child: _BookCard(book: books[index]),
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  final OfflineBook book;

  const _BookCard({required this.book});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x0F000000)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x14000000),
              offset: Offset(0, 4),
              blurRadius: 8),
          BoxShadow(
              color: Color(0x0F000000),
              offset: Offset(0, 8),
              blurRadius: 20),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 42,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(20)),
                    child: book.imageUrl.isEmpty
                        ? Container(
                            color: const Color(0xFFF8FAFC),
                            child: const Icon(Icons.book,
                                size: 50, color: Color(0xFF94A3B8)),
                          )
                        : CachedNetworkImage(
                            imageUrl: book.imageUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: const Color(0xFFF8FAFC),
                              child: const Icon(Icons.book,
                                  size: 50, color: Color(0xFF94A3B8)),
                            ),
                          ),
                  ),
                ),
                Expanded(
                  flex: 58,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 20, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.qbName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A2E),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          book.instituteName,
                          style: const TextStyle(
                            color: Color(0xFF1CA34D),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        if (book.description.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            book.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF475569)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
            child: GestureDetector(
              onTap: () {
                context.go(
                  '/books/${book.category}/${book.instituteName}/qb-selection',
                  extra: {
                    'qbName': book.qbName,
                    'description': book.description,
                  },
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF26D865),
                      Color(0xFF23C55E),
                      Color(0xFF1CA34D)
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF15803C),
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Read Now',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward,
                        size: 15, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}