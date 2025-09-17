import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const FlashcardApp());
}

class Flashcard {
  String question;
  String answer;
  String? imagePath;
  bool learned;
  String category;

  Flashcard({
    required this.question,
    required this.answer,
    this.imagePath,
    this.learned = false,
    required this.category,
  });

  Map<String, dynamic> toJson() => {
    'question': question,
    'answer': answer,
    'imagePath': imagePath,
    'learned': learned,
    'category': category,
  };

  static Flashcard fromJson(Map<String, dynamic> json) => Flashcard(
    question: json['question'],
    answer: json['answer'],
    imagePath: json['imagePath'],
    learned: json['learned'],
    category: json['category'],
  );
}

class FlashcardApp extends StatefulWidget {
  const FlashcardApp({super.key});

  @override
  State<FlashcardApp> createState() => _FlashcardAppState();
}

class _FlashcardAppState extends State<FlashcardApp> {
  ThemeMode themeMode = ThemeMode.light;

  void toggleTheme() {
    setState(() {
      themeMode = themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flashcards',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        primarySwatch: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
      themeMode: themeMode,
      home: FlashcardHome(toggleTheme: toggleTheme, themeMode: themeMode),
    );
  }
}

class FlashcardHome extends StatefulWidget {
  final VoidCallback toggleTheme;
  final ThemeMode themeMode;
  const FlashcardHome({
    super.key,
    required this.toggleTheme,
    required this.themeMode,
  });

  @override
  State<FlashcardHome> createState() => _FlashcardHomeState();
}

class _FlashcardHomeState extends State<FlashcardHome> {
  List<Flashcard> flashcards = [];
  List<String> categories = [];
  String? selectedCategory;
  int currentIndex = 0;
  bool showAnswer = false;

  @override
  void initState() {
    super.initState();
    loadFlashcards();
  }

  Future<void> loadFlashcards() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('flashcards') ?? [];
    final loaded = data.map((e) => Flashcard.fromJson(json.decode(e))).toList();
    setState(() {
      flashcards = loaded;
      categories = flashcards.map((f) => f.category).toSet().toList();
      if (categories.isNotEmpty) {
        selectedCategory = categories.first;
      }
    });
  }

  Future<void> saveFlashcards() async {
    final prefs = await SharedPreferences.getInstance();
    final data = flashcards.map((f) => json.encode(f.toJson())).toList();
    await prefs.setStringList('flashcards', data);
  }

  void addFlashcard(
    String question,
    String answer,
    String category, [
    String? imagePath,
  ]) {
    setState(() {
      flashcards.add(
        Flashcard(
          question: question,
          answer: answer,
          category: category,
          imagePath: imagePath,
        ),
      );
      if (!categories.contains(category)) {
        categories.add(category);
      }
      selectedCategory ??= category;
    });
    saveFlashcards();
  }

  List<Flashcard> get filteredCards {
    final cards = flashcards
        .where((f) => f.category == selectedCategory)
        .toList();
    return cards.where((c) => !c.learned).toList();
  }

  void toggleCard() {
    setState(() {
      showAnswer = !showAnswer;
    });
  }

  void deleteFlashcard(Flashcard card) {
    setState(() {
      flashcards.remove(card);
      if (currentIndex >= filteredCards.length - 1) {
        currentIndex = 0;
      }
    });
    saveFlashcards();
  }

  void markAsDone(Flashcard card) {
    setState(() {
      card.learned = true;
      if (currentIndex >= filteredCards.length - 1) {
        currentIndex = 0;
      }
    });
    saveFlashcards();
  }

  Future<void> showAddDialog() async {
    final qController = TextEditingController();
    final aController = TextEditingController();
    final cController = TextEditingController();
    String? imagePath;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Flashcard"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: qController,
                decoration: const InputDecoration(labelText: "Question"),
              ),
              TextField(
                controller: aController,
                decoration: const InputDecoration(labelText: "Answer"),
              ),
              TextField(
                controller: cController,
                decoration: const InputDecoration(labelText: "Category"),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.image),
                label: const Text("Pick Image"),
                onPressed: () async {
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                  );
                  if (picked != null) {
                    setState(() {
                      imagePath = picked.path;
                    });
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (qController.text.isNotEmpty &&
                  aController.text.isNotEmpty &&
                  cController.text.isNotEmpty) {
                addFlashcard(
                  qController.text,
                  aController.text,
                  cController.text,
                  imagePath,
                );
                Navigator.pop(context);
              }
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cards = filteredCards;
    final hasCards = cards.isNotEmpty;

    if (currentIndex >= cards.length) {
      currentIndex = 0;
    }

    final currentCard = hasCards ? cards[currentIndex] : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Flashcards"),
        actions: [
          IconButton(
            icon: Icon(
              widget.themeMode == ThemeMode.light
                  ? Icons.dark_mode
                  : Icons.light_mode,
            ),
            onPressed: widget.toggleTheme,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple, Colors.purpleAccent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            if (categories.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: DropdownButton<String>(
                  dropdownColor: Colors.white,
                  value: selectedCategory,
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCategory = value;
                      currentIndex = 0;
                    });
                  },
                ),
              ),
            Expanded(
              child: Center(
                child: hasCards
                    ? buildFlashcard(currentCard!, cards.length)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.style, size: 80, color: Colors.white70),
                          SizedBox(height: 16),
                          Text(
                            "No flashcards available",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget buildFlashcard(Flashcard card, int totalCards) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Card ${currentIndex + 1} of $totalCards",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: toggleCard,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Card(
              key: ValueKey<bool>(showAnswer),
              color: Colors.white,
              elevation: 8,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (card.imagePath != null)
                      Image.file(File(card.imagePath!), height: 120),
                    const SizedBox(height: 12),
                    Text(
                      showAnswer ? card.answer : card.question,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => deleteFlashcard(card),
                          icon: const Icon(Icons.delete),
                          label: const Text("Delete"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => markAsDone(card),
                          icon: const Icon(Icons.check),
                          label: const Text("Mark as Done"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
