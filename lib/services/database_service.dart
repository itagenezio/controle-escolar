import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/usuario.dart';
import '../models/aula.dart';
import '../models/registro_ponto.dart';
import '../models/falta.dart';
import '../models/observacao.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  List<Usuario> _usuarios = [];
  List<Aula> _aulas = [];
  List<Tarefa> _tarefas = [];
  List<Falta> _faltas = [];
  List<RegistroPonto> _registrosPonto = [];
  List<Observacao> _observacoes = [];
  
  Future<void> init() async {
    await _carregarDados();
    if (_usuarios.isEmpty) {
      _criarAdminPadrao();
    }
  }

  void _criarAdminPadrao() {
    _usuarios.add(Usuario(
      id: 1,
      nome: 'Administrador',
      email: 'admin@escola.com',
      matricula: 'ADMIN001',
      codigo: 'COD-1000',
      senha: 'admin123',
      tipo: TipoUsuario.administrador,
      criadoEm: DateTime.now(),
    ));
    _salvarUsuarios();
  }

  Future<void> _carregarDados() async {
    final prefs = await SharedPreferences.getInstance();
    
    _usuarios.clear();
    _aulas.clear();
    _tarefas.clear();
    _faltas.clear();
    _registrosPonto.clear();
    _observacoes.clear();
    
    final usuariosJson = prefs.getString('usuarios');
    if (usuariosJson != null && usuariosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(usuariosJson);
      _usuarios = lista.map((e) => Usuario.fromMap(e)).toList();
    }
    
    final aulasJson = prefs.getString('aulas');
    if (aulasJson != null && aulasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(aulasJson);
      _aulas = lista.map((e) => Aula.fromMap(e)).toList();
    }
    
    final tarefasJson = prefs.getString('tarefas');
    if (tarefasJson != null && tarefasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(tarefasJson);
      _tarefas = lista.map((e) => Tarefa.fromMap(e)).toList();
    }
    
    final faltasJson = prefs.getString('faltas');
    if (faltasJson != null && faltasJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(faltasJson);
      _faltas = lista.map((e) => Falta.fromMap(e)).toList();
    }
    
    final registrosJson = prefs.getString('registrosPonto');
    if (registrosJson != null && registrosJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(registrosJson);
      _registrosPonto = lista.map((e) => RegistroPonto.fromMap(e)).toList();
    }
    
    final obsJson = prefs.getString('observacoes');
    if (obsJson != null && obsJson.isNotEmpty) {
      final List<dynamic> lista = jsonDecode(obsJson);
      _observacoes = lista.map((e) => Observacao.fromMap(e)).toList();
    }
  }

  Future<void> _salvarUsuarios() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _usuarios.map((e) => e.toMap()).toList();
    await prefs.setString('usuarios', jsonEncode(lista));
  }

  Future<void> _salvarAulas() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _aulas.map((e) => e.toMap()).toList();
    await prefs.setString('aulas', jsonEncode(lista));
  }

  Future<void> _salvarTarefas() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _tarefas.map((e) => e.toMap()).toList();
    await prefs.setString('tarefas', jsonEncode(lista));
  }

  Future<void> _salvarFaltas() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _faltas.map((e) => e.toMap()).toList();
    await prefs.setString('faltas', jsonEncode(lista));
  }

  Future<void> _salvarObservacoes() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _observacoes.map((e) => e.toMap()).toList();
    await prefs.setString('observacoes', jsonEncode(lista));
  }

  Future<void> _salvarRegistrosPonto() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = _registrosPonto.map((e) => e.toMap()).toList();
    await prefs.setString('registrosPonto', jsonEncode(lista));
  }

  Future<Usuario?> login(String codigo, String senha) async {
    await init();
    for (final u in _usuarios) {
      if (u.codigo == codigo && u.senha == senha) {
        return u;
      }
    }
    return null;
  }

  Future<void> logout() async {
    // Offline - nothing to do
  }

  Future<Usuario?> getUsuarioPorId(int id) async {
    await init();
    try {
      return _usuarios.firstWhere((u) => u.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<String> gerarCodigo() async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 9000 + 1000).toString();
    return 'COD-$random';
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
    final id = _usuarios.length + 1;
    final codigo = await gerarCodigo();
    final novoUsuario = Usuario(
      id: id,
      nome: nome,
      email: email,
      matricula: matricula,
      codigo: codigo,
      senha: senha,
      tipo: tipo,
      criadoEm: DateTime.now(),
      dadosEspecificos: dadosEspecificos,
    );
    _usuarios.add(novoUsuario);
    await _salvarUsuarios();
    return novoUsuario;
  }

  Future<void> cadastrarAula(Aula aula) async {
    await init();
    final id = _aulas.length + 1;
    _aulas.add(Aula(
      id: id,
      professorId: aula.professorId,
      disciplina: aula.disciplina,
      turma: aula.turma,
      diaSemana: aula.diaSemana,
      horarioInicio: aula.horarioInicio,
      horarioFim: aula.horarioFim,
      livroMaterial: aula.livroMaterial,
      sala: aula.sala,
      criadoEm: DateTime.now(),
    ));
    await _salvarAulas();
  }

  Future<List<Aula>> getAulasDoProfessor(int professorId) async {
    await init();
    return _aulas.where((a) => a.professorId == professorId).toList();
  }

  Future<List<Aula>> getAulasDaTurma(String turma) async {
    await init();
    return _aulas.where((a) => a.turma.trim().toLowerCase() == turma.trim().toLowerCase()).toList();
  }

  Future<void> cadastrarTarefa(Tarefa tarefa) async {
    await init();
    final id = _tarefas.length + 1;
    _tarefas.add(Tarefa(
      id: id,
      professorId: tarefa.professorId,
      disciplina: tarefa.disciplina,
      turma: tarefa.turma,
      descricao: tarefa.descricao,
      dataPublicacao: DateTime.now(),
      dataEntrega: tarefa.dataEntrega,
    ));
    await _salvarTarefas();
  }

  Future<List<Tarefa>> getTarefasDaTurma(String turma) async {
    await init();
    return _tarefas.where((t) => t.turma.trim().toLowerCase() == turma.trim().toLowerCase()).toList();
  }

  Future<List<Tarefa>> getTarefasDoProfessor(int professorId) async {
    await init();
    return _tarefas.where((t) => t.professorId == professorId).toList();
  }

  Future<List<String>> getTurmas() async {
    await init();
    final turmas = _aulas.map((a) => a.turma).toSet().toList();
    return turmas;
  }

  Future<void> adicionarTurma(String turma) async {
    // Nothing to do offline
  }

  Future<List<String>> getDisciplinas() async {
    await init();
    return _aulas.map((a) => a.disciplina).toSet().toList();
  }

  Future<void> adicionarDisciplina(String disciplina) async {
    // Nothing to do offline
  }

  Future<List<Usuario>> getProfessores() async {
    await init();
    return _usuarios.where((u) => u.tipo == TipoUsuario.professor).toList();
  }

  Future<List<Usuario>> getAlunos() async {
    await init();
    return _usuarios.where((u) => u.tipo == TipoUsuario.aluno).toList();
  }

  Future<void> registrarFalta(int alunoId, int aulaId, DateTime data) async {
    await init();
    final id = _faltas.length + 1;
    _faltas.add(Falta(
      id: id,
      alunoId: alunoId,
      aulaId: aulaId,
      data: data,
    ));
    await _salvarFaltas();
  }

  Future<void> justificarFalta(int alunoId, int aulaId, DateTime data, String observacao) async {
    await init();
    final index = _faltas.indexWhere(
      (f) => f.alunoId == alunoId && f.aulaId == aulaId && _isSameDay(f.data, data),
    );
    if (index != -1) {
      _faltas[index].justificada = true;
      _faltas[index].observacao = observacao;
      await _salvarFaltas();
    }
  }

  Future<List<Falta>> getFaltasPorData(DateTime data) async {
    await init();
    return _faltas.where((f) => _isSameDay(f.data, data)).toList();
  }

  Future<List<Falta>> getFaltasDoAluno(int alunoId) async {
    await init();
    return _faltas.where((f) => f.alunoId == alunoId).toList();
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<RegistroPonto?> getRegistroPontoPorDataEUsuario(int usuarioId, DateTime data) async {
    await init();
    try {
      return _registrosPonto.firstWhere(
        (r) => r.usuarioId == usuarioId && _isSameDay(r.dataHora, data),
      );
    } catch (e) {
      return null;
    }
  }

  Future<List<RegistroPonto>> getRegistrosPorUsuario(int usuarioId) async {
    await init();
    return _registrosPonto.where((r) => r.usuarioId == usuarioId).toList();
  }

  Future<void> registrarPonto(int usuarioId, bool isEntrada) async {
    await init();
    final id = _registrosPonto.length + 1;
    _registrosPonto.add(RegistroPonto(
      id: id,
      usuarioId: usuarioId,
      dataHora: DateTime.now(),
      isEntrada: isEntrada,
    ));
    await _salvarRegistrosPonto();
  }

  Future<List<RegistroPonto>> getRegistrosDoDia(DateTime data) async {
    await init();
    return _registrosPonto.where((r) => _isSameDay(r.dataHora, data)).toList();
  }

  // ---- OBSERVAÇÕES / FEEDBACKS ----
  Future<void> enviarObservacao(Observacao obs) async {
    await init();
    obs.id = _observacoes.length + 1;
    _observacoes.add(obs);
    await _salvarObservacoes();
  }

  Future<List<Observacao>> getObservacoesParaAluno(int alunoId, String turmaSelecionada) async {
    await init();
    final ts = turmaSelecionada.trim().toLowerCase();
    return _observacoes.where((o) => 
      o.destinatarioId == alunoId || (o.turma?.trim().toLowerCase() == ts && ts.isNotEmpty)
    ).toList();
  }

  Future<List<Observacao>> getObservacoesDoRemetente(int remetenteId) async {
    await init();
    return _observacoes.where((o) => o.remetenteId == remetenteId).toList();
  }
}
