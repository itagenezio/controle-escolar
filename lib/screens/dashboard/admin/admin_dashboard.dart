import 'package:flutter/material.dart';
import '../../../services/firebase_service.dart';
import '../../../models/usuario.dart';
import 'aluno_faltante_screen.dart';
import 'gestao_aulas_screen.dart';
import '../../login_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _fb = FirebaseService();
  int _totalProfessores = 0;
  int _totalAlunos = 0;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    final professores = await _fb.getProfessores();
    final alunos = await _fb.getAlunos();
    if (mounted) {
      setState(() {
        _totalProfessores = professores.length;
        _totalAlunos = alunos.length;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel Admin'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _carregarDados),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _carregarDados,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Theme.of(context).primaryColor,
                        child: const Text('A', style: TextStyle(fontSize: 24, color: Colors.white)),
                      ),
                      const SizedBox(width: 16),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Administrador', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text('Gestão do Sistema'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: _buildCard('Professores', '$_totalProfessores', Icons.person, Colors.purple)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildCard('Alunos', '$_totalAlunos', Icons.school, Colors.blue)),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Gestão de Usuários e Horários', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _buildMenuItem(Icons.person_add, 'Cadastrar Professor (Manual)', () => _showForm(context, 'professor')),
              _buildMenuItem(Icons.group_add, 'Importar Professores (CSV)', () => _simularImportacaoCSV(context, 'professor')),
              const SizedBox(height: 8),
              _buildMenuItem(Icons.school, 'Cadastrar Aluno (Manual)', () => _showForm(context, 'aluno')),
              _buildMenuItem(Icons.upload_file, 'Importar Alunos (CSV)', () => _simularImportacaoCSV(context, 'aluno')),
              const SizedBox(height: 8),
              _buildMenuItem(Icons.schedule, 'Gestão de Horários/Disciplinas', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GestaoAulasScreen()))),
              _buildMenuItem(Icons.event_busy, 'Gerenciar Faltas e Observações', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AlunoFaltanteScreen()))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(String titulo, String valor, IconData icone, Color cor) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icone, size: 40, color: cor),
            const SizedBox(height: 8),
            Text(valor, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(titulo, style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String titulo, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1), child: Icon(icon, color: Theme.of(context).primaryColor)),
        title: Text(titulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _mostrarAlertaEmConstrucao(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Em Construção'),
        content: const Text('Essa funcionalidade será conectada em breve na próxima fase (Gestão de Dias e Disciplinas do Professor).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  void _simularImportacaoCSV(BuildContext context, String tipo) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Simulando a abertura do seletor de arquivo CSV de $tipo...'),
        backgroundColor: Colors.blue,
      )
    );
  }

  void _showForm(BuildContext context, String tipo) {
    final nomeCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final matriculaCtrl = TextEditingController();
    final senhaCtrl = TextEditingController();
    final disciplinaCtrl = TextEditingController();
    final turmaCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cadastrar ${tipo == 'professor' ? 'Professor' : 'Aluno'}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nomeCtrl, decoration: const InputDecoration(labelText: 'Nome')),
              const SizedBox(height: 8),
              TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 8),
              TextField(controller: matriculaCtrl, decoration: const InputDecoration(labelText: 'Matrícula')),
              const SizedBox(height: 8),
              TextField(controller: senhaCtrl, decoration: const InputDecoration(labelText: 'Senha')),
              if (tipo == 'professor') ...[
                const SizedBox(height: 8),
                TextField(controller: disciplinaCtrl, decoration: const InputDecoration(labelText: 'Disciplina')),
              ],
              if (tipo == 'aluno') ...[
                const SizedBox(height: 8),
                TextField(controller: turmaCtrl, decoration: const InputDecoration(labelText: 'Turma')),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (nomeCtrl.text.isEmpty || emailCtrl.text.isEmpty || matriculaCtrl.text.isEmpty || senhaCtrl.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preencha todos os campos')));
                return;
              }
              Map<String, dynamic>? dados;
              if (tipo == 'professor') {
                dados = {'disciplina': disciplinaCtrl.text, 'diasAula': [], 'horarioEntrada': '', 'horarioSaida': ''};
              } else {
                dados = {'turma': turmaCtrl.text, 'ano': DateTime.now().year};
              }
              final usuarioCriado = await _fb.cadastrarUsuario(
                nome: nomeCtrl.text,
                email: emailCtrl.text,
                senha: senhaCtrl.text,
                matricula: matriculaCtrl.text,
                tipo: tipo == 'professor' ? TipoUsuario.professor : TipoUsuario.aluno,
                dadosEspecificos: dados,
              );
              if (!mounted) return;
              Navigator.pop(ctx);
              _carregarDados();
              
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (ctx2) => AlertDialog(
                  title: const Text('Cadastro Realizado!', style: TextStyle(color: Colors.green)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${usuarioCriado.nome} foi salvo com sucesso.'),
                      const SizedBox(height: 16),
                      const Text('Gere e entregue este CODIGO UNICO ao usuario:'),
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          usuarioCriado.codigo,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('A senha temporaria e: ${usuarioCriado.senha}'),
                    ],
                  ),
                  actions: [
                    ElevatedButton(onPressed: () => Navigator.pop(ctx2), child: const Text('Concluido')),
                  ],
                ),
              );
            },
            child: const Text('Cadastrar'),
          ),
        ],
      ),
    );
  }
}
