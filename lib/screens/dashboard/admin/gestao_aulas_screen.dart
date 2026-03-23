import 'package:flutter/material.dart';
import '../../../services/firebase_service.dart';
import '../../../models/aula.dart';
import '../../../models/usuario.dart';

class GestaoAulasScreen extends StatefulWidget {
  const GestaoAulasScreen({super.key});

  @override
  State<GestaoAulasScreen> createState() => _GestaoAulasScreenState();
}

class _GestaoAulasScreenState extends State<GestaoAulasScreen> {
  final _fb = FirebaseService();
  final _formKey = GlobalKey<FormState>();
  
  List<Usuario> _professores = [];
  bool _isLoading = true;

  Usuario? _professorSelecionado;
  String _diaSelecionado = 'Segunda-feira';
  
  final _turmaCtrl = TextEditingController();
  final _disciplinaCtrl = TextEditingController();
  final _inicioCtrl = TextEditingController();
  final _fimCtrl = TextEditingController();
  final _materialCtrl = TextEditingController();

  final List<String> _diasDaSemana = [
    'Segunda-feira', 'Terça-feira', 'Quarta-feira', 
    'Quinta-feira', 'Sexta-feira', 'Sábado', 'Domingo'
  ];

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    final profs = await _fb.getProfessores();
    
    if (mounted) {
      setState(() {
        _professores = profs;
        if (_professores.isNotEmpty) {
          _professorSelecionado = _professores.first;
        }
        _isLoading = false;
      });
    }
  }

  void _selecionarHorario(TextEditingController controller) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time != null) {
      final h = time.hour.toString().padLeft(2, '0');
      final m = time.minute.toString().padLeft(2, '0');
      controller.text = '$h:$m';
    }
  }

  Future<void> _salvarAula() async {
    if (!_formKey.currentState!.validate() || _professorSelecionado == null) return;

    final novaAula = Aula(
      id: 0,
      professorId: _professorSelecionado!.id,
      disciplina: _disciplinaCtrl.text.trim(),
      turma: _turmaCtrl.text.trim(),
      diaSemana: _diaSelecionado,
      horarioInicio: _inicioCtrl.text.trim(),
      horarioFim: _fimCtrl.text.trim(),
      livroMaterial: _materialCtrl.text.trim().isEmpty ? null : _materialCtrl.text.trim(),
      criadoEm: DateTime.now(),
    );
    
    await _fb.cadastrarAula(novaAula);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aula/Horario cadastrado com sucesso!'), backgroundColor: Colors.green)
      );
      
      _disciplinaCtrl.clear();
      _inicioCtrl.clear();
      _fimCtrl.clear();
      _materialCtrl.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_professores.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Gestao de Horarios/Aulas')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person_search, size: 80, color: Colors.orange),
                const SizedBox(height: 24),
                const Text(
                  'Nenhum Professor Cadastrado!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Para criar um horario e atribuir aulas, voce precisa primeiro cadastrar pelo menos um professor no painel principal.',
                  style: TextStyle(color: Colors.grey, fontSize: 15),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: _carregarDados,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Atualizar Lista'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Voltar ao Painel'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestao de Horarios/Aulas'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Monte a Grade (Quadro de Horarios)',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Text(
              'E aqui que voce define que horas e em qual turma o professor vai dar aula.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    DropdownButtonFormField<Usuario>(
                      decoration: const InputDecoration(labelText: 'Professor Responsavel', border: OutlineInputBorder()),
                      value: _professorSelecionado,
                      items: _professores.map((p) {
                        return DropdownMenuItem(value: p, child: Text(p.nome));
                      }).toList(),
                      onChanged: (val) => setState(() => _professorSelecionado = val),
                      validator: (v) => v == null ? 'Selecione um professor' : null,
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _turmaCtrl,
                            decoration: const InputDecoration(labelText: 'Turma (Ex: 9A)', border: OutlineInputBorder()),
                            validator: (v) => v!.isEmpty ? 'Obrigatorio' : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _disciplinaCtrl,
                            decoration: const InputDecoration(labelText: 'Disciplina (Ex: Matematica)', border: OutlineInputBorder()),
                            validator: (v) => v!.isEmpty ? 'Obrigatorio' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Dia da Semana', border: OutlineInputBorder()),
                      value: _diaSelecionado,
                      items: _diasDaSemana.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: (val) => setState(() => _diaSelecionado = val!),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _inicioCtrl,
                            readOnly: true,
                            onTap: () => _selecionarHorario(_inicioCtrl),
                            decoration: const InputDecoration(labelText: 'Hora Inicio (Ex: 14:00)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.access_time)),
                            validator: (v) => v!.isEmpty ? 'Obrigatorio' : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _fimCtrl,
                            readOnly: true,
                            onTap: () => _selecionarHorario(_fimCtrl),
                            decoration: const InputDecoration(labelText: 'Hora Fim (Ex: 15:40)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.access_time)),
                            validator: (v) => v!.isEmpty ? 'Obrigatorio' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _materialCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Livro/Material Didatico (Opcional)',
                        hintText: 'Ex: Livro V2, Caderno de Exercicios',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.menu_book),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).primaryColorDark),
                        onPressed: _salvarAula,
                        icon: const Icon(Icons.save, color: Colors.white),
                        label: const Text('Salvar/Atribuir Aula', style: TextStyle(color: Colors.white, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
