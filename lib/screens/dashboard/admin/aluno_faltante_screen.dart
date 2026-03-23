import 'package:flutter/material.dart';
import '../../../services/firebase_service.dart';
import '../../../models/usuario.dart';
import '../../../models/aula.dart';
import '../../../models/falta.dart';

class AlunoFaltanteScreen extends StatefulWidget {
  const AlunoFaltanteScreen({super.key});

  @override
  State<AlunoFaltanteScreen> createState() => _AlunoFaltanteScreenState();
}

class _AlunoFaltanteScreenState extends State<AlunoFaltanteScreen> {
  final _fb = FirebaseService();
  DateTime _dataSelecionada = DateTime.now();
  String? _turmaSelecionada;
  List<String> _turmas = [];
  List<Map<String, dynamic>> _faltas = [];
  bool _carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarTurmas();
  }

  Future<void> _carregarTurmas() async {
    final turmas = await _fb.getTurmas();
    if (mounted) {
      setState(() {
        _turmas = turmas;
      });
    }
    await _carregarFaltas();
  }

  Future<void> _carregarFaltas() async {
    if (!mounted) return;
    setState(() => _carregando = true);

    final faltasDoDia = await _fb.getFaltasDoAluno(_turmaSelecionada != null ? _turmaSelecionada.hashCode : 0);
    final aulas = await _fb.getAulasDaTurma(_turmaSelecionada ?? '');
    final faltasList = <Map<String, dynamic>>[];

    for (final falta in faltasDoDia) {
      final aluno = await _fb.getAlunos().then((alunos) => alunos.where((a) => a.id == falta.alunoId).firstOrNull);
      final aula = aulas.where((a) => a.id == falta.aulaId).firstOrNull;
      if (aluno != null && aula != null) {
        final professor = await _fb.getProfessores().then((profs) => profs.where((p) => p.id == aula.professorId).firstOrNull);
        faltasList.add({
          'aluno': aluno,
          'aula': aula,
          'professor': professor,
          'falta': falta,
        });
      }
    }

    if (mounted) {
      setState(() {
        _faltas = faltasList;
        _carregando = false;
      });
    }
  }

  Future<void> _selecionarData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (data != null) {
      setState(() => _dataSelecionada = data);
      _carregarFaltas();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alunos Faltantes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _carregarFaltas,
          ),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Data: ${_formatarData(_dataSelecionada)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        icon: const Icon(Icons.edit_calendar),
                        label: const Text('Alterar'),
                        onPressed: _selecionarData,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Turma',
                      border: OutlineInputBorder(),
                    ),
                    value: _turmaSelecionada,
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Todas as turmas'),
                      ),
                      ..._turmas.map((t) => DropdownMenuItem(
                        value: t,
                        child: Text(t),
                      )),
                    ],
                    onChanged: (valor) {
                      setState(() => _turmaSelecionada = valor);
                      _carregarFaltas();
                    },
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  'Total de faltas: ${_faltas.length}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : _faltas.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle, size: 64, color: Colors.green[300]),
                            const SizedBox(height: 16),
                            const Text('Nenhuma falta registrada', style: TextStyle(fontSize: 18)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _faltas.length,
                        itemBuilder: (context, index) {
                          final falta = _faltas[index];
                          final aluno = falta['aluno'] as Usuario;
                          final aula = falta['aula'] as Aula;
                          final professor = falta['professor'] as Usuario?;
                          final faltaObj = falta['falta'] as Falta;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: faltaObj.justificada ? Colors.green[100] : Colors.red[100],
                                child: Icon(
                                  faltaObj.justificada ? Icons.check : Icons.person,
                                  color: faltaObj.justificada ? Colors.green[800] : Colors.red[800],
                                ),
                              ),
                              title: Text(aluno.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Matrícula: ${aluno.matricula}'),
                                  Text('Disciplina: ${aula.disciplina}', style: const TextStyle(fontSize: 12)),
                                  Text('Turma: ${aula.turma}', style: const TextStyle(fontSize: 12)),
                                  if (professor != null)
                                    Text('Professor: ${professor.nome}', style: const TextStyle(fontSize: 12)),
                                  Text('Horário: ${aula.horarioInicio} - ${aula.horarioFim}', style: const TextStyle(fontSize: 12)),
                                  if (faltaObj.justificada)
                                    Text('Justificada', style: TextStyle(fontSize: 12, color: Colors.green[700], fontWeight: FontWeight.bold)),
                                ],
                              ),
                              trailing: faltaObj.justificada
                                  ? const Icon(Icons.check_circle, color: Colors.green)
                                  : IconButton(
                                      icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                                      tooltip: 'Justificar falta',
                                      onPressed: () => _justificarFalta(aluno, aula),
                                    ),
                              isThreeLine: true,
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _registrarFalta(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  String _formatarData(DateTime data) {
    const meses = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
    return '${data.day.toString().padLeft(2, '0')}/${meses[data.month - 1]}/${data.year}';
  }

  void _registrarFalta(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => _RegistrarFaltaDialog(
        turmas: _turmas,
        dataSelecionada: _dataSelecionada,
        onSalvar: (turma, disciplina, alunoId) async {
          final aulas = await _fb.getAulasDaTurma(turma);
          final aula = aulas.where((a) => a.disciplina == disciplina).firstOrNull;
          if (aula != null) {
            await _fb.registrarFalta(alunoId, aula.id, _dataSelecionada);
            if (mounted) {
              _carregarFaltas();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Falta registrada!'), backgroundColor: Colors.green),
              );
            }
          }
        },
      ),
    );
  }

  void _justificarFalta(Usuario aluno, Aula aula) {
    final observacaoCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Justificar Falta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Aluno: ${aluno.nome}'),
            Text('Disciplina: ${aula.disciplina}'),
            const SizedBox(height: 12),
            TextField(
              controller: observacaoCtrl,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _fb.justificarFalta(aluno.id, aula.id, _dataSelecionada, observacaoCtrl.text);
              if (mounted) {
                Navigator.pop(ctx);
                _carregarFaltas();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Falta justificada!'), backgroundColor: Colors.green),
                );
              }
            },
            child: const Text('Justificar'),
          ),
        ],
      ),
    );
  }
}

