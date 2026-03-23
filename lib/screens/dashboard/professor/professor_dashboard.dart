import 'package:flutter/material.dart';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import '../../../services/firebase_service.dart';
import '../../../models/usuario.dart';
import '../../../models/aula.dart';
import '../../../models/observacao.dart';
import '../../login_screen.dart';

class ProfessorDashboard extends StatefulWidget {
  final Usuario professor;

  const ProfessorDashboard({super.key, required this.professor});

  @override
  State<ProfessorDashboard> createState() => _ProfessorDashboardState();
}

class _ProfessorDashboardState extends State<ProfessorDashboard> {
  final _fb = FirebaseService();
  List<Aula> _minhasAulas = [];
  List<Tarefa> _minhasTarefas = [];
  bool _isLoading = true;
  Timer? _motorLembretes;
  Set<String> _notificacoesJaExibidas = {};
  final AudioPlayer _audioPlayer = AudioPlayer();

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.blueAccent, width: 2)),
        title: Row(
          children: const [
            Icon(Icons.notification_important, color: Colors.blueAccent, size: 32),
            SizedBox(width: 8),
            Text('Hora da Aula!', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Prof. ${widget.professor.nome}, sua aula na Turma ${aula.turma} comeca em exatamente $minutosFaltando minutos!', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Disciplina: ${aula.disciplina}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Horario: ${aula.horarioInicio} - ${aula.horarioFim}'),
                  const SizedBox(height: 12),
                  const Text('SEPARAR MATERIAL:', style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold)),
                  Text(aula.livroMaterial ?? 'Nenhum material extra cadastrado.', style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK, Ja estou indo!', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  Future<void> _carregarPainel() async {
    final aulas = await _fb.getAulasDoProfessor(widget.professor.id);
    final tarefas = await _fb.getTarefasDoProfessor(widget.professor.id);

    if (mounted) {
      setState(() {
        _minhasAulas = aulas;
        _minhasTarefas = tarefas.reversed.toList();
        _isLoading = false;
      });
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

  Widget _construirResumoAula(Aula aula) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blueAccent.withOpacity(0.2),
          child: const Icon(Icons.class_, color: Colors.blueAccent),
        ),
        title: Text('${aula.disciplina} - Turma ${aula.turma}', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Dia: ${aula.diaSemana} | De ${aula.horarioInicio} as ${aula.horarioFim}\nMaterial: ${aula.livroMaterial ?? "Nao cadastrado"}'),
        isThreeLine: true,
      ),
    );
  }

  void _abrirModalEnviarRecado() {
    final _turmaController = TextEditingController();
    final _recadoController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enviar Recado/Observacao'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('A mensagem sera visivel no painel da turma selecionada.'),
            const SizedBox(height: 12),
            TextField(
              controller: _turmaController,
              decoration: const InputDecoration(
                labelText: 'Turma Destino (ex: 9A)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _recadoController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Digite a observacao...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (_turmaController.text.isNotEmpty && _recadoController.text.isNotEmpty) {
                final obs = Observacao(
                  id: 0,
                  remetenteId: widget.professor.id,
                  turma: _turmaController.text,
                  conteudo: _recadoController.text,
                  dataEnvio: DateTime.now(),
                );
                await _fb.enviarObservacao(obs);
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Recado enviado com sucesso!'), backgroundColor: Colors.green));
                }
              }
            },
            child: const Text('Enviar'),
          )
        ],
      ),
    );
  }

  void _abrirModalCriarTarefa() {
    final _turmaController = TextEditingController();
    final _disciplinaController = TextEditingController();
    final _descricaoController = TextEditingController();
    DateTime? _dataEntrega;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateModal) {
          return AlertDialog(
            title: const Text('Nova Tarefa/Trabalho'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _turmaController,
                    decoration: const InputDecoration(labelText: 'Turma (ex: 9A)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _disciplinaController,
                    decoration: const InputDecoration(labelText: 'Disciplina', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descricaoController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Descricao da Atividade', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _dataEntrega == null 
                            ? 'Nenhuma data limite' 
                            : 'Entrega: ${_dataEntrega!.day}/${_dataEntrega!.month}/${_dataEntrega!.year}',
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2030),
                          );
                          if (date != null) {
                            setStateModal(() => _dataEntrega = date);
                          }
                        },
                        child: const Text('Alterar'),
                      )
                    ],
                  )
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () async {
                  if (_turmaController.text.isNotEmpty && _descricaoController.text.isNotEmpty) {
                    final tarefa = Tarefa(
                      id: 0,
                      professorId: widget.professor.id,
                      disciplina: _disciplinaController.text,
                      turma: _turmaController.text,
                      descricao: _descricaoController.text,
                      dataPublicacao: DateTime.now(),
                      dataEntrega: _dataEntrega,
                    );
                    await _fb.cadastrarTarefa(tarefa);
                    if (mounted) {
                      Navigator.pop(ctx);
                      _carregarPainel();
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tarefa postada com sucesso!'), backgroundColor: Colors.green));
                    }
                  }
                },
                child: const Text('Postar Tarefa'),
              )
            ],
          );
        }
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
        title: Text('Ola, Prof. ${widget.professor.nome}'),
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
            Card(
              color: Theme.of(context).primaryColorDark,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.person, size: 48, color: Colors.white),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.professor.nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                          Text('Minhas Aulas: ${_minhasAulas.length}', style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black87),
                            onPressed: _abrirModalEnviarRecado,
                            icon: const Icon(Icons.message, size: 18),
                            label: const Text('Enviar Recado a Turma'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Minha Agenda', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.event_note),
                  label: const Text('Ver Planejamento'),
                )
              ],
            ),
            const SizedBox(height: 8),
            _minhasAulas.isEmpty 
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: Text('Nenhuma aula agendada pelo administrador ainda.', style: TextStyle(color: Colors.grey))),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _minhasAulas.length,
                  itemBuilder: (ctx, i) => _construirResumoAula(_minhasAulas[i]),
                ),

            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tarefas e Trabalhos Publicados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: _abrirModalCriarTarefa,
                  icon: const Icon(Icons.add_task),
                  label: const Text('Nova Tarefa'),
                )
              ],
            ),
            const SizedBox(height: 8),
            _minhasTarefas.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: Text('Voce nao postou nenhuma tarefa ainda.', style: TextStyle(color: Colors.grey))),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _minhasTarefas.length,
                  itemBuilder: (ctx, i) {
                    final t = _minhasTarefas[i];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.assignment, color: Colors.orange),
                        title: Text(t.descricao, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('Turma: ${t.turma} - Disciplina: ${t.disciplina}'),
                        trailing: Text(t.dataEntrega != null ? '${t.dataEntrega!.day}/${t.dataEntrega!.month}' : 'Sem prazo', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                      ),
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}
