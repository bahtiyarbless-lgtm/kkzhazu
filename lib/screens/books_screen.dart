import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bible_models.dart';
import '../providers/bible_provider.dart';
import '../providers/settings_provider.dart';
import '../themes/app_theme.dart';
import 'home_screen.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedBookId;
  bool _showChapters = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _selectBook(String bookId) {
    setState(() {
      _selectedBookId = bookId;
      _showChapters = true;
    });
  }

  void _goBackToBooks() {
    setState(() {
      _showChapters = false;
      _selectedBookId = null;
    });
  }

  void _selectChapter(int chapter) {
    final bible = context.read<BibleProvider>();
    if (_selectedBookId != null) {
      bible.goToBook(_selectedBookId!);
      bible.goToChapter(chapter);
    }
    
    // Reset state
    setState(() {
      _showChapters = false;
      _selectedBookId = null;
    });
    
    // Switch to reader tab
    final homeState = context.findAncestorStateOfType<HomeScreenState>();
    if (homeState != null) {
      homeState.switchToReader();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bible = context.watch<BibleProvider>();
    final settings = context.watch<SettingsProvider>();
    final isSepia = settings.isSepia;

    final oldTestament = bible.oldTestamentBooks;
    final newTestament = bible.newTestamentBooks;

    if (bible.isLoading) {
      return Scaffold(
        backgroundColor: isSepia ? AppTheme.sepiaBackground : null,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: isSepia ? AppTheme.sepiaBackground : null,
      appBar: AppBar(
        backgroundColor: isSepia ? AppTheme.sepiaSurface : null,
        leading: _showChapters
            ? IconButton(
                icon: Icon(Icons.arrow_back,
                    color: isSepia ? AppTheme.sepiaText : null),
                onPressed: _goBackToBooks,
              )
            : null,
        title: Text(
          _showChapters
              ? (bible.getBookById(_selectedBookId ?? '')?.kazakhName ?? 'Кітап')
              : 'Кітаптар',
          style: TextStyle(color: isSepia ? AppTheme.sepiaText : null),
        ),
        bottom: _showChapters
            ? null
            : TabBar(
                controller: _tabController,
                labelColor: isSepia ? AppTheme.sepiaText : AppTheme.primaryColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor:
                    isSepia ? AppTheme.sepiaText : AppTheme.primaryColor,
                tabs: [
                  Tab(text: 'Таурат (${oldTestament.length})'),
                  Tab(text: 'Інжіл (${newTestament.length})'),
                ],
              ),
      ),
      body: _showChapters
          ? _buildChapterGrid(bible, isSepia)
          : TabBarView(
              controller: _tabController,
              children: [
                _buildBooksList(oldTestament, bible, isSepia),
                _buildBooksList(newTestament, bible, isSepia),
              ],
            ),
    );
  }

  Widget _buildBooksList(List<Book> books, BibleProvider bible, bool isSepia) {
    if (books.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.library_books_outlined,
                size: 64, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text('Кітаптар жүктелуде...',
                style:
                    TextStyle(fontSize: 16, color: Colors.grey.withOpacity(0.8))),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        final isCurrentBook = book.id == bible.currentBookId;

        return ListTile(
          onTap: () => _selectBook(book.id),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isCurrentBook
                  ? (isSepia
                      ? AppTheme.sepiaText.withOpacity(0.15)
                      : AppTheme.primaryColor.withOpacity(0.15))
                  : (isSepia
                      ? AppTheme.sepiaSurface
                      : Colors.grey.withOpacity(0.1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                book.abbreviation,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isCurrentBook
                      ? (isSepia ? AppTheme.sepiaText : AppTheme.primaryColor)
                      : (isSepia ? AppTheme.sepiaSecondary : Colors.grey[600]),
                ),
              ),
            ),
          ),
          title: Text(
            book.kazakhName,
            style: TextStyle(
              fontWeight: isCurrentBook ? FontWeight.bold : FontWeight.normal,
              color: isSepia ? AppTheme.sepiaText : null,
            ),
          ),
          subtitle: Text(
            '${book.chapterCount} тарау',
            style: TextStyle(
                fontSize: 13,
                color: isSepia ? AppTheme.sepiaSecondary : Colors.grey),
          ),
          trailing: Icon(Icons.chevron_right,
              color: isSepia ? AppTheme.sepiaSecondary : Colors.grey),
        );
      },
    );
  }

  Widget _buildChapterGrid(BibleProvider bible, bool isSepia) {
    final book = bible.getBookById(_selectedBookId ?? '');
    if (book == null) {
      return const Center(child: Text('Кітап табылмады'));
    }

    final primaryColor = isSepia ? AppTheme.sepiaText : AppTheme.primaryColor;
    final currentChapter =
        _selectedBookId == bible.currentBookId ? bible.currentChapter : 0;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Тарауды таңдаңыз',
            style: TextStyle(
              fontSize: 16,
              color: isSepia ? AppTheme.sepiaSecondary : Colors.grey[600],
            ),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              childAspectRatio: 1,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: book.chapterCount,
            itemBuilder: (context, index) {
              final chapterNum = index + 1;
              final isCurrent = chapterNum == currentChapter;

              return Material(
                color: isCurrent ? primaryColor : primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => _selectChapter(chapterNum),
                  borderRadius: BorderRadius.circular(12),
                  child: Center(
                    child: Text(
                      '$chapterNum',
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.bold : FontWeight.w500,
                        fontSize: 16,
                        color: isCurrent
                            ? Colors.white
                            : (isSepia ? AppTheme.sepiaText : null),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
