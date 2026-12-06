import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../core/clock.dart';
import '../core/format.dart';
import '../core/theme.dart';
import 'book_store.dart';

class BooksScreen extends StatelessWidget {
  const BooksScreen({super.key, required this.store});
  final BookStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: _build);

  Widget _build(BuildContext context, Widget? _) {
    final theme = Theme.of(context);
    final all = store.books;
    final reading = all.where((b) => b.reading).toList();
    final risale = all.where((b) => b.risale && !b.finished && !b.reading).toList();
    final other = all.where((b) => !b.risale && !b.finished && !b.reading).toList();
    final finished = all.where((b) => b.finished).toList()..sort((a, b) => b.finishedOn!.compareTo(a.finishedOn!));

    Widget header(String text, [String? sub]) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Text(text, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            if (sub != null) Text(sub, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        );

    Widget grid(List<Book> books, {bool risaleShelf = false}) => GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.52,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            for (final b in books) _GridBook(book: b, onTap: () => _open(context, b)),
            _AddTile(onTap: () => _open(context, null, risale: risaleShelf)),
          ],
        );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text('Kitaplığım', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          Text('${finished.length} kitap bitti · ${reading.length} kitap okunuyor',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          header('Şu an okuduklarım'),
          if (reading.isEmpty)
            Text('Bir kitaba dokunup kaldığın sayfayı gir, burada görünsün.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          for (final b in reading) _ReadingCard(book: b, onTap: () => _open(context, b)),
          header('Risale-i Nur Külliyatı', '${all.where((b) => b.risale && b.finished).length}/${all.where((b) => b.risale).length} bitti'),
          grid(risale, risaleShelf: true),
          header('Diğer kitaplar'),
          grid(other),
          header('Bitirdiklerim', '${finished.length}'),
          if (finished.isEmpty)
            Text('Bitirdiğin kitaplar burada birikecek.', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          if (finished.isNotEmpty) ...[
            _FinishedStats(finished: finished),
            const SizedBox(height: 12),
            for (final (i, b) in finished.indexed)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                onTap: () => _open(context, b),
                leading: SizedBox(width: 40, child: BookCover(book: b, width: 40)),
                title: Text('${finished.length - i}. ${b.title}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text([
                  b.risale ? 'Risale-i Nur' : b.author,
                  if (b.total != null) '${b.total} sayfa',
                ].where((e) => e.isNotEmpty).join(' · ')),
                trailing: Text(fullDate(DateTime.parse(b.finishedOn!)).split(', ').last,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              ),
          ],
        ],
      ),
    );
  }

  void _open(BuildContext context, Book? book, {bool risale = false}) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _BookSheet(store: store, book: book, risale: risale),
      );
}

/// Bitirilen kitapların sayıları: toplam, bu yıl, Risale, diğer, sayfa.
class _FinishedStats extends StatelessWidget {
  const _FinishedStats({required this.finished});
  final List<Book> finished;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final year = nowTr().year;
    final pages = finished.fold<int>(0, (s, b) => s + (b.total ?? b.page));
    Widget tile(String value, String label) => Expanded(
          child: Column(children: [
            Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: theme.colorScheme.onSecondaryContainer)),
            Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        );
    return Card(
      elevation: 0,
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Row(children: [
          tile('${finished.length}', 'toplam'),
          tile('${finished.where((b) => b.finishedOn!.startsWith('$year')).length}', '$year yılında'),
          tile('${finished.where((b) => b.risale).length}', 'Risale'),
          tile('${finished.where((b) => !b.risale).length}', 'diğer'),
          tile('$pages', 'sayfa'),
        ]),
      ),
    );
  }
}

/// Kullanıcı fotoğraf seçtiyse o, yoksa çizilmiş kapak.
class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.book, this.width = 100});
  final Book book;
  final double width;

  static const _risaleColors = [
    Color(0xFF14532D), Color(0xFF7F1D1D), Color(0xFF1E3A8A), Color(0xFF064E3B), Color(0xFF4C1D95),
    Color(0xFF78350F), Color(0xFF134E4A), Color(0xFF3F3F46),
  ];
  static const _otherColors = [Color(0xFF0F766E), Color(0xFF9A3412), Color(0xFF1D4ED8), Color(0xFF6D28D9), Color(0xFFBE123C)];
  static const _gold = Color(0xFFE7C873);

  @override
  Widget build(BuildContext context) {
    final h = width * 1.5;
    final img = book.image;
    Widget child;
    if (img != null && File(img).existsSync()) {
      child = Image.file(File(img), fit: BoxFit.cover, width: width, height: h);
    } else {
      final palette = book.risale ? _risaleColors : _otherColors;
      final base = palette[book.title.hashCode.abs() % palette.length];
      final fg = book.risale ? _gold : Colors.white;
      child = Container(
        width: width,
        height: h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(base, Colors.white, 0.12)!, base, Color.lerp(base, Colors.black, 0.35)!],
          ),
        ),
        padding: EdgeInsets.all(width * 0.07),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: fg.withValues(alpha: 0.8), width: book.risale ? 1.5 : 0)),
          padding: EdgeInsets.all(width * 0.06),
          child: Column(
            children: [
              Icon(book.risale ? Icons.auto_awesome : Icons.menu_book, color: fg, size: width * 0.18),
              const Spacer(),
              Text(book.title,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: fg, fontWeight: FontWeight.w800, fontSize: width * 0.13, height: 1.15)),
              const Spacer(),
              Text(book.risale ? 'RİSALE-İ NUR' : book.author.toUpperCase(),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: width * 0.07, letterSpacing: 0.8)),
            ],
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(2, 4))],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(6), child: child),
    );
  }
}

