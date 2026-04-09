import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/bible_models.dart';
import '../models/user_data_models.dart';
import '../providers/bible_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/bookmarks_provider.dart';
import '../providers/notes_provider.dart';
import '../themes/app_theme.dart';
import '../widgets/chapter_selector.dart';
import '../widgets/reading_settings_sheet.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final ScrollController _scrollController = ScrollController();
  Set<int> _selectedVerses = {};
  bool _isSelectionMode = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleVerseSelection(int verseNumber) {
    setState(() {
      if (_selectedVerses.contains(verseNumber)) {
        _selectedVerses.remove(verseNumber);
        if (_selectedVerses.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedVerses.add(verseNumber);
        _isSelectionMode = true;
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedVerses.clear();
      _isSelectionMode = false;
    });
  }

  String _getSelectedText(BibleProvider bible) {
    final chapter = bible.currentChapterData;
    if (chapter == null) return '';

    final book = bible.currentBook;
    final sortedVerses = _selectedVerses.toList()..sort();
    
    final verses = sortedVerses.map((num) {
      try {
        return chapter.verses.firstWhere((v) => v.number == num);
      } catch (_) {
        return null;
      }
    }).whereType<Verse>();

    final text = verses.map((v) => '${v.number}. ${v.text}').join('\n');
    final reference = '${book?.kazakhName ?? ''} ${bible.currentChapter}:${sortedVerses.first}'
        '${sortedVerses.length > 1 ? '-${sortedVerses.last}' : ''}';

    return '$text\n\n— $reference';
  }

  void _shareSelectedVerses(BibleProvider bible) {
    final text = _getSelectedText(bible);
    Share.share(text);
    _clearSelection();
  }

  void _copySelectedVerses(BibleProvider bible) {
    final text = _getSelectedText(bible);
    Clipboard.setData(ClipboardData(text: text));
    _clearSelection();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Көшірілді'), duration: Duration(seconds: 2)),
    );
  }

  void _bookmarkSelectedVerses(BibleProvider bible, BookmarksProvider bookmarks) {
    final sortedVerses = _selectedVerses.toList()..sort();
    for (final verseNum in sortedVerses) {
      final ref = VerseReference(
        bookId: bible.currentBookId,
        chapter: bible.currentChapter,
        verse: verseNum,
      );
      bookmarks.addBookmark(ref);
    }
    _clearSelection();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Бетбелгіге қосылды'), duration: Duration(seconds: 2)),
    );
  }

  void _showChapterSelector() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ChapterSelector(),
    );
  }

  void _showReadingSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const ReadingSettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bible = context.watch<BibleProvider>();
    final settings = context.watch<SettingsProvider>();
    final bookmarks = context.watch<BookmarksProvider>();
    final notes = context.watch<NotesProvider>();

    final book = bible.currentBook;
    final chapter = bible.currentChapterData;
    final isSepia = settings.isSepia;
    final isAmoled = settings.isAmoled;

    Color backgroundColor;
    if (isSepia) {
      backgroundColor = AppTheme.sepiaBackground;
    } else if (isAmoled) {
      backgroundColor = AppTheme.amoledBackground;
    } else {
      backgroundColor = Theme.of(context).scaffoldBackgroundColor;
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildAppBar(bible, book, isSepia, isAmoled, bookmarks),
      body: bible.isLoading
          ? const Center(child: CircularProgressIndicator())
          : chapter == null || chapter.verses.isEmpty
              ? _buildEmptyState()
              : _buildContent(bible, settings, notes, book, chapter),
      bottomNavigationBar: _isSelectionMode
          ? _buildSelectionBar(bible, bookmarks)
          : _buildNavigationBar(bible, isSepia, isAmoled),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BibleProvider bible,
    Book? book,
    bool isSepia,
    bool isAmoled,
    BookmarksProvider bookmarks,
  ) {
    if (_isSelectionMode) {
      return AppBar(
        backgroundColor: isSepia ? AppTheme.sepiaSurface : AppTheme.primaryColor,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: _clearSelection,
        ),
        title: Text(
          '${_selectedVerses.length} таңдалды',
          style: const TextStyle(color: Colors.white),
        ),
      );
    }

    return AppBar(
      backgroundColor: isSepia
          ? AppTheme.sepiaSurface
          : isAmoled
              ? AppTheme.amoledSurface
              : null,
      title: GestureDetector(
        onTap: _showChapterSelector,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${book?.kazakhName ?? 'Киелі Жазу'} ${bible.currentChapter}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isSepia ? AppTheme.sepiaText : null,
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color: isSepia ? AppTheme.sepiaText : null,
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.text_fields,
              color: isSepia ? AppTheme.sepiaText : null),
          onPressed: _showReadingSettings,
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.menu_book, size: 64, color: Colors.grey.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text(
            'Бұл тарауда мәлімет жоқ',
            style: TextStyle(fontSize: 16, color: Colors.grey.withOpacity(0.8)),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _showChapterSelector,
            child: const Text('Басқа тарауды таңдау'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BibleProvider bible,
    SettingsProvider settings,
    NotesProvider notes,
    Book? book,
    Chapter chapter,
  ) {
    final isSepia = settings.isSepia;
    final isAmoled = settings.isAmoled;
    final fontSize = 18 * settings.fontScale;

    // Colors
    Color textColor;
    Color verseNumColor;
    Color chapterColor;
    
    if (isSepia) {
      textColor = AppTheme.sepiaText;
      verseNumColor = const Color(0xFFB22222); // Dark red for sepia
      chapterColor = const Color(0xFFB22222);
    } else if (isAmoled) {
      textColor = Colors.white.withOpacity(0.95);
      verseNumColor = AppTheme.primaryLight;
      chapterColor = AppTheme.primaryLight;
    } else {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      textColor = isDark ? Colors.white.withOpacity(0.9) : Colors.black87;
      verseNumColor = const Color(0xFFB22222); // Dark red
      chapterColor = const Color(0xFFB22222);
    }

    final highlights = notes.getHighlightsForChapter(
      bible.currentBookId,
      bible.currentChapter,
    );
    final verseNotes = notes.getNotesForChapter(
      bible.currentBookId,
      bible.currentChapter,
    );

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: [
        // Book name header
        Text(
          book?.kazakhName ?? '',
          style: TextStyle(
            fontSize: fontSize * 1.5,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        
        // Chapter number
        Text(
          '${bible.currentChapter} тарау',
          style: TextStyle(
            fontSize: fontSize * 1.2,
            fontWeight: FontWeight.w600,
            color: chapterColor,
          ),
        ),
        const SizedBox(height: 20),
        
        // Verses
        ...chapter.verses.map((verse) {
          final isSelected = _selectedVerses.contains(verse.number);
          final highlight = highlights[verse.number];
          final hasNote = verseNotes[verse.number] != null;

          return _buildVerse(
            verse: verse,
            isSelected: isSelected,
            highlight: highlight,
            hasNote: hasNote,
            fontSize: fontSize,
            lineHeight: settings.lineSpacing,
            textColor: textColor,
            verseNumColor: verseNumColor,
            isSepia: isSepia,
          );
        }).toList(),
        
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildVerse({
    required Verse verse,
    required bool isSelected,
    required Highlight? highlight,
    required bool hasNote,
    required double fontSize,
    required double lineHeight,
    required Color textColor,
    required Color verseNumColor,
    required bool isSepia,
  }) {
    Color? backgroundColor;
    if (isSelected) {
      backgroundColor = (isSepia ? AppTheme.sepiaText : AppTheme.primaryColor)
          .withOpacity(0.15);
    } else if (highlight != null) {
      backgroundColor = highlight.color.color.withOpacity(0.4);
    }

    return GestureDetector(
      onTap: () => _toggleVerseSelection(verse.number),
      onLongPress: () {
        if (!_isSelectionMode) {
          _toggleVerseSelection(verse.number);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: RichText(
          text: TextSpan(
            children: [
              // Verse number - bold and colored
              TextSpan(
                text: '${verse.number} ',
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.bold,
                  color: verseNumColor,
                  height: lineHeight,
                ),
              ),
              // Verse text
              TextSpan(
                text: verse.text,
                style: TextStyle(
                  fontSize: fontSize,
                  color: textColor,
                  height: lineHeight,
                  letterSpacing: 0.2,
                ),
              ),
              // Note indicator
              if (hasNote)
                WidgetSpan(
                  child: Container(
                    margin: const EdgeInsets.only(left: 4),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isSepia ? AppTheme.sepiaText : AppTheme.accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionBar(BibleProvider bible, BookmarksProvider bookmarks) {
    return Container(
      color: AppTheme.primaryColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildSelectionButton(Icons.copy, 'Көшіру', () => _copySelectedVerses(bible)),
            _buildSelectionButton(Icons.share, 'Бөлісу', () => _shareSelectedVerses(bible)),
            _buildSelectionButton(Icons.bookmark_add, 'Бетбелгі', () => _bookmarkSelectedVerses(bible, bookmarks)),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationBar(BibleProvider bible, bool isSepia, bool isAmoled) {
    Color bgColor;
    Color fgColor;
    
    if (isSepia) {
      bgColor = AppTheme.sepiaSurface;
      fgColor = AppTheme.sepiaText;
    } else if (isAmoled) {
      bgColor = AppTheme.amoledSurface;
      fgColor = AppTheme.primaryLight;
    } else {
      bgColor = Theme.of(context).cardColor;
      fgColor = Theme.of(context).iconTheme.color ?? AppTheme.primaryColor;
    }

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Previous chapter button
              TextButton.icon(
                onPressed: bible.hasPreviousChapter ? bible.previousChapter : null,
                icon: Icon(Icons.chevron_left, color: bible.hasPreviousChapter ? fgColor : Colors.grey),
                label: Text(
                  'Алдыңғы',
                  style: TextStyle(color: bible.hasPreviousChapter ? fgColor : Colors.grey),
                ),
              ),
              
              // Chapter indicator
              GestureDetector(
                onTap: _showChapterSelector,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: (isSepia ? AppTheme.sepiaText : AppTheme.primaryColor).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${bible.currentChapter} тарау',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSepia ? AppTheme.sepiaText : AppTheme.primaryColor,
                    ),
                  ),
                ),
              ),
              
              // Next chapter button
              TextButton(
                onPressed: bible.hasNextChapter ? bible.nextChapter : null,
                child: Row(
                  children: [
                    Text(
                      'Келесі',
                      style: TextStyle(color: bible.hasNextChapter ? fgColor : Colors.grey),
                    ),
                    Icon(Icons.chevron_right, color: bible.hasNextChapter ? fgColor : Colors.grey),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
