import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

// --- MODELOS DE DADOS ---

class Palavra {
  final String ingles;
  final String fonetica;
  final String portuguesFonetico;
  final String traducao;

  Palavra({
    required this.ingles,
    required this.fonetica,
    required this.portuguesFonetico,
    required this.traducao,
  });

  factory Palavra.fromJson(Map<String, dynamic> json) {
    return Palavra(
      ingles: json['ingles'],
      fonetica: json['fonetica'],
      portuguesFonetico: json['portugues_fonetico'],
      traducao: json['traducao'],
    );
  }
}

class Subgrupo {
  final String id;
  final String nome;
  final List<Palavra> palavras;

  Subgrupo({required this.id, required this.nome, required this.palavras});

  factory Subgrupo.fromJson(Map<String, dynamic> json) {
    var listaPalavras = json['palavras'] as List;
    List<Palavra> palavras = listaPalavras
        .map((p) => Palavra.fromJson(p))
        .toList();
    return Subgrupo(id: json['id'], nome: json['nome'], palavras: palavras);
  }
}

class Grupo {
  final String id;
  final String nome;
  final List<Subgrupo> subgrupos;

  Grupo({required this.id, required this.nome, required this.subgrupos});

  factory Grupo.fromJson(Map<String, dynamic> json) {
    var listaSubgrupos = json['subgrupos'] as List;
    List<Subgrupo> subgrupos = listaSubgrupos
        .map((s) => Subgrupo.fromJson(s))
        .toList();
    return Grupo(id: json['id'], nome: json['nome'], subgrupos: subgrupos);
  }
}

// --- FUNÇÃO QUE LÊ O JSON ---
Future<List<Grupo>> carregarDados() async {
  List<Grupo> todosGrupos = [];
  
  List<String> arquivos = [
    'assets/words_part1.json',
    'assets/words_part2.json',
    'assets/words_part3.json',
    'assets/words_part4.json',
  ];
  
  for (String arquivo in arquivos) {
    try {
      String jsonString = await rootBundle.loadString(arquivo);
      Map<String, dynamic> data = jsonDecode(jsonString);
      var listaGrupos = data['grupos'] as List;
      todosGrupos.addAll(listaGrupos.map((g) => Grupo.fromJson(g)).toList());
    } catch (e) {
      print('Erro ao carregar $arquivo: $e');
    }
  }
  
  return todosGrupos;
}