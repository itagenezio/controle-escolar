import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../models/usuario.dart';
import '../models/registro_ponto.dart';

class HistoricoScreen extends StatefulWidget {
  final Usuario usuario;

  const HistoricoScreen({super.key, required this.usuario});

  @override
  State<HistoricoScreen> createState() => _HistoricoScreenState();
}

class _HistoricoScreenState extends State<HistoricoScreen> {
  final _fb = FirebaseService();
  List<RegistroPonto> _registros = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarRegistros();
  }

  Future<void> _carregarRegistros() async {
    setState(() => _isLoading = true);
    _registros = await _fb.getRegistrosPorUsuario(widget.usuario.id);
    setState(() => _isLoading = false);
  }

  Map<DateTime, List<RegistroPonto>> get _registrosAgrupados {
    final Map<DateTime, List<RegistroPonto>> grupos = {};
    for (final registro in _registros) {
      final data = DateTime(
        registro.dataHora.year,
        registro.dataHora.month,
        registro.dataHora.day,
      );
      grupos.putIfAbsent(data, () => []);
      grupos[data]!.add(registro);
    }
    return grupos;
  }

  Duration _calcularTempoTotal(List<RegistroPonto> registrosDoDia) {
    if (registrosDoDia.length < 2) return Duration.zero;

    Duration total = Duration.zero;
    DateTime? entrada;

    for (final registro in registrosDoDia) {
      if (registro.isEntrada) {
        entrada = registro.dataHora;
      } else if (entrada != null) {
        total += registro.dataHora.difference(entrada);
        entrada = null;
      }
    }
    return total;
  }

  String _formatarData(DateTime data) {
    final dias = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    final meses = ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];
    return '${dias[data.weekday - 1]}, ${data.day} ${meses[data.month - 1]} ${data.year}';
  }

  String _formatarHora(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatarDuracao(Duration duracao) {
    if (duracao == Duration.zero) return '0h 0m';
    final horas = duracao.inHours;
    final minutos = duracao.inMinutes % 60;
    return '${horas}h ${minutos}m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _registros.isEmpty
              ? const Center(child: Text('Nenhum registro encontrado'))
              : RefreshIndicator(
                  onRefresh: _carregarRegistros,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _registrosAgrupados.length,
                    itemBuilder: (context, index) {
                      final data = _registrosAgrupados.keys.toList()[index];
                      final registrosDoDia = _registrosAgrupados[data]!;
                      final tempoTotal = _calcularTempoTotal(registrosDoDia);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _formatarData(data),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _formatarDuracao(tempoTotal),
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: registrosDoDia.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, i) {
                                final registro = registrosDoDia[i];
                                return ListTile(
                                  leading: Icon(
                                    registro.isEntrada
                                        ? Icons.login
                                        : Icons.logout,
                                    color: registro.isEntrada
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                  title:
                                      Text(registro.isEntrada ? 'Entrada' : 'Saída'),
                                  trailing: Text(
                                    _formatarHora(registro.dataHora),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
