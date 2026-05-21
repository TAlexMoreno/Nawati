import 'package:flutter/material.dart';
import 'package:nawati/core/utils/sentence_transformer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();

    final sentenceTransformer = SentenceTransformer();
    sentenceTransformer.initialize().then((_) {
      final embed1 = sentenceTransformer.getEmbeddings(
        "Zaverich 750 ml, 3/4, tres cuartos de litro",
      );
      final embed2 = sentenceTransformer.getEmbeddings("Zaverich 1 L");
      final embed3 = sentenceTransformer.getEmbeddings("Zaverich tres cuartos");
      Future.wait([embed1, embed2, embed3]).then((embeddings) {
        print(
          "1 con 2: ${SentenceTransformer.cosineSimilarity(embeddings[0], embeddings[1])}",
        );
        print(
          "1 con 3: ${SentenceTransformer.cosineSimilarity(embeddings[0], embeddings[2])}",
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Placeholder();
  }
}
