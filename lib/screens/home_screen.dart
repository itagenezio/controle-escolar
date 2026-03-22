import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../models/usuario.dart';
import '../models/registro_ponto.dart';
import 'login_screen.dart';
import 'historico_screen.dart';

class HomeScreen extends StatefulWidget {
  final Usuario usuario;

  const HomeScreen({super.key, required this.usuario});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseService();
  List<RegistroPonto> _registrosDoDia = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarRegistros();
  }

  Future<void> _carregarRegistros() async {
    setState(() => _isLoading = true);
    _registrosDoDia = await _db.getRegistrosDoDia(DateTime.now());
    setState(() => _isLoading = false);
  }

  Future<void> _registrarPonto(bool isEntrada) async {
    await _db.registrarPonto(widget.usuario.id, isEntrada);
    await _carregarRegistros();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isEntrada ? 'Entrada registrada!' : 'Saída registrada!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  bool get _podeRegistrarEntrada {
    if (_registrosDoDia.isEmpty) return true;
    return !_registrosDoDia.first.isEntrada;
  }

  bool get _podeRegistrarSaida {
    if (_registrosDoDia.isEmpty) return false;
    return _registrosDoDia.first.isEntrada;
  }

  void _logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  String _formatarData() {
    final agora = DateTime.now();
    final dias = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];
    final meses = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'];
    return '${dias[agora.weekday - 1]}, ${agora.day} de ${meses[agora.month - 1]} de ${agora.year}';
  }

  String _formatarHora(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Controle de Horário'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HistoricoScreen(usuario: widget.usuario),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _carregarRegistros,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: Theme.of(context).primaryColor,
                        child: Text(
                          widget.usuario.nome[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 32,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.usuario.nome,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: widget.usuario.isProfessor
                              ? Colors.purple.withOpacity(0.2)
                              : Colors.blue.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.usuario.isProfessor ? 'Professor' : 'Aluno',
                          style: TextStyle(
                            color: widget.usuario.isProfessor
                                ? Colors.purple
                                : Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Matrícula: ${widget.usuario.matricula}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _formatarData(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _formatarHora(DateTime.now()),
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 100,
                      child: ElevatedButton.icon(
                        onPressed:
                            _podeRegistrarEntrada ? () => _registrarPonto(true) : null,
                        icon: const Icon(Icons.login, size: 32),
                        label: const Text('Entrada'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 100,
                      child: ElevatedButton.icon(
                        onPressed:
                            _podeRegistrarSaida ? () => _registrarPonto(false) : null,
                        icon: const Icon(Icons.logout, size: 32),
                        label: const Text('Saída'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.today),
                          const SizedBox(width: 8),
                          Text(
                            'Registros de Hoje',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const Divider(),
                      if (_isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (_registrosDoDia.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Nenhum registro hoje'),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _registrosDoDia.length,
                          itemBuilder: (context, index) {
                            final registro = _registrosDoDia[index];
                            return ListTile(
                              leading: Icon(
                                registro.isEntrada
                                    ? Icons.login
                                    : Icons.logout,
                                color:
                                    registro.isEntrada ? Colors.green : Colors.red,
                              ),
                              title: Text(
                                registro.isEntrada ? 'Entrada' : 'Saída',
                              ),
                              trailing: Text(
                                _formatarHora(registro.dataHora),
                                style: const TextStyle(fontSize: 18),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
