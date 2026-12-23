import 'package:flutter/material.dart';

import 'models.dart';
import 'storage.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Карточки SRS',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const DeckListScreen(),
    );
  }
}

class DeckListScreen extends StatefulWidget {
  const DeckListScreen({super.key});

  @override
  State<DeckListScreen> createState() => _DeckListScreenState();
}

class _DeckListScreenState extends State<DeckListScreen> {
  List<Deck> _decks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await Storage.loadDecks();
    if (!mounted) return;
    setState(() {
      _decks = loaded;
      _loading = false;
    });
  }

  Future<void> _persist() async {
    try {
      await Storage.saveDecks(_decks);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить: $e')),
      );
    }
  }

  Future<void> _createDeck() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новая колода'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Название колоды'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Создать'),
          ),
        ],
      ),
    );

    
    if (name == null || name.isEmpty) return;

    setState(() {
      _decks.add(Deck(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
      ));
    });
    await _persist();
  }

  Future<void> _deleteDeck(Deck deck) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить колоду?'),
        content: Text('Колода "${deck.name}" будет удалена со всеми карточками.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _decks.remove(deck));
    await _persist();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Мои колоды')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _decks.isEmpty
              ? const Center(child: Text('Нет колод. Создайте первую!'))
              : ListView.builder(
                  itemCount: _decks.length,
                  itemBuilder: (ctx, index) {
                    final deck = _decks[index];
                    return ListTile(
                      title: Text(deck.name),
                      subtitle: Text('${deck.cards.length} карточек'),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CardListScreen(
                              deck: deck,
                              onChanged: _persist, 
                            ),
                          ),
                        );
                        setState(() {});
                      },
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteDeck(deck),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createDeck,
        child: const Icon(Icons.add),
      ),
    );
  }
}


class CardListScreen extends StatefulWidget {
  final Deck deck;
  final Future<void> Function() onChanged; 

  const CardListScreen({
    super.key,
    required this.deck,
    required this.onChanged,
  });

  @override
  State<CardListScreen> createState() => _CardListScreenState();
}

class _CardListScreenState extends State<CardListScreen> {
    Future<void> _addCard() async {
    final frontController = TextEditingController();
    final backController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новая карточка'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: frontController,
              decoration: const InputDecoration(labelText: 'Вопрос (лицевая сторона)'),
            ),
            TextField(
              controller: backController,
              decoration: const InputDecoration(labelText: 'Ответ (обратная сторона)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Добавить')),
        ],
      ),
    );
    final front = frontController.text.trim();
    final back = backController.text.trim();
    

    if (result != true || front.isEmpty || back.isEmpty) return;

    setState(() {
      widget.deck.cards.add(Flashcard(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        front: front,
        back: back,
      ));
    });
    await widget.onChanged();
  }

  Future<void> _deleteCard(Flashcard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить карточку?'),
        content: Text('Карточка "${card.front}" будет удалена.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => widget.deck.cards.remove(card));
    await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.deck.name)),
      body: widget.deck.cards.isEmpty
          ? const Center(child: Text('Нет карточек. Добавьте первую!'))
          : ListView.builder(
              itemCount: widget.deck.cards.length,
              itemBuilder: (ctx, index) {
                final card = widget.deck.cards[index];
                return ListTile(
                  title: Text(card.front),
                  subtitle: Text(card.back),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteCard(card),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addCard,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Начать повторение'),
            onPressed: widget.deck.cards.isEmpty
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReviewSessionScreen(deck: widget.deck),
                      ),
                    );
                  },
          ),
        ),
      ),
    );
  }
}

class ReviewSessionScreen extends StatefulWidget {
  final Deck deck;

  const ReviewSessionScreen({super.key, required this.deck});

  @override
  State<ReviewSessionScreen> createState() => _ReviewSessionScreenState();
}

class _ReviewSessionScreenState extends State<ReviewSessionScreen> {
  late List<Flashcard> _queue;
  int _currentIndex = 0;
  bool _showAnswer = false;

  @override
  void initState() {
    super.initState();
    _queue = List.from(widget.deck.cards);
  }

  final Set<String> _easyOnceCards = {};

  void _rateCard(String rating) {
    final currentCard = _queue[_currentIndex];
    _queue.removeAt(_currentIndex);

    if (rating == 'again') {
      _easyOnceCards.remove(currentCard.id);
      
      int insertIndex = _currentIndex + 1;
      if (insertIndex > _queue.length) insertIndex = _queue.length;
      _queue.insert(insertIndex, currentCard);
      
    } else if (rating == 'hard') {
      _easyOnceCards.remove(currentCard.id);
      
      int insertIndex = _currentIndex + 3;
      if (insertIndex > _queue.length) insertIndex = _queue.length;
      _queue.insert(insertIndex, currentCard);
      
    } else if (rating == 'good') {
      _easyOnceCards.remove(currentCard.id);
      
      int insertIndex = _currentIndex + 5;
      if (insertIndex > _queue.length) insertIndex = _queue.length;
      _queue.insert(insertIndex, currentCard);
      
    } else if (rating == 'easy') {
      if (_easyOnceCards.contains(currentCard.id)) {
        _easyOnceCards.remove(currentCard.id);
      } else {
        _easyOnceCards.add(currentCard.id);
        
        int insertIndex = _currentIndex + 10;
        if (insertIndex > _queue.length) insertIndex = _queue.length;
        _queue.insert(insertIndex, currentCard);
      }
    }

    if (_queue.isEmpty) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Сессия завершена'),
          content: const Text('Вы прошли все карточки в этой сессии.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    if (_currentIndex >= _queue.length) _currentIndex = 0;

    setState(() {
      _showAnswer = false;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    if (_queue.isEmpty) {
      return const Scaffold(body: Center(child: Text('Сессия завершена')));
    }

    final card = _queue[_currentIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text('Повторение (${_queue.length} осталось)'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Expanded(
                child: Card(
                  elevation: 4,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            card.front,
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                          if (_showAnswer) ...[
                            const Divider(height: 48),
                            Text(
                              card.back,
                              style: const TextStyle(fontSize: 24),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (!_showAnswer)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _showAnswer = true;
                      });
                    },
                    child: const Text('Показать ответ', style: TextStyle(fontSize: 18)),
                  ),
                )
              else
                Column(
                  children: [
                    const Text('Оцените, насколько легко вспомнили:'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _buildRatingButton('Снова', Colors.red, 'again')),
                        const SizedBox(width: 4),
                        Expanded(child: _buildRatingButton('Трудно', Colors.orange, 'hard')),
                        const SizedBox(width: 4),
                        Expanded(child: _buildRatingButton('Хорошо', Colors.blue, 'good')),
                        const SizedBox(width: 4),
                        Expanded(child: _buildRatingButton('Легко', Colors.green, 'easy')),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRatingButton(String label, Color color, String rating) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12), 
        minimumSize: const Size(0, 44), 
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold), 
      ),
      onPressed: () => _rateCard(rating),
      child: FittedBox( 
        fit: BoxFit.scaleDown,
        child: Text(label),
      ),
    );
  }
}