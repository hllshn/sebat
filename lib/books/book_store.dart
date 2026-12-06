import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const risaleAuthor = 'Bediüzzaman Said Nursî';

/// Külliyatın ana eserleri; ilk açılışta Risale-i Nur rafına eklenir.
const risaleTitles = [
  'Sözler', 'Mektubat', "Lem'alar", 'Şuâlar', 'Mesnevî-i Nuriye', "İşârâtü'l-İ'câz", 'Barla Lâhikası',
  'Kastamonu Lâhikası', 'Emirdağ Lâhikası 1', 'Emirdağ Lâhikası 2', 'Tarihçe-i Hayat', 'Sikke-i Tasdik-i Gaybî',
  'Asâ-yı Mûsâ', 'Muhâkemât', 'Münâzarât', 'Hutbe-i Şâmiye', 'Divan-ı Harb-i Örfî',
];

class Book {
  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.risale,
    this.page = 0,
    this.total,
    this.finishedOn,
    this.startedOn,
    List<String>? pastFinishes,
    this.image,
  }) : pastFinishes = pastFinishes ?? [];

  final String id;
  String title, author;
  final bool risale;
  int page;
  int? total;

  /// Bitirilme tarihi (yyyy-aa-gg); null ise bitmedi.
  String? finishedOn;

  /// Okumaya başlama tarihi (yyyy-aa-gg); eski kayıtlarda null.
  String? startedOn;

  /// "Tekrar okumaya al" ile kapanan önceki bitirme tarihleri.
  final List<String> pastFinishes;

  /// Kullanıcının seçtiği kapak fotoğrafının yolu; null ise çizilmiş kapak.
  String? image;

  bool get finished => finishedOn != null;
  bool get reading => !finished && page > 0;
  double? get progress => total == null || total == 0 ? null : (page / total!).clamp(0.0, 1.0);

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'author': author, 'risale': risale,
        'page': page, 'total': total, 'finishedOn': finishedOn, 'startedOn': startedOn,
        'pastFinishes': pastFinishes, 'image': image,
      };

  factory Book.fromJson(Map<String, dynamic> j) => Book(
        id: j['id'] as String,
        title: j['title'] as String,
        author: j['author'] as String? ?? '',
        risale: j['risale'] == true,
        page: j['page'] as int? ?? 0,
        total: j['total'] as int?,
        finishedOn: j['finishedOn'] as String?,
        startedOn: j['startedOn'] as String?,
        pastFinishes: (j['pastFinishes'] as List?)?.cast<String>().toList(),
        image: j['image'] as String?,
      );
}

class BookStore extends ChangeNotifier {
  BookStore(this._prefs) {
    final raw = _prefs.getString('books');
    if (raw == null) {
      books = [
        for (final (i, t) in risaleTitles.indexed) Book(id: 'risale-$i', title: t, author: risaleAuthor, risale: true),
        Book(id: 'satranc', title: 'Satranç', author: 'Stefan Zweig', risale: false, page: 1),
      ];
    } else {
      books = [for (final e in jsonDecode(raw) as List) Book.fromJson(e as Map<String, dynamic>)];
    }
  }

  final SharedPreferences _prefs;
  late final List<Book> books;

  Future<void> save() async {
    await _prefs.setString('books', jsonEncode([for (final b in books) b.toJson()]));
    notifyListeners();
  }

  Future<void> add(Book b) {
    books.add(b);
    return save();
  }

  Future<void> remove(Book b) {
    books.remove(b);
    return save();
  }
}
