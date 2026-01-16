import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

void main() {
  runApp(const SolarApp());
}

class SolarApp extends StatelessWidget {
  const SolarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculadora Solar Pro',
      theme: ThemeData(
        primarySwatch: Colors.orange,
        useMaterial3: false,
      ),
      home: const CalculadoraPage(),
    );
  }
}

class CalculadoraPage extends StatefulWidget {
  const CalculadoraPage({super.key});

  @override
  State<CalculadoraPage> createState() => _CalculadoraPageState();
}

class _CalculadoraPageState extends State<CalculadoraPage> {
  // --- VARIÁVEIS ---
  final TextEditingController _consumoController = TextEditingController();
  
  // Agora temos dois mapas de dados
  Map<String, dynamic> _dadosIdeal = {};       // Plano Inclinado
  Map<String, dynamic> _dadosConservador = {}; // Global Horizontal
  
  bool _carregando = true;

  // Seleções
  String? _estadoSelecionado;
  String? _cidadeSelecionada;
  String _tipoCenario = "Ideal"; // "Ideal" ou "Conservador"
  
  String _resultado = "";

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  // Carrega OS DOIS arquivos de uma vez
  Future<void> _carregarDados() async {
    try {
      // Carrega base Ideal
      final String jsonIdeal = await rootBundle.loadString('assets/dadossolar.json');
      _dadosIdeal = jsonDecode(jsonIdeal);

      // Carrega base Conservadora
      final String jsonConservador = await rootBundle.loadString('assets/dadosglobalsolar.json');
      _dadosConservador = jsonDecode(jsonConservador);
      
      setState(() {
        _carregando = false;
      });
    } catch (e) {
      setState(() {
        _resultado = "Erro ao carregar bases de dados: $e";
        _carregando = false;
      });
    }
  }

  void _calcular() {
    if (_consumoController.text.isEmpty || _cidadeSelecionada == null || _estadoSelecionado == null) {
      setState(() {
        _resultado = "Preencha o consumo, estado e cidade.";
      });
      return;
    }

    double consumo = double.tryParse(_consumoController.text.replaceAll(',', '.')) ?? 0;
    
    // DECISÃO DO CENÁRIO:
    // Escolhe qual mapa usar baseado na seleção do usuário
    Map<String, dynamic> baseEscolhida = (_tipoCenario == "Ideal") ? _dadosIdeal : _dadosConservador;

    // Recupera irradiação (com segurança de tipo)
    var valorIrradiacao = baseEscolhida[_estadoSelecionado][_cidadeSelecionada];
    
    // Se a cidade não existir na outra base (raro, mas possível), evita crash
    if (valorIrradiacao == null) {
       setState(() {
        _resultado = "Dados não encontrados para esta cidade neste cenário.";
      });
      return;
    }

    double irradiacao = (valorIrradiacao is int) ? valorIrradiacao.toDouble() : valorIrradiacao;
    
    double potModulo = 450;
    double eficiencia = 0.80; 

    // Matemática
    double energiaPorModulo = (potModulo * irradiacao * 30 * eficiencia) / 1000;
    int qtdModulos = (consumo / energiaPorModulo).ceil();
    double potSistema = (qtdModulos * potModulo) / 1000;
    double geracaoEstimada = potSistema * irradiacao * 30 * eficiencia;

    setState(() {
      _resultado = """
RELATÓRIO ($_tipoCenario)
$_cidadeSelecionada - $_estadoSelecionado
Irradiação usada: $irradiacao HSP
--------------------------------
Módulos Necessários: $qtdModulos un.
Potência do Sistema: ${potSistema.toStringAsFixed(2)} kWp
Geração Estimada: ${geracaoEstimada.toStringAsFixed(2)} kWh
      """;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Usa a base Ideal para listar Estados/Cidades (assumindo que as cidades são as mesmas nas duas bases)
    final listaEstados = _dadosIdeal.keys.toList()..sort();

    List<String> listaCidades = [];
    if (_estadoSelecionado != null) {
      final mapCidades = _dadosIdeal[_estadoSelecionado] as Map<String, dynamic>;
      listaCidades = mapCidades.keys.toList();
      listaCidades.sort();
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Calculadora Solar Pro")),
      body: _carregando 
        ? const Center(child: CircularProgressIndicator()) 
        : Padding(
          padding: const EdgeInsets.all(20.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Input Consumo
                TextField(
                  controller: _consumoController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Consumo Mensal (kWh)",
                    border: OutlineInputBorder(),
                    suffixText: "kWh"
                  ),
                ),
                const SizedBox(height: 20),

                // SELETOR DE CENÁRIO (Radio Buttons lado a lado)
                Text("Cenário de Cálculo:", style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text("Ideal"),
                        subtitle: const Text("(Plano Inclinado)"),
                        value: "Ideal",
                        groupValue: _tipoCenario,
                        onChanged: (value) {
                          setState(() {
                            _tipoCenario = value!;
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<String>(
                        title: const Text("Conservador"),
                        subtitle: const Text("(Global Horiz.)"),
                        value: "Conservador",
                        groupValue: _tipoCenario,
                        onChanged: (value) {
                          setState(() {
                            _tipoCenario = value!;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 10),

                // Dropdown ESTADO
                DropdownButtonFormField<String>(
                  value: _estadoSelecionado,
                  hint: const Text("Selecione o Estado"),
                  isExpanded: true,
                  items: listaEstados.map((estado) {
                    return DropdownMenuItem(value: estado, child: Text(estado));
                  }).toList(),
                  onChanged: (novoEstado) {
                    setState(() {
                      _estadoSelecionado = novoEstado;
                      _cidadeSelecionada = null;
                    });
                  },
                ),
                const SizedBox(height: 20),

                // Dropdown CIDADE
                DropdownButtonFormField<String>(
                  value: _cidadeSelecionada,
                  hint: const Text("Selecione a Cidade"),
                  isExpanded: true,
                  items: listaCidades.isEmpty 
                      ? [] 
                      : listaCidades.map<DropdownMenuItem<String>>((String cidade) {
                          return DropdownMenuItem<String>(
                            value: cidade, 
                            child: Text(cidade)
                          );
                      }).toList(),
                  onChanged: _estadoSelecionado == null ? null : (novaCidade) {
                    setState(() {
                      _cidadeSelecionada = novaCidade;
                    });
                  },
                ),
                
                const SizedBox(height: 30),
                
                ElevatedButton(
                  onPressed: _calcular,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    textStyle: const TextStyle(fontSize: 18)
                  ),
                  child: const Text("CALCULAR PROJETO"),
                ),
                
                const SizedBox(height: 30),
                
                if (_resultado.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: _tipoCenario == "Ideal" ? Colors.green.shade50 : Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _tipoCenario == "Ideal" ? Colors.green.shade200 : Colors.orange.shade200
                      )
                    ),
                    child: Text(
                      _resultado,
                      style: const TextStyle(fontSize: 16, fontFamily: 'monospace'),
                    ),
                  ),
              ],
            ),
          ),
        ),
    );
  }
}