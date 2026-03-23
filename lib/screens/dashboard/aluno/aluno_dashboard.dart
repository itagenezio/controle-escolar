import 'package:flutter/material.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import '../../../services/firebase_service.dart';
import '../../../models/usuario.dart';
import '../../../models/aula.dart';
import '../../../models/observacao.dart';
import '../../login_screen.dart';

class AlunoDashboard extends StatefulWidget {
  final Usuario aluno;

  const AlunoDashboard({super.key, required this.aluno});

  @override
  State<AlunoDashboard> createState() => _AlunoDashboardState();
}

class _AlunoDashboardState extends State<AlunoDashboard> {
  final _fb = FirebaseService();
  List<Aula> _minhasAulas = [];
  List<Tarefa> _minhasTarefas = [];
  List<Observacao> _meusRecados = [];
  bool _isLoading = true;
  Timer? _motorLembretes;
  Set<String> _notificacoesJaExibidas = {};
  final AudioPlayer _audioPlayer = AudioPlayer();

  String get _minhaTurma {
    return widget.aluno.dadosEspecificos?['turma'] ?? '';
  }

  @override
  void initState() {
    super.initState();
    _carregarPainel().then((_) {
      _ligarMotorDeNotificacoes();
    });
  }

  @override
  void dispose() {
    _motorLembretes?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _tocarSomAlerta() async {
    try {
      await _audioPlayer.setSource(AssetSource('alert.mp3'));
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.resume();
    } catch (e) {
      await _audioPlayer.play(UrlSource('https://actions.google.com/sounds/v1/alarms/alarm_clock.ogg'));
    }
  }

  void _ligarMotorDeNotificacoes() {
    _motorLembretes = Timer.periodic(const Duration(minutes: 1), (timer) {
      _checarProximasAulas();
    });
    _checarProximasAulas();
  }

  void _checarProximasAulas() {
    final agora = DateTime.now();
    for (var aula in _minhasAulas) {
      if (aula.horarioInicio.isEmpty || !aula.horarioInicio.contains(':')) continue;
      
      try {
        final partes = aula.horarioInicio.split(':');
        final h = int.parse(partes[0].trim());
        final m = int.parse(partes[1].trim());
        
        final agoraSemSegundos = DateTime(agora.year, agora.month, agora.day, agora.hour, agora.minute);
        final aulaTime = DateTime(agora.year, agora.month, agora.day, h, m);
        final diferencaMinutos = aulaTime.difference(agoraSemSegundos).inMinutes;
        
        if (diferencaMinutos == 20 || diferencaMinutos == 5) {
          final chaveAlarme = '${aula.id}_$diferencaMinutos';
          
          if (!_notificacoesJaExibidas.contains(chaveAlarme)) {
            _notificacoesJaExibidas.add(chaveAlarme);
            _tocarSomAlerta();
            _estourarNotificacao(aula, diferencaMinutos);
          }
        }
      } catch (e) {
      }
    }
  }

  void _estourarNotificacao(Aula aula, int minutosFaltando) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.redAccent, width: 2)),
        title: Row(
          children: const [
            Icon(Icons.alarm, color: Colors.red, size: 32),
            SizedBox(width: 8),
            Text('Aviso Importante!', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Faltam exatos $minutosFaltando minutos para a proxima aula comecar!', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Disciplina: ${aula.disciplina}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Horario: ${aula.horarioInicio} - ${aula.horarioFim}'),
                  const SizedBox(height: 12),
                  const Text('MATERIAL NECESSARIO:', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
                  Text(aula.livroMaterial ?? 'Nenhum material extra cadastrado.', style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendido, vou me preparar!', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  Future<void> _carregarPainel() async {
    final turma = _minhaTurma;
    if (turma.isNotEmpty) {
      final aulas = await _fb.getAulasDaTurma(turma);
      final tarefas = await _fb.getTarefasDaTurma(turma);
      final recados = await _fb.getObservacoesParaAluno(widget.aluno.id, turma);

      if (mounted) {
        setState(() {
          _minhasAulas = aulas;
          _minhasTarefas = tarefas.reversed.toList();
          _meusRecados = recados.reversed.toList();
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _logout() async {
    await _fb.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Widget _construirCardAula(Aula aula) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.greenAccent.withOpacity(0.2),
          child: const Icon(Icons.menu_book, color: Colors.green),
        ),
        title: Text(aula.disciplina, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dia: ${aula.diaSemana} | De ${aula.horarioInicio} as ${aula.horarioFim}'),
            const SizedBox(height: 4),
            Text(
              'Material: ${aula.livroMaterial ?? "Levar caderno padrao"}', 
              style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _construirCardTarefa(Tarefa tarefa) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange.withOpacity(0.2),
          child: const Icon(Icons.assignment_late, color: Colors.orange),
        ),
        title: Text(tarefa.descricao, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Disciplina: ${tarefa.disciplina}'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: tarefa.dataEntrega == null ? Colors.grey[200] : Colors.red[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            tarefa.dataEntrega != null 
                ? '${tarefa.dataEntrega!.day}/${tarefa.dataEntrega!.month}'
                : 'Sem Prazo',
            style: TextStyle(
              color: tarefa.dataEntrega == null ? Colors.black54 : Colors.red[900], 
              fontWeight: FontWeight.bold
            ),
          ),
        ),
      ),
    );
  }

  Widget _construirCardRecado(Observacao obs) {
    return Card(
      elevation: 0,
      color: Colors.blue[50],
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info, color: Colors.blue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enviado em: ${obs.dataEnvio.day}/${obs.dataEnvio.month}/${obs.dataEnvio.year}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(obs.conteudo, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel do Aluno'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _carregarPainel),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.blue.shade800, Colors.blue.shade500]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.school, size: 36, color: Colors.blue),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.aluno.nome, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        Text('Turma: ${_minhaTurma.isEmpty ? "Nao definida" : _minhaTurma}', style: const TextStyle(color: Colors.white70, fontSize: 16)),
                        Text('Matricula: ${widget.aluno.matricula}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (_meusRecados.isNotEmpty) ...[
              const Text('Mural de Recados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ..._meusRecados.map((r) => _construirCardRecado(r)),
              const SizedBox(height: 24),
            ],

            Row(
              children: [
                const Icon(Icons.assignment, color: Colors.orange),
                const SizedBox(width: 8),
                const Text('Atividades Pendentes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                CircleAvatar(
                  radius: 12,
                  backgroundColor: Colors.orange,
                  child: Text('${_minhasTarefas.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                )
              ],
            ),
            const SizedBox(height: 8),
            if (_minhasTarefas.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: Text('Nenhum trabalho pendente! Aproveite seu descanso.', style: TextStyle(color: Colors.grey))),
              )
            else
              ..._minhasTarefas.map((t) => _construirCardTarefa(t)),
              
            const SizedBox(height: 24),

            Row(
              children: [
                Icon(Icons.menu_book, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                const Text('Minha Agenda e Materiais', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            if (_minhasAulas.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: Text('Voce nao tem aulas cadastradas.', style: TextStyle(color: Colors.grey))),
              )
            else
              ..._minhasAulas.map((a) => _construirCardAula(a)),
          ],
        ),
      ),
    );
  }
}
