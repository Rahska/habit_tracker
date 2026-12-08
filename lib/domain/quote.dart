/// Мотивационная цитата (приходит из REST API, хранится в базе).
class Quote {
  const Quote({required this.id, required this.text, required this.author});

  final int id;
  final String text;
  final String author;

  @override
  bool operator ==(Object other) =>
      other is Quote &&
      other.id == id &&
      other.text == text &&
      other.author == author;

  @override
  int get hashCode => Object.hash(id, text, author);
}
