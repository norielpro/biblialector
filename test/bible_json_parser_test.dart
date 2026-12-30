import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package: biblia_lector/main.dart';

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

    test('rechaza un JSON que no contiene libros reconocibles', () {
      expect(() => BibleJsonParser.parse({'metadata': 'sin libros'}), throwsFormatException);
    });
  });
}