class _RegistrarFaltaDialog extends StatefulWidget {
  final List<String> turmas;
  final DateTime dataSelecionada;
  final Function(String turma, String disciplina, int alunoId) onSalvar;

  const _RegistrarFaltaDialog({required this.turmas, required this.dataSelecionada, required this.onSalvar});

  @override
  State<_RegistrarFaltaDialog> createState() => _RegistrarFaltaDialogState();
}

class _RegistrarFaltaDialogState extends State<_RegistrarFaltaDialog> {
  String? _turmaSelecionada;
  String? _disciplinaSelecionada;
  int? _alunoSelecionado;
  List<Usuario> _alunos = [];
  List<String> _disciplinas = [];
  final _fb = FirebaseService();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Registrar Falta'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Turma', border: OutlineInputBorder()),
              value: _turmaSelecionada,
              items: widget.turmas.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (valor) async {
                setState(() {
                  _turmaSelecionada = valor;
                  _disciplinaSelecionada = null;
                  _alunoSelecionado = null;
                });
                if (valor != null) {
                  final aulas = await _fb.getAulasDaTurma(valor);
                  final alunos = await _fb.getAlunos();
                  setState(() {
                    _disciplinas = aulas.map((a) => a.disciplina).toSet().toList();
                    _alunos = alunos;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Disciplina', border: OutlineInputBorder()),
              value: _disciplinaSelecionada,
              items: _disciplinas.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
              onChanged: (valor) => setState(() => _disciplinaSelecionada = valor),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              decoration: const InputDecoration(labelText: 'Aluno', border: OutlineInputBorder()),
              value: _alunoSelecionado,
              items: _alunos.map((a) => DropdownMenuItem(value: a.id, child: Text(a.nome))).toList(),
              onChanged: (valor) => setState(() => _alunoSelecionado = valor),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        ElevatedButton(
          onPressed: _turmaSelecionada != null && _disciplinaSelecionada != null && _alunoSelecionado != null
              ? () {
                  widget.onSalvar(_turmaSelecionada!, _disciplinaSelecionada!, _alunoSelecionado!);
                  Navigator.pop(context);
                }
              : null,
          child: const Text('Registrar'),
        ),
      ],
    );
  }
}
