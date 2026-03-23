import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/usuario.dart';
import '../models/aula.dart';
import '../models/registro_ponto.dart';
import '../models/falta.dart';
import '../models/observacao.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;
  }

  Future<void> _sincronizarComCloud() async {
    try {
      await _syncUsuarios();
      await _syncAulas();
      await _syncTarefas();
      await _syncFaltas();
      await _syncRegistrosPonto();
      await _syncObservacoes();
    } catch (e) {
      debugPrint('Erro ao sincronizar com cloud: $e');
    }
  }

  Future<void> _syncUsuarios() async {
    try {
      final snapshot = await _db.collection('usuarios').get();
      final prefs = await SharedPreferences.getInstance();
      final usuariosData = snapshot.docs.map((doc) => doc.data()).toList();
      await prefs.setString('usuarios', jsonEncode(usuariosData));
    } catch (e) {
      debugPrint('Erro sync usuarios: $e');
    }
  }

  Future<void> _syncAulas() async {
    try {
      final snapshot = await _db.collection('aulas').get();
      final prefs = await SharedPreferences.getInstance();
      final aulasData = snapshot.docs.map((doc) => doc.data()).toList();
      await prefs.setString('aulas', jsonEncode(aulasData));
    } catch (e) {
      debugPrint('Erro sync aulas: $e');
    }
  }

  Future<void> _syncTarefas() async {
    try {
      final snapshot = await _db.collection('tarefas').get();
      final prefs = await SharedPreferences.getInstance();
      final tarefasData = snapshot.docs.map((doc) => doc.data()).toList();
      await prefs.setString('tarefas', jsonEncode(tarefasData));
    } catch (e) {
      debugPrint('Erro sync tarefas: $e');
    }
  }

  Future<void> _syncFaltas() async {
    try {
      final snapshot = await _db.collection('faltas').get();
      final prefs = await SharedPreferences.getInstance();
      final faltasData = snapshot.docs.map((doc) => doc.data()).toList();
      await prefs.setString('faltas', jsonEncode(faltasData));
    } catch (e) {
      debugPrint('Erro sync faltas: $e');
    }
  }

  Future<void> _syncRegistrosPonto() async {
    try {
      final snapshot = await _db.collection('registrosPonto').get();
      final prefs = await SharedPreferences.getInstance();
      final registrosData = snapshot.docs.map((doc) => doc.data()).toList();
      await prefs.setString('registrosPonto', jsonEncode(registrosData));
    } catch (e) {
      debugPrint('Erro sync registros ponto: $e');
    }
  }

  Future<void> _syncObservacoes() async {
    try {
      final snapshot = await _db.collection('observacoes').get();
      final prefs = await SharedPreferences.getInstance();
      final obsData = snapshot.docs.map((doc) => doc.data()).toList();
      await prefs.setString('observacoes', jsonEncode(obsData));
    } catch (e) {
      debugPrint('Erro sync observacoes: $e');
    }
  }

  Future<Usuario?> login(String codigo, String senha) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final usuariosJson = prefs.getString('usuarios');
    
    if (usuariosJson != null && usuariosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(usuariosJson);
      for (final u in lista) {
        if (u['codigo'] == codigo && u['senha'] == senha) {
          return Usuario.fromMap(u);
        }
      }
    }
    return null;
  }

  Future<Usuario> cadastrarUsuario({
    required String nome,
    required String email,
    required String senha,
    required String matricula,
    required TipoUsuario tipo,
    Map<String, dynamic>? dadosEspecificos,
  }) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final usuariosJson = prefs.getString('usuarios');
    List<dynamic> usuarios = [];
    if (usuariosJson != null && usuariosJson.isNotEmpty) {
      usuarios = jsonDecode(usuariosJson);
    }

    final id = usuarios.length + 1;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 9000 + 1000).toString();
    final codigo = 'COD-$random';

    final novoUsuario = {
      'id': id,
      'nome': nome,
      'email': email,
      'matricula': matricula,
      'codigo': codigo,
      'senha': senha,
      'tipo': tipo.index,
      'criadoEm': DateTime.now().toIso8601String(),
      if (dadosEspecificos != null) ...dadosEspecificos,
    };

    usuarios.add(novoUsuario);
    await prefs.setString('usuarios', jsonEncode(usuarios));
    await _db.collection('usuarios').add(novoUsuario);

    return Usuario.fromMap(novoUsuario);
  }

  Future<List<Usuario>> getAlunos() async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final usuariosJson = prefs.getString('usuarios');
    
    if (usuariosJson != null && usuariosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(usuariosJson);
      return lista
          .where((u) => u['tipo'] == TipoUsuario.aluno.index)
          .map((u) => Usuario.fromMap(u))
          .toList();
    }
    return [];
  }

  Future<List<Usuario>> getProfessores() async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final usuariosJson = prefs.getString('usuarios');
    
    if (usuariosJson != null && usuariosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(usuariosJson);
      return lista
          .where((u) => u['tipo'] == TipoUsuario.professor.index)
          .map((u) => Usuario.fromMap(u))
          .toList();
    }
    return [];
  }

  Future<void> cadastrarAula(Aula aula) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final aulasJson = prefs.getString('aulas');
    List<dynamic> aulas = [];
    if (aulasJson != null && aulasJson.isNotEmpty) {
      aulas = jsonDecode(aulasJson);
    }

    final id = aulas.length + 1;
    final novaAula = {
      'id': id,
      'professorId': aula.professorId,
      'disciplina': aula.disciplina,
      'turma': aula.turma,
      'diaSemana': aula.diaSemana,
      'horarioInicio': aula.horarioInicio,
      'horarioFim': aula.horarioFim,
      'livroMaterial': aula.livroMaterial,
      'sala': aula.sala,
      'criadoEm': DateTime.now().toIso8601String(),
    };

    aulas.add(novaAula);
    await prefs.setString('aulas', jsonEncode(aulas));
    await _db.collection('aulas').add(novaAula);
  }

  Future<List<Aula>> getAulasDoProfessor(int professorId) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final aulasJson = prefs.getString('aulas');
    
    if (aulasJson != null && aulasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(aulasJson);
      return lista
          .where((a) => a['professorId'] == professorId)
          .map((a) => Aula.fromMap(a))
          .toList();
    }
    return [];
  }

  Future<List<Aula>> getAulasDaTurma(String turma) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final aulasJson = prefs.getString('aulas');
    
    if (aulasJson != null && aulasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(aulasJson);
      return lista
          .where((a) => a['turma'].toString().trim().toLowerCase() == turma.trim().toLowerCase())
          .map((a) => Aula.fromMap(a))
          .toList();
    }
    return [];
  }

  Future<void> cadastrarTarefa(Tarefa tarefa) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final tarefasJson = prefs.getString('tarefas');
    List<dynamic> tarefas = [];
    if (tarefasJson != null && tarefasJson.isNotEmpty) {
      tarefas = jsonDecode(tarefasJson);
    }

    final id = tarefas.length + 1;
    final novaTarefa = {
      'id': id,
      'professorId': tarefa.professorId,
      'disciplina': tarefa.disciplina,
      'turma': tarefa.turma,
      'descricao': tarefa.descricao,
      'dataPublicacao': DateTime.now().toIso8601String(),
      'dataEntrega': tarefa.dataEntrega?.toIso8601String(),
    };

    tarefas.add(novaTarefa);
    await prefs.setString('tarefas', jsonEncode(tarefas));
    await _db.collection('tarefas').add(novaTarefa);
  }

  Future<List<Tarefa>> getTarefasDaTurma(String turma) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final tarefasJson = prefs.getString('tarefas');
    
    if (tarefasJson != null && tarefasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(tarefasJson);
      return lista
          .where((t) => t['turma'].toString().trim().toLowerCase() == turma.trim().toLowerCase())
          .map((t) => Tarefa.fromMap(t))
          .toList();
    }
    return [];
  }

  Future<List<String>> getTurmas() async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final aulasJson = prefs.getString('aulas');
    
    if (aulasJson != null && aulasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(aulasJson);
      final turmas = lista.map((a) => a['turma'].toString()).toSet().toList();
      return turmas;
    }
    return [];
  }

  Future<void> registrarFalta(int alunoId, int aulaId, DateTime data) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final faltasJson = prefs.getString('faltas');
    List<dynamic> faltas = [];
    if (faltasJson != null && faltasJson.isNotEmpty) {
      faltas = jsonDecode(faltasJson);
    }

    final id = faltas.length + 1;
    final novaFalta = {
      'id': id,
      'alunoId': alunoId,
      'aulaId': aulaId,
      'data': data.toIso8601String(),
      'justificada': false,
      'observacao': '',
    };

    faltas.add(novaFalta);
    await prefs.setString('faltas', jsonEncode(faltas));
    await _db.collection('faltas').add(novaFalta);
  }

  Future<List<Falta>> getFaltasDoAluno(int alunoId) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final faltasJson = prefs.getString('faltas');
    
    if (faltasJson != null && faltasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(faltasJson);
      return lista
          .where((f) => f['alunoId'] == alunoId)
          .map((f) => Falta.fromMap(f))
          .toList();
    }
    return [];
  }

  Future<void> registrarPonto(int usuarioId, bool isEntrada) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final registrosJson = prefs.getString('registrosPonto');
    List<dynamic> registros = [];
    if (registrosJson != null && registrosJson.isNotEmpty) {
      registros = jsonDecode(registrosJson);
    }

    final id = registros.length + 1;
    final novoRegistro = {
      'id': id,
      'usuarioId': usuarioId,
      'dataHora': DateTime.now().toIso8601String(),
      'isEntrada': isEntrada,
    };

    registros.add(novoRegistro);
    await prefs.setString('registrosPonto', jsonEncode(registros));
    await _db.collection('registrosPonto').add(novoRegistro);
  }

  Future<List<RegistroPonto>> getRegistrosPorUsuario(int usuarioId) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final registrosJson = prefs.getString('registrosPonto');
    
    if (registrosJson != null && registrosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(registrosJson);
      return lista
          .where((r) => r['usuarioId'] == usuarioId)
          .map((r) => RegistroPonto.fromMap(r))
          .toList();
    }
    return [];
  }

  Future<void> enviarObservacao(Observacao obs) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final obsJson = prefs.getString('observacoes');
    List<dynamic> observacoes = [];
    if (obsJson != null && obsJson.isNotEmpty) {
      observacoes = jsonDecode(obsJson);
    }

    final id = observacoes.length + 1;
    final novaObs = {
      'id': id,
      'remetenteId': obs.remetenteId,
      'destinatarioId': obs.destinatarioId,
      'turma': obs.turma,
      'conteudo': obs.conteudo,
      'dataEnvio': DateTime.now().toIso8601String(),
    };

    observacoes.add(novaObs);
    await prefs.setString('observacoes', jsonEncode(observacoes));
    await _db.collection('observacoes').add(novaObs);
  }

  Future<List<Observacao>> getObservacoesParaAluno(int alunoId, String turmaSelecionada) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final obsJson = prefs.getString('observacoes');
    final ts = turmaSelecionada.trim().toLowerCase();
    
    if (obsJson != null && obsJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(obsJson);
      return lista
          .where((o) => 
            o['destinatarioId'] == alunoId || 
            (o['turma']?.toString().trim().toLowerCase() == ts && ts.isNotEmpty)
          )
          .map((o) => Observacao.fromMap(o))
          .toList();
    }
    return [];
  }

  Future<List<Tarefa>> getTarefasDoProfessor(int professorId) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final tarefasJson = prefs.getString('tarefas');
    
    if (tarefasJson != null && tarefasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(tarefasJson);
      return lista
          .where((t) => t['professorId'] == professorId)
          .map((t) => Tarefa.fromMap(t))
          .toList();
    }
    return [];
  }

  Future<List<Falta>> getFaltasPorData(DateTime data) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final faltasJson = prefs.getString('faltas');
    
    if (faltasJson != null && faltasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(faltasJson);
      return lista
          .where((f) => _isSameDay(DateTime.parse(f['data']), data))
          .map((f) => Falta.fromMap(f))
          .toList();
    }
    return [];
  }

  Future<Usuario?> getUsuarioPorId(int id) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final usuariosJson = prefs.getString('usuarios');
    
    if (usuariosJson != null && usuariosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(usuariosJson);
      for (final u in lista) {
        if (u['id'] == id) {
          return Usuario.fromMap(u);
        }
      }
    }
    return null;
  }

  Future<List<String>> getDisciplinas() async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final aulasJson = prefs.getString('aulas');
    
    if (aulasJson != null && aulasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(aulasJson);
      final disciplinas = lista.map((a) => a['disciplina'].toString()).toSet().toList();
      return disciplinas;
    }
    return [];
  }

  Future<List<RegistroPonto>> getRegistrosDoDia(DateTime data) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final registrosJson = prefs.getString('registrosPonto');
    
    if (registrosJson != null && registrosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(registrosJson);
      return lista
          .where((r) => _isSameDay(DateTime.parse(r['dataHora']), data))
          .map((r) => RegistroPonto.fromMap(r))
          .toList();
    }
    return [];
  }

  Future<void> justificarFalta(int alunoId, int aulaId, DateTime data, String observacao) async {
    await init();
    await _sincronizarComCloud();

    final prefs = await SharedPreferences.getInstance();
    final faltasJson = prefs.getString('faltas');
    
    if (faltasJson != null && faltasJson.isNotEmpty) {
      List<dynamic> faltas = jsonDecode(faltasJson);
      final index = faltas.indexWhere(
        (f) => f['alunoId'] == alunoId && f['aulaId'] == aulaId && _isSameDay(DateTime.parse(f['data']), data),
      );
      if (index != -1) {
        faltas[index]['justificada'] = true;
        faltas[index]['observacao'] = observacao;
        await prefs.setString('faltas', jsonEncode(faltas));
        
        final snapshot = await _db.collection('faltas').get();
        for (final doc in snapshot.docs) {
          final data2 = doc.data();
          if (data2['alunoId'] == alunoId && data2['aulaId'] == aulaId && _isSameDay(DateTime.parse(data2['data']), data)) {
            await doc.reference.update({'justificada': true, 'observacao': observacao});
            break;
          }
        }
      }
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> logout() async {}
}
