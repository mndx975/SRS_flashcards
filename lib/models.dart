class Deck {
  final String id;
  String name;
  final List<Flashcard> cards;

  Deck({required this.id, required this.name, List<Flashcard>? cards})
      : cards = cards ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cards': cards.map((c) => c.toJson()).toList(),
      };

  factory Deck.fromJson(Map<String, dynamic> json) => Deck(
        id: json['id'] as String,
        name: json['name'] as String,
        cards: (json['cards'] as List<dynamic>? ?? [])
            .map((e) => Flashcard.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Flashcard {
  final String id;
  String front;
  String back;

  Flashcard({required this.id, required this.front, required this.back});

  Map<String, dynamic> toJson() => {
        'id': id,
        'front': front,
        'back': back,
      };

  factory Flashcard.fromJson(Map<String, dynamic> json) => Flashcard(
        id: json['id'] as String,
        front: json['front'] as String,
        back: json['back'] as String,
      );
}