class _GridBook extends StatelessWidget {
  const _GridBook({required this.book, required this.onTap});
  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: LayoutBuilder(
          builder: (context, c) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(children: [
                BookCover(book: book, width: c.maxWidth),
                if (book.finished)
                  const Positioned(
                    right: 4,
                    top: 4,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: kGood,
                      child: Icon(Icons.check, size: 16, color: Colors.white, semanticLabel: 'Bitti'),
                    ),
                  ),
              ]),
              const SizedBox(height: 6),
              Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) => Align(
        alignment: Alignment.topCenter,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: c.maxWidth,
            height: c.maxWidth * 1.5,
            decoration: BoxDecoration(
              border: Border.all(color: s.outline, width: 1.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.add, size: 32, color: s.primary),
              Text('Kitap ekle', style: TextStyle(color: s.primary, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard({required this.book, required this.onTap});
  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = book.progress;
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHigh,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            BookCover(book: book, width: 64),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(book.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                Text(book.author, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 10),
                Text(book.total == null ? 'Sayfa ${book.page}' : 'Sayfa ${book.page} / ${book.total}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                if (p != null) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: p, minHeight: 8),
                  ),
                  const SizedBox(height: 4),
                  Text('%${(p * 100).round()} · ${book.total! - book.page} sayfa kaldı',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Kitap ekleme ve düzenleme: kaldığın sayfa, toplam sayfa, kapak, bitti işareti.
class _BookSheet extends StatefulWidget {
  const _BookSheet({required this.store, required this.book, required this.risale});
  final BookStore store;
  final Book? book;
  final bool risale;

  @override
  State<_BookSheet> createState() => _BookSheetState();
}

class _BookSheetState extends State<_BookSheet> {
  late final _title = TextEditingController(text: widget.book?.title);
  late final _author = TextEditingController(text: widget.book?.author ?? (widget.risale ? risaleAuthor : ''));
  late final _page = TextEditingController(text: widget.book == null || widget.book!.page == 0 ? '' : '${widget.book!.page}');
  late final _total = TextEditingController(text: widget.book?.total?.toString());
  late bool _risale = widget.book?.risale ?? widget.risale;
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _author, _page, _total]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Doğrulayıp kitabı günceller ya da ekler; hata varsa false.
  Future<bool> _save({bool? finish}) async {
    final title = _title.text.trim();
    final page = _page.text.trim().isEmpty ? 0 : int.tryParse(_page.text.trim());
    final total = _total.text.trim().isEmpty ? null : int.tryParse(_total.text.trim());
    if (title.isEmpty) return _fail('Kitap adını yaz');
    if (page == null || page < 0) return _fail('Sayfa sayı olmalı');
    if (_total.text.trim().isNotEmpty && (total == null || total <= 0)) return _fail('Toplam sayfa sayı olmalı');
    if (total != null && page > total) return _fail('Kaldığın sayfa toplamdan büyük olamaz');
    final oldPage = widget.book?.page ?? 0;
    final b = widget.book ??
        Book(id: 'b${DateTime.now().microsecondsSinceEpoch}', title: title, author: '', risale: _risale);
    b
      ..title = title
      ..author = _author.text.trim()
      ..page = page
      ..total = total;
    final today = dateKey(nowTr());
    if (page > 0 || finish == true) b.startedOn ??= today;
    if (finish == true) {
      b.finishedOn = today;
      if (b.total != null) b.page = b.total!;
    } else if (finish == false && b.finishedOn != null) {
      b.pastFinishes.add(b.finishedOn!);
      b.finishedOn = null;
      b.startedOn = today;
    }
    // İlk kayıtta eski sayfa da taban olarak girer ki hız hesaplanabilsin.
    if (b.page != oldPage || (b.log.isEmpty && b.page > 0)) b.log[today] = b.page;
    if (widget.book == null) {
      await widget.store.add(b);
    } else {
      await widget.store.save();
    }
    return true;
  }

  Future<void> _setDate(void Function() apply) async {
    apply();
    await widget.store.save();
    if (mounted) setState(() {});
  }

  bool _fail(String msg) {
    setState(() => _error = msg);
    return false;
  }

  Future<void> _pickCover() async {
    final book = widget.book;
    if (book == null) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 85);
    if (x == null) return;
    // Seçicinin geçici dosyası silinebilir; uygulama klasörüne kopyala.
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/covers');
    await dir.create(recursive: true);
    final dest = '${dir.path}/${book.id}-${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(x.path).copy(dest);
    final old = book.image;
    book.image = dest;
    await widget.store.save();
    if (old != null) File(old).delete().ignore();
    if (mounted) setState(() {});
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${widget.book!.title} silinsin mi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.remove(widget.book!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    final theme = Theme.of(context);
    final pace = b?.pagesPerDay(todayTr());
    final eta = b?.eta(todayTr());
    Future<void> done({bool? finish}) async {
      if (await _save(finish: finish) && context.mounted) Navigator.pop(context);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (b != null)
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                BookCover(book: b, width: 80),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (b.startedOn != null)
                      _DateLine('Başladın', b.startedOn!, onPick: (k) => _setDate(() => b.startedOn = k)),
                    if (b.finished) ...[
                      _DateLine('Bitirdin', b.finishedOn!,
                          color: kGood, onPick: (k) => _setDate(() => b.finishedOn = k)),
                      if (b.startedOn != null && b.startedOn!.compareTo(b.finishedOn!) <= 0)
                        Text('${DateTime.parse(b.finishedOn!).difference(DateTime.parse(b.startedOn!)).inDays + 1} günde bitti',
                            style: theme.textTheme.bodySmall),
                    ],
                    if (pace != null)
                      Text(
                        'Günde ~${pace < 10 ? numText((pace * 10).round() / 10) : pace.round()} sayfa'
                        '${eta == null ? '' : ' · tahmini bitiş ${fullDate(eta).split(', ').last}'}',
                        style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    for (final p in b.pastFinishes)
                      Text('Önceden bitirdin · ${fullDate(DateTime.parse(p))}', style: theme.textTheme.bodySmall),
                    TextButton.icon(
                      onPressed: _pickCover,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(b.image == null ? 'Kapak fotoğrafı ekle' : 'Kapağı değiştir'),
                    ),
                  ]),
                ),
              ])
            else
              Text('Kitap ekle', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(controller: _title, decoration: const InputDecoration(labelText: 'Kitap adı', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _author, decoration: const InputDecoration(labelText: 'Yazar', border: OutlineInputBorder())),
            if (b == null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Risale-i Nur rafına koy'),
                value: _risale,
                onChanged: (v) => setState(() {
                  _risale = v;
                  if (v && _author.text.isEmpty) _author.text = risaleAuthor;
                }),
              ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('pageField'),
                  controller: _page,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  decoration: const InputDecoration(labelText: 'Kaldığım sayfa', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _total,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 22),
                  decoration: const InputDecoration(labelText: 'Toplam sayfa', border: OutlineInputBorder()),
                ),
              ),
            ]),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => done(),
              child: const Text('Kaydet'),
            ),
            if (b != null) ...[
              const SizedBox(height: 8),
              b.finished
                  ? OutlinedButton.icon(
                      onPressed: () => done(finish: false),
                      icon: const Icon(Icons.replay),
                      label: const Text('Tekrar okumaya al'),
                    )
                  : FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      onPressed: () => done(finish: true),
                      icon: const Icon(Icons.emoji_events_outlined),
                      label: const Text('Bitti olarak işaretle'),
                    ),
              TextButton.icon(
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Sil'),
                style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Başladın · Cuma, 4 Aralık 2026 ✎"; dokununca tarih seçilir (geçmişe dönük kayıt için).
class _DateLine extends StatelessWidget {
  const _DateLine(this.label, this.dateKeyText, {required this.onPick, this.color});
  final String label, dateKeyText;
  final ValueChanged<String> onPick;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final d = DateTime.parse(dateKeyText);
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: d,
          firstDate: DateTime(2000),
          lastDate: todayTr(),
          helpText: '$label tarihi',
        );
        if (picked != null) onPick(dateKey(picked));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: Text('$label · ${fullDate(d)}', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 4),
          Icon(Icons.edit_calendar_outlined, size: 16, color: color),
        ]),
      ),
    );
  }
}
