import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:biblia_lector/main.dart';

void main() {
  group('BibleJsonParser', () {
    test('lee libros, capítulos y versículos desde el formato books', () {
      final data = jsonDecode('''
      {
        "books": [
          {
            "name": "Génesis",
            "chapters": [
              {
                "verses": [
                  {"number": 1, "text": "En el principio creó Dios."},
                  {"number": 2, "text": "Y la tierra estaba desordenada."}
                ]
              }
            ]
          }
        ]
      }
      ''');

      final books = BibleJsonParser.parse(data);
      expect(books, hasLength(1));
      expect(books.first.name, 'Génesis');
      expect(books.first.chapters.first.verses, hasLength(2));
      expect(books.first.chapters.first.verses.first.text, 'En el principio creó Dios.');
    });

    test('lee el formato plano NTV con 4 campos', () {
      final books = BibleJsonParser.parse([
        {'Book': 1, 'Chapter': 1, 'Scripture': 'En el principio.', 'Verse': 1},
        {'Book': 1, 'Chapter': 1, 'Scripture': 'La tierra estaba vacía.', 'Verse': 2},
        {'Book': 1, 'Chapter': 2, 'Scripture': 'Así quedó terminada.', 'Verse': 1},
        {'Book': 2, 'Chapter': 1, 'Scripture': 'Estos son los nombres.', 'Verse': 1},
      ]);
      expect(books, hasLength(2));
      expect(books.first.name, 'Génesis');
      expect(books.first.chapters, hasLength(2));
      expect(books.first.chapters.first.verses, hasLength(2));
      expect(books.last.name, 'Éxodo');
    });

    test('rechaza un JSON que no contiene libros reconocibles', () {
      expect(() => BibleJsonParser.parse({'metadata': 'sin libros'}), throwsFormatException);
    });
  });
}
