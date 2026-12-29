import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  runApp(const YaApp());
}

String reais(double v) {
  return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(v);
}

double lerValor(String t) {
  if (t.trim().isEmpty) {
    return 0;
  }
  return double.tryParse(t.replaceAll('.', '').replaceAll(',', '.').trim()) ?? 0;
}

String soDigitos(String t) {
  return t.replaceAll(RegExp(r'[^0-9]'), '');
}

String formatarCelular(String t) {
  String d = soDigitos(t);
  if (d.length > 11) {
    d = d.substring(0, 11);
  }
  if (d.isEmpty) {
    return '';
  }
  if (d.length <= 2) {
    return '($d';
  }
  if (d.length <= 6) {
    return '(${d.substring(0, 2)}) ${d.substring(2)}';
  }
  if (d.length <= 10) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
  }
  return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
}

class FormatadorReais extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String digitos = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitos.isEmpty) {
      return const TextEditingValue(text: '');
    }
    digitos = digitos.replaceFirst(RegExp(r'^0+'), '');
    if (digitos.isEmpty) {
      digitos = '0';
    }
    while (digitos.length < 3) {
      digitos = '0$digitos';
    }
    final String reaisParte = digitos.substring(0, digitos.length - 2);
    final String centavos = digitos.substring(digitos.length - 2);
    String reaisFormatado = '';
    int contador = 0;
    for (int i = reaisParte.length - 1; i >= 0; i--) {
      reaisFormatado = reaisParte[i] + reaisFormatado;
      contador++;
      if (contador == 3 && i != 0) {
        reaisFormatado = '.$reaisFormatado';
        contador = 0;
      }
    }
    final String texto = '$reaisFormatado,$centavos';
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}

const Color rosaFundo = Color(0xFFFFF6F8);
const Color rosaCard = Color(0xFFFDECF0);
const Color rose = Color(0xFFF8BBD0);
const Color roseEscuro = Color(0xFFAD1457);
const Color dourado = Color(0xFFD4A98A);
const Color textoEscuro = Color(0xFF3E2A28);
const Color verde = Color(0xFF1A9E6B);

class Produto {
  String id;
  String nome;
  double custo;
  double preco;
  int qtd;
  int minimo;
  String tipo;
  double valorCaixa;
  int unidadesPorCaixa;

  Produto({
    required this.id,
    required this.nome,
    required this.custo,
    required this.preco,
    required this.qtd,
    this.minimo = 1,
    this.tipo = 'unidade',
    this.valorCaixa = 0,
    this.unidadesPorCaixa = 12,
  });

  bool get baixo => qtd <= minimo && qtd > 0;
  bool get esgotado => qtd <= 0;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'custo': custo,
      'preco': preco,
      'qtd': qtd,
      'minimo': minimo,
      'tipo': tipo,
      'valorCaixa': valorCaixa,
      'unidadesPorCaixa': unidadesPorCaixa,
    };
  }

  factory Produto.fromJson(Map<String, dynamic> j) {
    return Produto(
      id: j['id'] ?? '',
      nome: j['nome'] ?? '',
      custo: (j['custo'] as num).toDouble(),
      preco: (j['preco'] as num).toDouble(),
      qtd: j['qtd'] ?? 0,
      minimo: j['minimo'] ?? 1,
      tipo: j['tipo'] ?? 'unidade',
      valorCaixa: (j['valorCaixa'] as num?)?.toDouble() ?? 0,
      unidadesPorCaixa: j['unidadesPorCaixa'] ?? 12,
    );
  }
}

class Cliente {
  String id;
  String nome;
  String cidade;
  String endereco;
  String celular;
  String numero;

  Cliente({
    required this.id,
    required this.nome,
    required this.cidade,
    required this.endereco,
    required this.celular,
    this.numero = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'cidade': cidade,
      'endereco': endereco,
      'celular': celular,
      'numero': numero,
    };
  }

  factory Cliente.fromJson(Map<String, dynamic> j) {
    return Cliente(
      id: j['id'] ?? '',
      nome: j['nome'] ?? '',
      cidade: j['cidade'] ?? '',
      endereco: j['endereco'] ?? '',
      celular: j['celular'] ?? '',
      numero: j['numero'] ?? '',
    );
  }
}

class ItemVenda {
  final String produto;
  final int qtd;
  final double preco;
  final double custo;

  ItemVenda(this.produto, this.qtd, this.preco, this.custo);

  Map<String, dynamic> toJson() {
    return {
      'produto': produto,
      'qtd': qtd,
      'preco': preco,
      'custo': custo,
    };
  }

  factory ItemVenda.fromJson(Map<String, dynamic> j) {
    return ItemVenda(
      j['produto'],
      j['qtd'] ?? 0,
      (j['preco'] as num).toDouble(),
      (j['custo'] as num).toDouble(),
    );
  }
}

class Venda {
  final String id;
  final String cliente;
  final DateTime data;
  final List<ItemVenda> itens;
  final String pagamento;
  final double taxa;
  final int parcelas;

  Venda({
    required this.id,
    required this.data,
    required this.itens,
    required this.pagamento,
    required this.taxa,
    this.parcelas = 1,
    this.cliente = '',
  });

  double get total {
    double soma = 0;
    for (final i in itens) {
      soma += i.preco * i.qtd;
    }
    return soma;
  }

  double get custoTotal {
    double soma = 0;
    for (final i in itens) {
      soma += i.custo * i.qtd;
    }
    return soma;
  }

  double get lucro => total - custoTotal - taxa;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'data': data.toIso8601String(),
      'itens': itens.map((e) => e.toJson()).toList(),
      'pagamento': pagamento,
      'taxa': taxa,
      'parcelas': parcelas,
      'cliente': cliente,
    };
  }

  factory Venda.fromJson(Map<String, dynamic> j) {
    return Venda(
      id: j['id'] ?? '',
      data: DateTime.parse(j['data']),
      itens: (j['itens'] as List).map((e) => ItemVenda.fromJson(e)).toList(),
      pagamento: j['pagamento'] ?? 'Pix',
      taxa: (j['taxa'] as num).toDouble(),
      parcelas: j['parcelas'] ?? 1,
      cliente: j['cliente'] ?? '',
    );
  }
}

class ProdutoDevedor {
  String nome;
  int qtd;
  double valor;

  ProdutoDevedor({
    required this.nome,
    required this.qtd,
    required this.valor,
  });

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'qtd': qtd,
      'valor': valor,
    };
  }

  factory ProdutoDevedor.fromJson(Map<String, dynamic> j) {
    return ProdutoDevedor(
      nome: j['nome'],
      qtd: j['qtd'],
      valor: (j['valor'] as num).toDouble(),
    );
  }
}

class Devedor {
  String nome;
  String cidade;
  String endereco;
  String telefone;
  String data;
  bool pago;
  String pagamento;
  int parcelas;
  List<ProdutoDevedor> produtos;

  Devedor({
    required this.nome,
    required this.cidade,
    required this.endereco,
    required this.telefone,
    required this.data,
    this.pago = false,
    this.pagamento = 'Pix',
    this.parcelas = 1,
    required this.produtos,
  });

  double get total {
    double soma = 0;
    for (final p in produtos) {
      soma += p.qtd * p.valor;
    }
    return soma;
  }

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'cidade': cidade,
      'endereco': endereco,
      'telefone': telefone,
      'data': data,
      'pago': pago,
      'pagamento': pagamento,
      'parcelas': parcelas,
      'produtos': produtos.map((e) => e.toJson()).toList(),
    };
  }

  factory Devedor.fromJson(Map<String, dynamic> j) {
    return Devedor(
      nome: j['nome'],
      cidade: j['cidade'],
      endereco: j['endereco'],
      telefone: j['telefone'],
      data: j['data'],
      pago: j['pago'] ?? false,
      pagamento: j['pagamento'] ?? 'Pix',
      parcelas: j['parcelas'] ?? 1,
      produtos: (j['produtos'] as List)
          .map((e) => ProdutoDevedor.fromJson(e))
          .toList(),
    );
  }
}

class Reserva {
  String clienteId;
  String clienteNome;
  String produtoId;
  String produtoNome;
  int qtd;
  String data;

  Reserva({
    required this.clienteId,
    required this.clienteNome,
    required this.produtoId,
    required this.produtoNome,
    required this.qtd,
    required this.data,
  });

  Map<String, dynamic> toJson() {
    return {
      'clienteId': clienteId,
      'clienteNome': clienteNome,
      'produtoId': produtoId,
      'produtoNome': produtoNome,
      'qtd': qtd,
      'data': data,
    };
  }

  factory Reserva.fromJson(Map<String, dynamic> j) {
    return Reserva(
      clienteId: j['clienteId'] ?? '',
      clienteNome: j['clienteNome'] ?? '',
      produtoId: j['produtoId'] ?? '',
      produtoNome: j['produtoNome'] ?? '',
      qtd: j['qtd'] ?? 0,
      data: j['data'] ?? '',
    );
  }
}

class YaApp extends StatelessWidget {
  const YaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YA Essence App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: rosaFundo,
        colorScheme: ColorScheme.fromSeed(seedColor: rose, primary: roseEscuro),
        appBarTheme: const AppBarTheme(
          backgroundColor: rosaFundo,
          foregroundColor: textoEscuro,
          elevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: Colors.grey.shade100),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: roseEscuro,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          ),
        ),
      ),
      home: const TelaSplash(),
    );
  }
}

class TelaSplash extends StatefulWidget {
  const TelaSplash({super.key});

  @override
  State<TelaSplash> createState() => _SplashState();
}

class _SplashState extends State<TelaSplash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const TelaBoasVindas()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: rosaFundo,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: dourado, width: 3),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/logo.png',
                  width: 140,
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) {
                    return Container(
                      width: 140,
                      height: 140,
                      color: rosaCard,
                      child: const Center(
                        child: Text(
                          'YA',
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: roseEscuro,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'YA Essence',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
            ),
            const Text(
              'Seu app de vendas',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class TelaBoasVindas extends StatelessWidget {
  const TelaBoasVindas({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              const Text(
                'Olá, Laninha 💖',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tudo do site, com cara de app',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const HomeApp()),
                    );
                  },
                  icon: const Icon(Icons.waving_hand),
                  label: const Text(
                    'Entrar',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Devedor • Reserva • Estoque mínimo • Relatório • Precificação',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeApp extends StatefulWidget {
  const HomeApp({super.key});

  @override
  State<HomeApp> createState() => _HomeAppState();
}

class _HomeAppState extends State<HomeApp> {
  List<Produto> produtos = [];
  List<Venda> vendas = [];
  List<Devedor> devedores = [];
  List<Cliente> clientes = [];
  List<Reserva> reservas = [];
  Cliente? clienteSel;
  Map<String, int> carrinho = {};
  int aba = 0;
  int abaCliente = 0;
  String busca = '';
  String buscaCliente = '';
  bool carregando = true;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    setState(() {
      final String? sp = p.getString('produtos_v2');
      if (sp != null) {
        produtos = (jsonDecode(sp) as List)
            .map((e) => Produto.fromJson(e))
            .toList();
      }
      final String? sv = p.getString('vendas_v2');
      if (sv != null) {
        vendas =
            (jsonDecode(sv) as List).map((e) => Venda.fromJson(e)).toList();
      }
      final String? sd = p.getString('devedores_v2');
      if (sd != null) {
        devedores = (jsonDecode(sd) as List)
            .map((e) => Devedor.fromJson(e))
            .toList();
      }
      final String? sc = p.getString('clientes_v2');
      if (sc != null) {
        clientes = (jsonDecode(sc) as List)
            .map((e) => Cliente.fromJson(e))
            .toList();
      }
      final String? sr = p.getString('reservas_v2');
      if (sr != null) {
        reservas = (jsonDecode(sr) as List)
            .map((e) => Reserva.fromJson(e))
            .toList();
      }
      carregando = false;
    });
  }

  Future<void> salvar() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setString(
      'produtos_v2',
      jsonEncode(produtos.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      'vendas_v2',
      jsonEncode(vendas.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      'devedores_v2',
      jsonEncode(devedores.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      'clientes_v2',
      jsonEncode(clientes.map((e) => e.toJson()).toList()),
    );
    await p.setString(
      'reservas_v2',
      jsonEncode(reservas.map((e) => e.toJson()).toList()),
    );
  }

  void msg(String t) {
    final OverlayState o = Overlay.of(context);
    late OverlayEntry e;
    e = OverlayEntry(
      builder: (_) {
        return Positioned(
          top: 16,
          right: 16,
          left: 16,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: textoEscuro,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    o.insert(e);
    Future.delayed(const Duration(seconds: 2), () => e.remove());
  }

  Future<bool> confirmarExcluir(String titulo, String texto) async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.warning_amber, color: Colors.red),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(titulo)),
            ],
          ),
          content: Text(texto),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Sim, excluir'),
            ),
          ],
        );
      },
    );
    return confirmar ?? false;
  }

  Produto? prodPorId(String id) {
    try {
      return produtos.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }

  double get totalCarrinho {
    double soma = 0;
    carrinho.forEach((String id, int qtd) {
      final Produto? pr = prodPorId(id);
      if (pr != null) {
        soma += pr.preco * qtd;
      }
    });
    return soma;
  }

  int get qtdCarrinho {
    int soma = 0;
    for (final int q in carrinho.values) {
      soma += q;
    }
    return soma;
  }

  List<Produto> get baixoEstoque {
    return produtos.where((p) => p.baixo || p.esgotado).toList();
  }

  void ir(int i) {
    setState(() {
      aba = i;
    });
  }

  String parcelaValor(double total, int parcelas) {
    if (parcelas <= 0) {
      return reais(total);
    }
    return reais(total / parcelas);
  }

  void formCliente({Cliente? editar}) {
    final TextEditingController n =
        TextEditingController(text: editar?.nome ?? '');
    final TextEditingController cid =
        TextEditingController(text: editar?.cidade ?? '');
    final TextEditingController e =
        TextEditingController(text: editar?.endereco ?? '');
    final TextEditingController num =
        TextEditingController(text: editar?.numero ?? '');
    final TextEditingController c =
        TextEditingController(text: editar?.celular ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  editar == null ? 'Nova Cliente' : 'Editar Cliente',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: n,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nome *',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: cid,
                  decoration: const InputDecoration(
                    labelText: 'Cidade *',
                    prefixIcon: Icon(Icons.location_city),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: e,
                  decoration: const InputDecoration(
                    labelText: 'Endereço *',
                    prefixIcon: Icon(Icons.home),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: num,
                  decoration: const InputDecoration(
                    labelText: 'Número',
                    prefixIcon: Icon(Icons.tag),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Celular *',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  onChanged: (String v) {
                    final String f = formatarCelular(v);
                    if (f != v) {
                      c.text = f;
                      c.selection = TextSelection.fromPosition(
                        TextPosition(offset: f.length),
                      );
                    }
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (n.text.trim().isEmpty ||
                          cid.text.trim().isEmpty ||
                          e.text.trim().isEmpty) {
                        msg('Preencha nome, cidade e endereço!');
                        return;
                      }
                      final Cliente novo = Cliente(
                        id: editar?.id ??
                            DateTime.now().millisecondsSinceEpoch.toString(),
                        nome: n.text.trim(),
                        cidade: cid.text.trim(),
                        endereco: e.text.trim(),
                        celular: formatarCelular(c.text),
                        numero: num.text.trim(),
                      );
                      setState(() {
                        if (editar == null) {
                          clientes.add(novo);
                        } else {
                          editar.nome = novo.nome;
                          editar.cidade = novo.cidade;
                          editar.endereco = novo.endereco;
                          editar.celular = novo.celular;
                          editar.numero = novo.numero;
                        }
                      });
                      salvar();
                      Navigator.pop(ctx);
                      msg('Cliente salva!');
                    },
                    child: const Text('Salvar Cliente'),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  void selecionarCliente() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return Container(
          constraints: const BoxConstraints(maxHeight: 600),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Vender para quem?',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: clientes.isEmpty
                    ? const Center(child: Text('Nenhuma cliente ainda'))
                    : ListView.builder(
                        itemCount: clientes.length,
                        itemBuilder: (_, int i) {
                          final Cliente cl = clientes[i];
                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: rosaCard,
                                child: Icon(Icons.person, color: roseEscuro),
                              ),
                              title: Text(
                                cl.nome,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text('${cl.cidade} - ${cl.celular}'),
                              onTap: () {
                                setState(() {
                                  clienteSel = cl;
                                });
                                Navigator.pop(ctx);
                                msg('Vai vender para: ${cl.nome}');
                              },
                            ),
                          );
                        },
                      ),
              ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    formCliente();
                  },
                  icon: const Icon(Icons.person_add),
                  label: const Text('Cadastrar nova cliente'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void addCarrinho(Produto p) {
    if (clienteSel == null) {
      msg('Pra quem vai vender?');
      selecionarCliente();
      return;
    }
    final int atual = carrinho[p.id] ?? 0;
    if (atual >= p.qtd) {
      msg('Só tem ${p.qtd} de ${p.nome}');
      return;
    }
    setState(() {
      carrinho[p.id] = atual + 1;
    });
  }

  void removerCarrinho(Produto p) {
    final int atual = carrinho[p.id] ?? 0;
    if (atual <= 1) {
      carrinho.remove(p.id);
    } else {
      carrinho[p.id] = atual - 1;
    }
    setState(() {});
  }

  void finalizarVenda() {
    if (carrinho.isEmpty) {
      return;
    }
    String forma = 'Pix';
    int parcelas = 1;
    final TextEditingController taxaCtl = TextEditingController();
    final TextEditingController parcelasDigitadaCtl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, StateSetter setD) {
            final bool comTaxa = forma == 'Debito' || forma == 'Credito';
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx2).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Finalizar venda',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: rosaCard,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$qtdCarrinho item(ns) - ${clienteSel?.nome ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            reais(totalCarrinho),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: roseEscuro,
                            ),
                          ),
                          const SizedBox(height: 12),
                          for (final MapEntry<String, int> entry
                              in carrinho.entries)
                            Builder(
                              builder: (_) {
                                final Produto? pr = prodPorId(entry.key);
                                if (pr == null) {
                                  return const SizedBox();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${pr.nome} - ${reais(pr.preco)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          setState(() {
                                            removerCarrinho(pr);
                                          });
                                          setD(() {});
                                        },
                                        child: Container(
                                          width: 30,
                                          height: 30,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.remove,
                                            color: roseEscuro,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        child: Text(
                                          '${entry.value}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          if (entry.value < pr.qtd) {
                                            setState(() {
                                              carrinho[pr.id] =
                                                  entry.value + 1;
                                            });
                                            setD(() {});
                                          } else {
                                            msg('Só tem ${pr.qtd} de ${pr.nome}');
                                          }
                                        },
                                        child: Container(
                                          width: 30,
                                          height: 30,
                                          decoration: const BoxDecoration(
                                            color: roseEscuro,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.add,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Como pagou?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['Pix', 'Dinheiro', 'Debito', 'Credito']
                          .map((String f) {
                        return ChoiceChip(
                          label: Text(f),
                          selected: forma == f,
                          selectedColor: rose,
                          onSelected: (_) {
                            setD(() {
                              forma = f;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    if (comTaxa) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: taxaCtl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FormatadorReais()],
                        decoration: const InputDecoration(
                          labelText: 'Taxa maquininha (%)',
                          prefixIcon: Icon(Icons.percent),
                        ),
                      ),
                    ],
                    if (forma == 'Credito') ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Parcelas',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [1, 2, 3, 6, 12].map((int n) {
                          final bool ativo = parcelas == n &&
                              parcelasDigitadaCtl.text.trim().isEmpty;
                          return ChoiceChip(
                            label: Text('${n}x'),
                            selected: ativo,
                            selectedColor: rose,
                            onSelected: (_) {
                              setD(() {
                                parcelas = n;
                                parcelasDigitadaCtl.clear();
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: parcelasDigitadaCtl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.edit, color: roseEscuro),
                          hintText: 'Ou digite quantas vezes, ex: 5',
                          labelText: 'Digite quantas parcelas',
                        ),
                        onChanged: (_) => setD(() {}),
                      ),
                      if (parcelasDigitadaCtl.text.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Vai ficar ${(int.tryParse(parcelasDigitadaCtl.text) ?? 1)}x de ${reais(totalCarrinho / (int.tryParse(parcelasDigitadaCtl.text) ?? 1))}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: roseEscuro,
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: () {
                          final double pct =
                              comTaxa ? lerValor(taxaCtl.text) : 0;
                          final double taxa = totalCarrinho * pct / 100;
                          final int parcelasFinal =
                              parcelasDigitadaCtl.text.trim().isNotEmpty
                                  ? (int.tryParse(parcelasDigitadaCtl.text) ??
                                      parcelas)
                                  : parcelas;
                          final List<ItemVenda> itens =
                              carrinho.entries.map((e) {
                            final Produto pr = prodPorId(e.key)!;
                            return ItemVenda(pr.nome, e.value, pr.preco, pr.custo);
                          }).toList();
                          final String nomeC = clienteSel!.nome;
                          setState(() {
                            vendas.add(
                              Venda(
                                id: DateTime.now().millisecondsSinceEpoch
                                    .toString(),
                                data: DateTime.now(),
                                itens: itens,
                                pagamento: forma,
                                taxa: taxa,
                                parcelas:
                                    forma == 'Credito' ? parcelasFinal : 1,
                                cliente: nomeC,
                              ),
                            );
                            carrinho.forEach((String id, int q) {
                              final Produto? pr = prodPorId(id);
                              if (pr != null) {
                                pr.qtd -= q;
                              }
                            });
                            carrinho.clear();
                          });
                          salvar();
                          Navigator.pop(ctx2);
                          msg('Venda pra $nomeC feita!');
                          setState(() {
                            aba = 0;
                          });
                        },
                        icon: const Icon(Icons.check_circle),
                        label: Text('Confirmar - ${reais(totalCarrinho)}'),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void formDevedor({Devedor? editar, int? index}) {
    final TextEditingController n =
        TextEditingController(text: editar?.nome ?? '');
    final TextEditingController cid =
        TextEditingController(text: editar?.cidade ?? '');
    final TextEditingController e =
        TextEditingController(text: editar?.endereco ?? '');
    final TextEditingController t =
        TextEditingController(text: editar?.telefone ?? '');
    List<ProdutoDevedor> prods = List.from(editar?.produtos ?? []);
    String pagamentoDevedor = editar?.pagamento ?? 'Pix';
    int parcelasSelecionada = editar?.parcelas ?? 1;
    final TextEditingController parcelasDigitadaCtl = TextEditingController(
      text: (editar != null &&
              ![1, 2, 3, 4, 5, 6, 10, 12].contains(editar.parcelas))
          ? '${editar.parcelas}'
          : '',
    );
    String prodSel = produtos.isNotEmpty ? produtos.first.nome : '';
    final TextEditingController qCtl = TextEditingController(text: '1');
    final TextEditingController vCtl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, StateSetter setD) {
            int parcelasFinal = parcelasDigitadaCtl.text.trim().isNotEmpty
                ? (int.tryParse(parcelasDigitadaCtl.text) ??
                    parcelasSelecionada)
                : parcelasSelecionada;
            double totalDevedor = 0;
            for (final ProdutoDevedor p in prods) {
              totalDevedor += p.qtd * p.valor;
            }
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx2).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: rosaCard,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.person_add,
                            color: roseEscuro,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          editar == null ? 'Novo Devedor' : 'Editar Devedor',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: n,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.person, color: roseEscuro),
                        hintText: 'Nome',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: cid,
                      decoration: const InputDecoration(
                        prefixIcon:
                            Icon(Icons.location_city, color: roseEscuro),
                        hintText: 'Cidade',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: e,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.home, color: roseEscuro),
                        hintText: 'Endereço',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: t,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly
                      ],
                      decoration: const InputDecoration(
                        prefixIcon:
                            Icon(Icons.phone_android, color: roseEscuro),
                        hintText: '(83) 99999-9999',
                      ),
                      onChanged: (String v) {
                        final String f = formatarCelular(v);
                        if (f != v) {
                          t.text = f;
                          t.selection = TextSelection.fromPosition(
                            TextPosition(offset: f.length),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '💳 Como ele vai pagar?',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['Pix', 'Dinheiro', 'Debito', 'Credito']
                          .map((String tipo) {
                        final bool ativo = pagamentoDevedor == tipo;
                        return InkWell(
                          onTap: () {
                            setD(() {
                              pagamentoDevedor = tipo;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: ativo ? rose : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ativo ? rose : Colors.grey.shade200,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (ativo)
                                  const Icon(
                                    Icons.check,
                                    size: 14,
                                    color: roseEscuro,
                                  ),
                                if (ativo) const SizedBox(width: 4),
                                Text(
                                  tipo,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: ativo ? roseEscuro : textoEscuro,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (pagamentoDevedor == 'Credito') ...[
                      const SizedBox(height: 18),
                      const Text(
                        'Dividir em quantas vezes?',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [1, 2, 3, 4, 5, 6, 10, 12].map((int x) {
                          final bool ativo = parcelasSelecionada == x &&
                              parcelasDigitadaCtl.text.trim().isEmpty;
                          return InkWell(
                            onTap: () {
                              setD(() {
                                parcelasSelecionada = x;
                                parcelasDigitadaCtl.clear();
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: ativo ? rose : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: ativo ? rose : Colors.grey.shade200,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (ativo)
                                    const Icon(
                                      Icons.check,
                                      size: 14,
                                      color: roseEscuro,
                                    ),
                                  if (ativo) const SizedBox(width: 4),
                                  Text(
                                    '${x}x',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: ativo ? roseEscuro : textoEscuro,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: parcelasDigitadaCtl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.edit, color: roseEscuro),
                          hintText: 'Ou digite quantas vezes',
                        ),
                        onChanged: (_) => setD(() {}),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (prods.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: rosaCard,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final ProdutoDevedor p in prods)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${p.qtd}x ${p.nome} - ${reais(p.qtd * p.valor)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        setD(() {
                                          prods.remove(p);
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            const Divider(),
                            Text(
                              'Total: ${reais(totalDevedor)} • ${pagamentoDevedor == 'Credito' ? '$parcelasFinal x de ${parcelaValor(totalDevedor, parcelasFinal)}' : 'à vista'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: roseEscuro,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (prods.isNotEmpty) const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: () {
                          showModalBottomSheet(
                            context: ctx2,
                            isScrollControlled: true,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(28),
                              ),
                            ),
                            builder: (BuildContext ctx3) {
                              return StatefulBuilder(
                                builder: (
                                  BuildContext ctx4,
                                  StateSetter setD2,
                                ) {
                                  Produto? pSel;
                                  try {
                                    pSel = produtos.firstWhere(
                                      (p) => p.nome == prodSel,
                                    );
                                  } catch (_) {
                                    pSel = null;
                                  }
                                  if (vCtl.text.isEmpty && pSel != null) {
                                    vCtl.text = pSel.preco
                                        .toStringAsFixed(2)
                                        .replaceAll('.', ',');
                                  }
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: MediaQuery.of(
                                        ctx4,
                                      ).viewInsets.bottom,
                                      left: 20,
                                      right: 20,
                                      top: 20,
                                    ),
                                    child: SingleChildScrollView(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Qual produto ele está devendo?',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          if (produtos.isEmpty)
                                            const Text(
                                              '⚠️ Nenhum produto no estoque!\nCadastre no Estoque primeiro!',
                                              style: TextStyle(
                                                color: Colors.red,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          if (produtos.isNotEmpty &&
                                              produtos
                                                  .where((p) => p.qtd > 0)
                                                  .isEmpty)
                                            Container(
                                              width: double.infinity,
                                              padding:
                                                  const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color:
                                                    const Color(0xFFFFEBEE),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: const Text(
                                                '⚠️ Estoque zerado!\nNão é possível selecionar nenhum produto, não tem mais no estoque!',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          if (produtos.isNotEmpty)
                                            DropdownButtonFormField<String>(
                                              value: produtos.any(
                                                (p) => p.nome == prodSel,
                                              )
                                                  ? prodSel
                                                  : produtos.first.nome,
                                              decoration:
                                                  const InputDecoration(
                                                labelText:
                                                    'Selecione o produto',
                                              ),
                                              items: produtos
                                                  .where((p) => p.qtd > 0)
                                                  .map(
                                                    (Produto p) =>
                                                        DropdownMenuItem(
                                                      value: p.nome,
                                                      child: Text(
                                                        '${p.nome} - Tem ${p.qtd} no estoque - ${reais(p.preco)}',
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                              onChanged: (String? v) {
                                                setD2(() {
                                                  prodSel = v!;
                                                  final Produto pp =
                                                      produtos.firstWhere(
                                                    (p) => p.nome == prodSel,
                                                  );
                                                  vCtl.text = pp.preco
                                                      .toStringAsFixed(2)
                                                      .replaceAll('.', ',');
                                                });
                                              },
                                            ),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: TextField(
                                                  controller: qCtl,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  decoration:
                                                      const InputDecoration(
                                                    labelText: 'Qtd',
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: TextField(
                                                  controller: vCtl,
                                                  keyboardType:
                                                      const TextInputType
                                                          .numberWithOptions(
                                                    decimal: true,
                                                  ),
                                                  inputFormatters: [
                                                    FormatadorReais()
                                                  ],
                                                  decoration:
                                                      const InputDecoration(
                                                    labelText: 'Valor cada',
                                                    prefixText: 'R\$ ',
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 20),
                                          SizedBox(
                                            width: double.infinity,
                                            height: 50,
                                            child: FilledButton(
                                              onPressed: () {
                                                final Produto pReal =
                                                    produtos.firstWhere(
                                                  (p) => p.nome == prodSel,
                                                );
                                                if (pReal.qtd <= 0) {
                                                  msg(
                                                    'Não é possível selecionar ${pReal.nome}, não tem mais no estoque!',
                                                  );
                                                  return;
                                                }
                                                setD(() {
                                                  prods.add(
                                                    ProdutoDevedor(
                                                      nome: prodSel,
                                                      qtd: int.tryParse(
                                                            qCtl.text,
                                                          ) ??
                                                          1,
                                                      valor:
                                                          lerValor(vCtl.text),
                                                    ),
                                                  );
                                                });
                                                vCtl.clear();
                                                qCtl.text = '1';
                                                Navigator.pop(ctx3);
                                              },
                                              child: const Text('Adicionar'),
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                        icon: const Icon(Icons.shopping_bag),
                        label: const Text('Adicionar Produtos'),
                        style: FilledButton.styleFrom(
                          backgroundColor: rose,
                          foregroundColor: roseEscuro,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            onPressed: () => Navigator.pop(ctx2),
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Cancelar'),
                            style: TextButton.styleFrom(
                              foregroundColor: roseEscuro,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              if (n.text.trim().isEmpty || prods.isEmpty) {
                                msg('Coloca nome e produto!');
                                return;
                              }
                              for (final ProdutoDevedor pd in prods) {
                                try {
                                  final Produto pReal =
                                      produtos.firstWhere(
                                    (p) => p.nome == pd.nome,
                                  );
                                  if (editar == null &&
                                      pd.qtd > pReal.qtd) {
                                    msg(
                                      'Só tem ${pReal.qtd} de ${pd.nome} no estoque!',
                                    );
                                    return;
                                  }
                                } catch (_) {}
                              }
                              if (editar != null) {
                                for (final ProdutoDevedor antigo
                                    in editar.produtos) {
                                  try {
                                    final Produto pAntigo =
                                        produtos.firstWhere(
                                      (p) => p.nome == antigo.nome,
                                    );
                                    pAntigo.qtd += antigo.qtd;
                                  } catch (_) {}
                                }
                              }
                              for (final ProdutoDevedor pd in prods) {
                                try {
                                  final Produto pReal = produtos.firstWhere(
                                    (p) => p.nome == pd.nome,
                                  );
                                  pReal.qtd -= pd.qtd;
                                } catch (_) {}
                              }
                              final Devedor novo = Devedor(
                                nome: n.text.trim(),
                                cidade: cid.text.trim(),
                                endereco: e.text.trim(),
                                telefone: formatarCelular(t.text),
                                data: editar?.data ??
                                    DateFormat(
                                      'dd/MM/yyyy',
                                    ).format(DateTime.now()),
                                pago: editar?.pago ?? false,
                                pagamento: pagamentoDevedor,
                                parcelas: pagamentoDevedor == 'Credito'
                                    ? parcelasFinal
                                    : 1,
                                produtos: prods,
                              );
                              setState(() {
                                if (editar == null) {
                                  devedores.add(novo);
                                } else {
                                  devedores[index!] = novo;
                                }
                              });
                              salvar();
                              Navigator.pop(ctx2);
                              msg('Devedor salvo!');
                            },
                            icon: const Icon(Icons.check_circle),
                            label: const Text('Salvar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: rose,
                              foregroundColor: roseEscuro,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void formReserva({Reserva? editar, int? index}) {
    final TextEditingController clienteCtl = TextEditingController(
      text: editar?.clienteNome ?? '',
    );
    final List<Produto> produtosComEstoque =
        produtos.where((p) => p.qtd > 0).toList();
    String produtoId = '';
    if (editar != null) {
      produtoId = editar.produtoId;
    } else if (produtosComEstoque.isNotEmpty) {
      produtoId = produtosComEstoque.first.id;
    }
    final TextEditingController qCtl = TextEditingController(
      text: editar != null ? '${editar.qtd}' : '1',
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, StateSetter setD) {
            Produto? produtoSelecionado;
            try {
              produtoSelecionado = produtos.firstWhere(
                (p) => p.id == produtoId,
              );
            } catch (_) {
              produtoSelecionado = null;
            }
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx2).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      editar == null ? 'Nova Reserva' : 'Editar Reserva',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pra quem é a reserva?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: clienteCtl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Digite o nome do cliente *',
                        prefixIcon: Icon(Icons.person),
                        hintText: 'Ex: Maria - digita que aparece!',
                      ),
                      onChanged: (_) => setD(() {}),
                    ),
                    const SizedBox(height: 8),
                    if (clienteCtl.text.trim().isNotEmpty)
                      Builder(
                        builder: (_) {
                          final List<Cliente> filtrados = clientes
                              .where(
                                (c) => c.nome.toLowerCase().contains(
                                  clienteCtl.text.trim().toLowerCase(),
                                ),
                              )
                              .toList();
                          if (filtrados.isEmpty) {
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Nenhuma cliente com "${clienteCtl.text}" - vai cadastrar como nova!',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          }
                          return Column(
                            children: filtrados.map((Cliente c) {
                              return Card(
                                margin: const EdgeInsets.only(bottom: 6),
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: rosaCard,
                                    child: Icon(
                                      Icons.person,
                                      color: roseEscuro,
                                    ),
                                  ),
                                  title: Text(
                                    c.nome,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text('${c.cidade} - ${c.celular}'),
                                  trailing: const Icon(
                                    Icons.check_circle,
                                    color: verde,
                                  ),
                                  onTap: () {
                                    setD(() {
                                      clienteCtl.text = c.nome;
                                    });
                                    msg('Cliente: ${c.nome}');
                                  },
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    if (clienteCtl.text.trim().isEmpty && clientes.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        children: clientes.take(5).map((Cliente c) {
                          return ActionChip(
                            label: Text(c.nome),
                            onPressed: () {
                              setD(() {
                                clienteCtl.text = c.nome;
                              });
                            },
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 16),
                    const Text(
                      'Qual produto quer reservar?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (produtos.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '⚠️ Nenhum produto no estoque!\nCadastre produto no Estoque primeiro!',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    if (produtos.isNotEmpty &&
                        produtosComEstoque.isEmpty &&
                        editar == null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '⚠️ Estoque zerado!\nNão tem como reservar nenhum produto agora.',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    if (produtosComEstoque.isNotEmpty || editar != null)
                      DropdownButtonFormField<String>(
                        value: produtos.any((p) => p.id == produtoId)
                            ? produtoId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Selecione o produto',
                        ),
                        items: (editar != null
                                ? produtos
                                : produtosComEstoque)
                            .map(
                              (Produto p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  '${p.nome} - Tem ${p.qtd} no estoque',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (String? v) {
                          setD(() {
                            produtoId = v!;
                          });
                        },
                      ),
                    if (produtoSelecionado != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Tem ${produtoSelecionado.qtd} desse produto no estoque',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Quantos quer reservar?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: qCtl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Digite a quantidade *',
                        prefixIcon: Icon(Icons.numbers),
                        hintText: 'Ex: 1',
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        onPressed: () {
                          if (clienteCtl.text.trim().isEmpty) {
                            msg('Digite o nome do cliente!');
                            return;
                          }
                          if (produtoId.isEmpty) {
                            msg('Não tem produto pra reservar!');
                            return;
                          }
                          final Produto pr = produtos.firstWhere(
                            (p) => p.id == produtoId,
                          );
                          final int q = int.tryParse(qCtl.text) ?? 0;
                          if (q <= 0) {
                            msg('Digite quantos quer reservar!');
                            return;
                          }
                          if (editar == null && pr.qtd <= 0) {
                            msg(
                              'Não é possível selecionar ${pr.nome}, não tem mais no estoque!',
                            );
                            return;
                          }
                          if (editar == null && q > pr.qtd) {
                            msg('Só tem ${pr.qtd} no estoque!');
                            return;
                          }
                          Cliente? clienteExistente;
                          try {
                            clienteExistente = clientes.firstWhere(
                              (c) =>
                                  c.nome.toLowerCase() ==
                                  clienteCtl.text.trim().toLowerCase(),
                            );
                          } catch (_) {
                            clienteExistente = null;
                          }
                          String clienteIdFinal = '';
                          String clienteNomeFinal = clienteCtl.text.trim();
                          if (clienteExistente != null) {
                            clienteIdFinal = clienteExistente.id;
                          } else {
                            clienteIdFinal = DateTime.now()
                                .millisecondsSinceEpoch
                                .toString();
                            clientes.add(
                              Cliente(
                                id: clienteIdFinal,
                                nome: clienteNomeFinal,
                                cidade: '',
                                endereco: '',
                                celular: '',
                              ),
                            );
                          }
                          setState(() {
                            if (editar == null) {
                              pr.qtd -= q;
                              reservas.add(
                                Reserva(
                                  clienteId: clienteIdFinal,
                                  clienteNome: clienteNomeFinal,
                                  produtoId: pr.id,
                                  produtoNome: pr.nome,
                                  qtd: q,
                                  data: DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(DateTime.now()),
                                ),
                              );
                            } else {
                              final Reserva antiga = reservas[index!];
                              final Produto? pAntiga = prodPorId(
                                antiga.produtoId,
                              );
                              if (pAntiga != null) {
                                pAntiga.qtd += antiga.qtd;
                              }
                              pr.qtd -= q;
                              reservas[index!] = Reserva(
                                clienteId: clienteIdFinal,
                                clienteNome: clienteNomeFinal,
                                produtoId: pr.id,
                                produtoNome: pr.nome,
                                qtd: q,
                                data: antiga.data,
                              );
                            }
                          });
                          salvar();
                          Navigator.pop(ctx2);
                          msg('Reserva salva!');
                        },
                        child: const Text('Salvar Reserva'),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void formProduto({Produto? editar}) {
    final TextEditingController nomeCtl =
        TextEditingController(text: editar?.nome ?? '');
    String tipo = editar?.tipo ?? 'unidade';
    final TextEditingController custoUnidadeCtl = TextEditingController(
      text: editar != null
          ? editar.custo.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    final TextEditingController valorCaixaCtl = TextEditingController(
      text: editar != null && editar.tipo == 'caixa'
          ? editar.valorCaixa.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    final TextEditingController unidadesCaixaCtl = TextEditingController(
      text: editar != null && editar.tipo == 'caixa'
          ? '${editar.unidadesPorCaixa}'
          : '12',
    );
    final TextEditingController qtdCtl = TextEditingController(text: '0');
    final TextEditingController precoCtl = TextEditingController(
      text: editar != null
          ? editar.preco.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    final TextEditingController minimoCtl = TextEditingController(
      text: editar != null ? '${editar.minimo}' : '1',
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, StateSetter setD) {
            final double custoUnidade = tipo == 'caixa'
                ? (lerValor(valorCaixaCtl.text) /
                    (int.tryParse(unidadesCaixaCtl.text) ?? 1))
                : lerValor(custoUnidadeCtl.text);
            final int qtdDigitada = int.tryParse(qtdCtl.text) ?? 0;
            final int unidadesPorCaixaAtual =
                int.tryParse(unidadesCaixaCtl.text) ?? 12;
            final int qtdNova = tipo == 'caixa'
                ? qtdDigitada * unidadesPorCaixaAtual
                : qtdDigitada;
            final double custoTotal = custoUnidade * qtdNova;
            final double valorCaixa = lerValor(valorCaixaCtl.text);
            final int unidadesPorCaixa =
                int.tryParse(unidadesCaixaCtl.text) ?? 12;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx2).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: rosaCard,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.spa,
                            color: roseEscuro,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          editar == null ? 'Novo produto' : 'Editar produto',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: dourado),
                      ),
                      child: Builder(
                        builder: (_) {
                          final double precoVenda = lerValor(precoCtl.text);
                          final double lucroUnidade =
                              precoVenda - custoUnidade;
                          final double totalVenda = precoVenda * qtdNova;
                          final double lucroTotal = lucroUnidade * qtdNova;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.lightbulb,
                                    color: Color(0xFF8D5A3B),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    editar == null
                                        ? '💡 Como funciona o cadastro:'
                                        : '✏️ Editando - como funciona:',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF8D5A3B),
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (editar != null) ...[
                                Text(
                                  '📦 Estoque atual: ${editar.qtd} unidades',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '💰 Custo atual: ${reais(editar.custo)} por unidade',
                                ),
                                Text('🏷️ Preço atual: ${reais(editar.preco)}'),
                                const SizedBox(height: 6),
                                const Text(
                                  '👉 Você só vai SOMAR a quantidade que digitar embaixo! Não vai zerar!',
                                  style: TextStyle(
                                    color: roseEscuro,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const Divider(height: 18),
                              ] else ...[
                                const Text(
                                  '👉 Quando você cadastrar, a quantidade que digitar vai pro estoque. Se editar depois, vai SOMAR, não vai zerar!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const Divider(height: 18),
                              ],
                              const Text(
                                '📝 EXEMPLO BEM DETALHADO:',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 6),
                              if (tipo == 'unidade') ...[
                                Text(
                                  '👥 Por Unidade: você pagou ${reais(custoUnidade)} em cada um',
                                ),
                                Text(
                                  '🏷️ Vai vender por ${reais(precoVenda)} cada um',
                                ),
                                Text(
                                  '✨ Lucro: ${reais(precoVenda)} - ${reais(custoUnidade)} = ${reais(lucroUnidade)} por unidade',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                              if (tipo == 'caixa') ...[
                                Text(
                                  '📦 Por Caixa: caixa de ${reais(valorCaixa)} com $unidadesPorCaixa unidades',
                                ),
                                Text(
                                  '💰 Custo por unidade: ${reais(valorCaixa)} / $unidadesPorCaixa = ${reais(custoUnidade)}',
                                ),
                                Text(
                                  '🏷️ Vai vender por ${reais(precoVenda)} cada um',
                                ),
                                Text(
                                  '✨ Lucro por unidade: ${reais(lucroUnidade)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                                Text(
                                  '📦 Venda da caixa toda: ${reais(precoVenda * unidadesPorCaixa)}',
                                ),
                                Text(
                                  '📦 Você digitou $qtdDigitada caixa(s) = $qtdNova unidades no estoque!',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: roseEscuro,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text('📦 Quantidade: $qtdNova unidades'),
                              Text(
                                '🧮 Custo total: ${reais(custoUnidade)} x $qtdNova = ${reais(custoTotal)}',
                              ),
                              Text(
                                '💵 Venda total: ${reais(precoVenda)} x $qtdNova = ${reais(totalVenda)}',
                              ),
                              Text(
                                '💚 Lucro total: ${reais(lucroTotal)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.green,
                                ),
                              ),
                              Text(
                                '✅ Vai ficar ${editar != null ? editar.qtd + qtdNova : qtdNova} unidades no estoque',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '🌸 Nome do produto',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nomeCtl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        prefixIcon:
                            Icon(Icons.local_florist, color: roseEscuro),
                        hintText: 'Ex: Perfume Quasar, Avon',
                      ),
                      onChanged: (_) => setD(() {}),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '👥 Como você quer cadastrar?',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setD(() {
                                tipo = 'unidade';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: tipo == 'unidade'
                                    ? const Color(0xFF8D5A3B)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: tipo == 'unidade'
                                      ? const Color(0xFF8D5A3B)
                                      : Colors.grey.shade200,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.spa,
                                    color: tipo == 'unidade'
                                        ? Colors.white
                                        : roseEscuro,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Por Unidade',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: tipo == 'unidade'
                                          ? Colors.white
                                          : textoEscuro,
                                    ),
                                  ),
                                  Text(
                                    '1 por 1',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: tipo == 'unidade'
                                          ? Colors.white70
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setD(() {
                                tipo = 'caixa';
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: tipo == 'caixa'
                                    ? const Color(0xFF8D5A3B)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: tipo == 'caixa'
                                      ? const Color(0xFF8D5A3B)
                                      : Colors.grey.shade200,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.inventory_2,
                                    color: tipo == 'caixa'
                                        ? Colors.white
                                        : roseEscuro,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Por Caixa',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: tipo == 'caixa'
                                          ? Colors.white
                                          : textoEscuro,
                                    ),
                                  ),
                                  Text(
                                    'Ex: caixa com 12',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: tipo == 'caixa'
                                          ? Colors.white70
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (tipo == 'unidade') ...[
                      const Text(
                        '💰 Custo por unidade (você pagou)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: custoUnidadeCtl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FormatadorReais()],
                        decoration: const InputDecoration(
                          prefixIcon:
                              Icon(Icons.shopping_bag, color: roseEscuro),
                          hintText: 'Ex: 50,00',
                          prefixText: 'R\$ ',
                        ),
                        onChanged: (_) => setD(() {}),
                      ),
                    ],
                    if (tipo == 'caixa') ...[
                      const Text(
                        '📦 Valor da caixa toda',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: valorCaixaCtl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FormatadorReais()],
                        decoration: const InputDecoration(
                          prefixIcon:
                              Icon(Icons.inventory_2, color: roseEscuro),
                          hintText: 'Ex: 150,00',
                          prefixText: 'R\$ ',
                        ),
                        onChanged: (_) => setD(() {}),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '🔢 Quantas unidades vem na caixa?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: unidadesCaixaCtl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.numbers, color: roseEscuro),
                          hintText: 'Ex: 12',
                        ),
                        onChanged: (_) => setD(() {}),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      tipo == 'caixa'
                          ? '📦 Quantas CAIXAS quer somar?'
                          : '📦 Em estoque',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (tipo == 'caixa')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Você digitou $qtdDigitada caixa(s) x $unidadesPorCaixaAtual unidades = $qtdNova unidades no estoque!',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF8D5A3B),
                          ),
                        ),
                      ),
                    if (tipo == 'caixa') const SizedBox(height: 8),
                    TextField(
                      controller: qtdCtl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly
                      ],
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.tag, color: roseEscuro),
                        labelText: tipo == 'caixa'
                            ? 'Quantas caixas?'
                            : (editar != null
                                ? 'Quantas quer SOMAR?'
                                : 'Em estoque'),
                        hintText: tipo == 'caixa'
                            ? 'Atual: ${editar?.qtd ?? 0} unidades - ex: 1 caixa = $unidadesPorCaixaAtual unidades'
                            : (editar != null
                                ? 'Atual: ${editar.qtd} - digite só o que vai somar, ex: 5'
                                : '0'),
                      ),
                      onChanged: (_) => setD(() {}),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '🏷️ Preço de venda por unidade',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: precoCtl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FormatadorReais()],
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.sell, color: roseEscuro),
                        hintText: 'Ex: 80,00',
                        prefixText: 'R\$ ',
                      ),
                      onChanged: (_) => setD(() {}),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      '🔔 Avisar quando estoque chegar em',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: minimoCtl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly
                      ],
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.notifications_active,
                          color: roseEscuro,
                        ),
                        hintText: '1',
                      ),
                      onChanged: (_) => setD(() {}),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        onPressed: () {
                          if (nomeCtl.text.trim().isEmpty ||
                              lerValor(precoCtl.text) <= 0) {
                            msg('Preencha nome e preço!');
                            return;
                          }
                          if (custoUnidade <= 0) {
                            msg('Coloca o custo!');
                            return;
                          }
                          final Produto novo = Produto(
                            id: editar?.id ??
                                DateTime.now().millisecondsSinceEpoch
                                    .toString(),
                            nome: nomeCtl.text.trim(),
                            custo: custoUnidade,
                            preco: lerValor(precoCtl.text),
                            qtd: editar != null
                                ? editar.qtd + qtdNova
                                : qtdNova,
                            minimo: int.tryParse(minimoCtl.text) ?? 1,
                            tipo: tipo,
                            valorCaixa: valorCaixa,
                            unidadesPorCaixa: unidadesPorCaixa,
                          );
                          setState(() {
                            if (editar == null) {
                              produtos.add(novo);
                            } else {
                              editar.nome = novo.nome;
                              editar.custo = novo.custo;
                              editar.preco = novo.preco;
                              editar.qtd = novo.qtd;
                              editar.minimo = novo.minimo;
                              editar.tipo = novo.tipo;
                              editar.valorCaixa = novo.valorCaixa;
                              editar.unidadesPorCaixa = novo.unidadesPorCaixa;
                            }
                          });
                          salvar();
                          Navigator.pop(ctx2);
                          msg('Produto salvo!');
                        },
                        child: const Text(
                          'Salvar Produto',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void telaPrecificacao() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TelaPrecificacao()),
    );
  }

  Widget telaInicio() {
    final DateTime hoje = DateTime.now();
    final String hojeStr = DateFormat('yyyy-MM-dd').format(hoje);
    final String mesStr = DateFormat('yyyy-MM').format(hoje);
    final List<Venda> vendasHoje = vendas
        .where((v) => DateFormat('yyyy-MM-dd').format(v.data) == hojeStr)
        .toList();
    double vendidoHojeValor = 0;
    double lucroHojeValor = 0;
    for (final Venda v in vendasHoje) {
      vendidoHojeValor += v.total;
      lucroHojeValor += v.lucro;
    }
    final List<Venda> vendasMes = vendas
        .where((v) => DateFormat('yyyy-MM').format(v.data) == mesStr)
        .toList();
    double vendidoMes = 0;
    for (final Venda v in vendasMes) {
      vendidoMes += v.total;
    }
    double aReceber = 0;
    int qtdDevedores = 0;
    for (final Devedor d in devedores) {
      if (!d.pago) {
        aReceber += d.total;
        qtdDevedores++;
      }
    }
    final int atencao = baixoEstoque.length;
    final List<Produto> semEstoque =
        produtos.where((p) => p.esgotado).toList();
    List<Map<String, dynamic>> ultimos7 = [];
    for (int i = 0; i <= 6; i++) {
      final DateTime dia = hoje.subtract(Duration(days: i));
      final String diaStr = DateFormat('yyyy-MM-dd').format(dia);
      final List<Venda> vendasDia = vendas
          .where((v) => DateFormat('yyyy-MM-dd').format(v.data) == diaStr)
          .toList();
      double totalDia = 0;
      double lucroDia = 0;
      for (final Venda v in vendasDia) {
        totalDia += v.total;
        lucroDia += v.lucro;
      }
      String nomeDia = '';
      if (i == 0) {
        nomeDia = 'Hoje';
      } else if (i == 1) {
        nomeDia = 'ontem';
      } else {
        nomeDia = DateFormat('EEE', 'pt_BR').format(dia).replaceAll('.', '');
      }
      ultimos7.add({
        'nome': nomeDia,
        'data': DateFormat('dd/MM').format(dia),
        'total': totalDia,
        'lucro': lucroDia,
        'qtd': vendasDia.length,
      });
    }
    double maiorDia = 1;
    for (final Map<String, dynamic> d in ultimos7) {
      if ((d['total'] as double) > maiorDia) {
        maiorDia = d['total'] as double;
      }
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFAD1457), Color(0xFF880E4F)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFAD1457).withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'HOJE • VENDAS DE HOJE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                reais(vendidoHojeValor),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${vendasHoje.length} vendas hoje',
                      style: const TextStyle(
                        color: Color(0xFFAD1457),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(width: 1, height: 18, color: Colors.grey.shade300),
                    const SizedBox(width: 12),
                    Text(
                      'Lucro ${reais(lucroHojeValor)}',
                      style: const TextStyle(
                        color: Colors.green,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _cardInicio(
                icone: Icons.calendar_month,
                corFundo: const Color(0xFFFDECF0),
                corIcone: roseEscuro,
                titulo: 'No mês',
                valor: reais(vendidoMes),
                subtitulo: '${vendasMes.length} vendas',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TelaRelatorio(
                        vendas: vendas,
                        devedores: devedores,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _cardInicio(
                icone: Icons.inventory_2,
                corFundo: const Color(0xFFFFF3E0),
                corIcone: dourado,
                titulo: 'Produtos',
                valor: '${produtos.length}',
                subtitulo: '$atencao atenção',
                onTap: () {
                  ir(3);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _cardInicio(
                icone: Icons.book,
                corFundo: const Color(0xFFFFEBEE),
                corIcone: Colors.red,
                titulo: 'A receber',
                valor: reais(aReceber),
                subtitulo: '$qtdDevedores devedores',
                onTap: () {
                  setState(() {
                    abaCliente = 1;
                  });
                  ir(1);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _cardInicio(
                icone: Icons.people,
                corFundo: const Color(0xFFFDECF0),
                corIcone: roseEscuro,
                titulo: 'Clientes',
                valor: '${clientes.length}',
                subtitulo: 'Na aba Cliente',
                onTap: () {
                  setState(() {
                    abaCliente = 0;
                  });
                  ir(1);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (semEstoque.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Sem estoque: ${semEstoque.map((p) => p.nome).join(', ')}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        if (semEstoque.isNotEmpty) const SizedBox(height: 14),
        if (baixoEstoque.isNotEmpty && semEstoque.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '⚠️ Acabando: ${baixoEstoque.map((p) => '${p.nome} (só ${p.qtd})').join(', ')}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
          ),
        if (baixoEstoque.isNotEmpty) const SizedBox(height: 14),
        const Text(
          'Últimos 7 dias',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: ultimos7.map((Map<String, dynamic> d) {
              final double total = d['total'] as double;
              final double lucro = d['lucro'] as double;
              final int qtd = d['qtd'] as int;
              final double largura = total > 0 ? total / maiorDia : 0.0;
              final bool isHoje = d['nome'] == 'Hoje';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          d['nome'] as String,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isHoje ? roseEscuro : textoEscuro,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          d['data'] as String,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$qtd venda(s)  ${reais(total)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        height: 8,
                        width: double.infinity,
                        color: Colors.grey.shade100,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: MediaQuery.of(context).size.width *
                                0.75 *
                                largura,
                            height: 8,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isHoje
                                    ? [dourado, dourado]
                                    : [rose, rose],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Lucro ${reais(lucro)}',
                          style: const TextStyle(
                            color: verde,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed: () => ir(2),
            icon: const Icon(Icons.point_of_sale),
            label: const Text(
              'VENDER AGORA',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cardInicio({
    required IconData icone,
    required Color corFundo,
    required Color corIcone,
    required String titulo,
    required String valor,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: corFundo,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icone, color: corIcone, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              titulo,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            Text(
              valor,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 17,
              ),
            ),
            Text(
              subtitulo,
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget telaClientesApp() {
    final List<Cliente> filtrados = clientes
        .where(
          (c) => c.nome.toLowerCase().contains(buscaCliente.toLowerCase()),
        )
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          abaCliente = 0;
                        });
                      },
                      icon: const Icon(Icons.people),
                      label: const Text('Clientes'),
                      style: FilledButton.styleFrom(
                        backgroundColor: abaCliente == 0
                            ? roseEscuro
                            : Colors.grey.shade200,
                        foregroundColor: abaCliente == 0
                            ? Colors.white
                            : textoEscuro,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          abaCliente = 1;
                        });
                      },
                      icon: const Icon(Icons.book),
                      label: const Text('Devedores'),
                      style: FilledButton.styleFrom(
                        backgroundColor: abaCliente == 1
                            ? roseEscuro
                            : Colors.grey.shade200,
                        foregroundColor: abaCliente == 1
                            ? Colors.white
                            : textoEscuro,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          abaCliente = 2;
                        });
                      },
                      icon: const Icon(Icons.bookmark),
                      label: const Text('Reservas'),
                      style: FilledButton.styleFrom(
                        backgroundColor: abaCliente == 2
                            ? roseEscuro
                            : Colors.grey.shade200,
                        foregroundColor: abaCliente == 2
                            ? Colors.white
                            : textoEscuro,
                      ),
                    ),
                  ),
                ],
              ),
              if (abaCliente == 0) ...[
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar cliente...',
                  ),
                  onChanged: (v) {
                    setState(() {
                      buscaCliente = v;
                    });
                  },
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => formCliente(),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Nova Cliente'),
                  ),
                ),
                if (clientes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final bool ok = await confirmarExcluir(
                          'Excluir TODAS as clientes?',
                          'Vai apagar ${clientes.length} clientes de uma vez! Não tem como voltar! Tem certeza que quer excluir tudo?',
                        );
                        if (ok) {
                          setState(() {
                            clientes.clear();
                          });
                          salvar();
                          msg('Todas as clientes foram excluídas!');
                        }
                      },
                      icon: const Icon(
                        Icons.delete_forever,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Excluir Todas as Clientes',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ],
              if (abaCliente == 1) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => formDevedor(),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Novo Devedor'),
                  ),
                ),
                if (devedores.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final bool ok = await confirmarExcluir(
                          'Excluir TODOS os devedores?',
                          'Vai apagar ${devedores.length} devedores e devolver TODOS os produtos pro estoque! Não tem como voltar! Tem certeza que quer excluir tudo?',
                        );
                        if (ok) {
                          for (final Devedor d in devedores) {
                            for (final ProdutoDevedor pd in d.produtos) {
                              try {
                                final Produto pReal = produtos.firstWhere(
                                  (p) => p.nome == pd.nome,
                                );
                                pReal.qtd += pd.qtd;
                              } catch (_) {}
                            }
                          }
                          setState(() {
                            devedores.clear();
                          });
                          salvar();
                          msg('Todos os devedores foram excluídos!');
                        }
                      },
                      icon: const Icon(
                        Icons.delete_forever,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Excluir Todos os Devedores',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ],
              if (abaCliente == 2) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => formReserva(),
                    icon: const Icon(Icons.bookmark_add),
                    label: const Text('Nova Reserva'),
                  ),
                ),
                if (reservas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final bool ok = await confirmarExcluir(
                          'Excluir TODAS as reservas?',
                          'Vai apagar ${reservas.length} reservas e devolver TODOS os produtos pro estoque! Não tem como voltar! Tem certeza que quer excluir tudo?',
                        );
                        if (ok) {
                          for (final Reserva r in reservas) {
                            final Produto? p = prodPorId(r.produtoId);
                            if (p != null) {
                              p.qtd += r.qtd;
                            }
                          }
                          setState(() {
                            reservas.clear();
                          });
                          salvar();
                          msg('Todas as reservas foram excluídas!');
                        }
                      },
                      icon: const Icon(
                        Icons.delete_forever,
                        color: Colors.red,
                      ),
                      label: const Text(
                        'Excluir Todas as Reservas',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        Expanded(
          child: abaCliente == 0
              ? _listaClientes(filtrados)
              : abaCliente == 1
                  ? _listaDevedores()
                  : _listaReservas(),
        ),
      ],
    );
  }

  Widget _listaClientes(List<Cliente> lista) {
    if (lista.isEmpty) {
      return const Center(child: Text('Nenhuma cliente'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: lista.length,
      itemBuilder: (_, int i) {
        final Cliente c = lista[i];
        final int idx = clientes.indexOf(c);
        final int qtdReservas =
            reservas.where((r) => r.clienteId == c.id).length;
        final int qtdVendas = vendas.where((v) => v.cliente == c.nome).length;
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: rosaCard,
              child: Text(
                c.nome.isNotEmpty ? c.nome[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: roseEscuro,
                ),
              ),
            ),
            title: Text(
              c.nome,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${c.cidade} - ${c.celular}\n$qtdVendas vendas • $qtdReservas reservas',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: roseEscuro),
                  onPressed: () => formCliente(editar: c),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    final bool ok = await confirmarExcluir(
                      'Excluir ${c.nome}?',
                      'Vai apagar a cliente ${c.nome}! Tem certeza que quer excluir?',
                    );
                    if (ok) {
                      setState(() {
                        clientes.removeAt(idx);
                      });
                      salvar();
                      msg('Cliente excluída!');
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _listaDevedores() {
    if (devedores.isEmpty) {
      return const Center(child: Text('Nenhum devedor'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: devedores.length,
      itemBuilder: (_, int i) {
        final Devedor d = devedores[i];
        return Card(
          color: d.pago ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: d.pago ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          d.nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.edit,
                          color: roseEscuro,
                          size: 20,
                        ),
                        onPressed: () => formDevedor(editar: d, index: i),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: rose.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: rosaCard,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.calendar_today,
                          size: 14,
                          color: roseEscuro,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Cadastrado em ',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        d.data,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: roseEscuro,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (d.cidade.isNotEmpty)
                  Row(
                    children: [
                      const Icon(
                        Icons.location_city,
                        size: 14,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Cidade: ${d.cidade}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                if (d.endereco.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.home, size: 14, color: Colors.grey),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Endereço: ${d.endereco}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (d.telefone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone, size: 14, color: Colors.grey),
                      const SizedBox(width: 5),
                      Text(
                        'Telefone: ${d.telefone}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 6),
                Text(d.produtos.map((p) => '${p.qtd}x ${p.nome}').join(', ')),
                Text(
                  d.pagamento == 'Credito'
                      ? 'Total: ${reais(d.total)} • ${d.pagamento} ${d.parcelas}x de ${parcelaValor(d.total, d.parcelas)}'
                      : 'Total: ${reais(d.total)} • ${d.pagamento} à vista',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: roseEscuro,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            setState(() {
                              d.pago = true;
                            });
                            salvar();
                            msg('${d.nome} marcada como PAGA!');
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: d.pago
                                ? Colors.green
                                : Colors.grey.shade300,
                            foregroundColor: d.pago
                                ? Colors.white
                                : Colors.grey.shade600,
                          ),
                          child: const Text(
                            '✅ Pago',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            setState(() {
                              d.pago = false;
                            });
                            salvar();
                            msg('${d.nome} marcada como NÃO PAGA!');
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: !d.pago
                                ? Colors.red
                                : Colors.grey.shade300,
                            foregroundColor: !d.pago
                                ? Colors.white
                                : Colors.grey.shade600,
                          ),
                          child: const Text(
                            '❌ Não pago',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () async {
                        final bool ok = await confirmarExcluir(
                          'Excluir ${d.nome}?',
                          'Vai apagar o devedor ${d.nome} e devolver ${d.produtos.map((p) => '${p.qtd}x ${p.nome}').join(', ')} pro estoque! Tem certeza que quer excluir?',
                        );
                        if (ok) {
                          for (final ProdutoDevedor pd in d.produtos) {
                            try {
                              final Produto pReal = produtos.firstWhere(
                                (p) => p.nome == pd.nome,
                              );
                              pReal.qtd += pd.qtd;
                            } catch (_) {}
                          }
                          setState(() {
                            devedores.removeAt(i);
                          });
                          salvar();
                          msg('Devedor excluído!');
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _listaReservas() {
    if (reservas.isEmpty) {
      return const Center(child: Text('Nenhuma reserva'));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: reservas.length,
      itemBuilder: (_, int i) {
        final Reserva r = reservas[i];
        return Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: rosaCard,
              child: Icon(Icons.bookmark, color: roseEscuro),
            ),
            title: Text(
              r.clienteNome,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${r.qtd}x ${r.produtoNome}\nReservado em: ${r.data}'),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.check_circle, color: verde),
                  onPressed: () {
                    setState(() {
                      reservas.removeAt(i);
                    });
                    salvar();
                    msg('Reserva entregue!');
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: roseEscuro),
                  onPressed: () => formReserva(editar: r, index: i),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    final bool ok = await confirmarExcluir(
                      'Excluir reserva?',
                      'Vai devolver ${r.qtd}x ${r.produtoNome} pro estoque! Tem certeza que quer excluir?',
                    );
                    if (ok) {
                      final Produto? p = prodPorId(r.produtoId);
                      if (p != null) {
                        p.qtd += r.qtd;
                      }
                      setState(() {
                        reservas.removeAt(i);
                      });
                      salvar();
                      msg('Reserva excluída!');
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget telaVender() {
    final List<Produto> filtrados = produtos
        .where((p) => p.nome.toLowerCase().contains(busca.toLowerCase()))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    'Vender para:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const Spacer(),
                  if (clienteSel != null)
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.swap_horiz,
                            color: roseEscuro,
                          ),
                          onPressed: selecionarCliente,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              clienteSel = null;
                            });
                          },
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: selecionarCliente,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDFF0DD),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person,
                          color: verde,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: clienteSel == null
                            ? const Text(
                                'Escolher cliente...',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    clienteSel!.nome,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    '${clienteSel!.endereco.isNotEmpty ? clienteSel!.endereco : clienteSel!.cidade} - Nº ${clienteSel!.numero}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  Text(
                                    clienteSel!.celular,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Buscar perfume...',
                ),
                onChanged: (v) {
                  setState(() {
                    busca = v;
                  });
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: filtrados.isEmpty
              ? const Center(child: Text('Nenhum produto'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtrados.length,
                  itemBuilder: (_, int i) {
                    final Produto p = filtrados[i];
                    final int noCarrinho = carrinho[p.id] ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: rosaCard,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.spa, color: roseEscuro),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.nome,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  reais(p.preco),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                if (p.esgotado)
                                  const Text(
                                    'SEM ESTOQUE',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.red,
                                    ),
                                  ),
                                if (p.baixo)
                                  Text(
                                    'Só ${p.qtd} no estoque',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                if (!p.esgotado && !p.baixo)
                                  Text(
                                    'Estoque: ${p.qtd}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              InkWell(
                                onTap: () => removerCarrinho(p),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: roseEscuro),
                                  ),
                                  child: const Icon(
                                    Icons.remove,
                                    color: roseEscuro,
                                    size: 20,
                                  ),
                                ),
                              ),
                              Container(
                                width: 34,
                                alignment: Alignment.center,
                                child: Text(
                                  '$noCarrinho',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => addCarrinho(p),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: const BoxDecoration(
                                    color: roseEscuro,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.add,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (qtdCarrinho > 0)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      '$qtdCarrinho item(ns)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    Text(
                      reais(totalCarrinho),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: roseEscuro,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: finalizarVenda,
                    icon: const Icon(Icons.check),
                    label: const Text('Finalizar Venda'),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      carrinho.clear();
                    });
                  },
                  child: const Text('Limpar carrinho'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget telaEstoque() {
    final List<Produto> filtrados = produtos
        .where((p) => p.nome.toLowerCase().contains(busca.toLowerCase()))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Buscar produto...',
                ),
                onChanged: (v) {
                  setState(() {
                    busca = v;
                  });
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => formProduto(),
                  icon: const Icon(Icons.add),
                  label: const Text('Novo Produto'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtrados.isEmpty
              ? const Center(child: Text('Nenhum produto'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtrados.length,
                  itemBuilder: (_, int i) {
                    final Produto p = filtrados[i];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: rosaCard,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.spa, color: roseEscuro),
                        ),
                        title: Text(
                          p.nome,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Custo ${reais(p.custo)} • Venda ${reais(p.preco)}\nEstoque: ${p.qtd} • Mínimo: ${p.minimo}${p.tipo == 'caixa' ? ' • Caixa ${reais(p.valorCaixa)} com ${p.unidadesPorCaixa}' : ''}${p.esgotado ? ' • ESGOTADO' : p.baixo ? ' • ACABANDO' : ''}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: roseEscuro),
                              onPressed: () => formProduto(editar: p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                final bool ok = await confirmarExcluir(
                                  'Excluir ${p.nome}?',
                                  'Vai apagar o produto ${p.nome}! Tem certeza que quer excluir?',
                                );
                                if (ok) {
                                  setState(() {
                                    produtos.remove(p);
                                  });
                                  salvar();
                                  msg('Produto excluído!');
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget telaMais() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.calculate, color: roseEscuro),
            title: const Text('Precificação'),
            subtitle: const Text('Calcular preço ideal'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: telaPrecificacao,
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.bar_chart, color: roseEscuro),
            title: const Text('Relatório completo'),
            subtitle: const Text('Vendas por pessoa, por dia'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TelaRelatorio(
                    vendas: vendas,
                    devedores: devedores,
                  ),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.people, color: roseEscuro),
            title: Text('Clientes: ${clientes.length}'),
            subtitle: const Text('Ver clientes'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              setState(() {
                abaCliente = 0;
              });
              ir(1);
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.book, color: Colors.red),
            title: Text(
              'Devedores: ${devedores.where((d) => !d.pago).length} em aberto',
            ),
            subtitle: const Text('Ver devedores'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              setState(() {
                abaCliente = 1;
              });
              ir(1);
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.bookmark, color: dourado),
            title: Text('Reservas: ${reservas.length}'),
            subtitle: const Text('Ver reservas'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              setState(() {
                abaCliente = 2;
              });
              ir(1);
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (carregando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: roseEscuro)),
      );
    }
    final List<String> titulos = [
      'Início',
      'Clientes',
      'Vender',
      'Estoque',
      'Mais'
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          titulos[aba],
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (aba == 0)
            IconButton(
              icon: const Icon(Icons.bar_chart),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TelaRelatorio(
                      vendas: vendas,
                      devedores: devedores,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: aba == 0
          ? telaInicio()
          : aba == 1
              ? telaClientesApp()
              : aba == 2
                  ? telaVender()
                  : aba == 3
                      ? telaEstoque()
                      : telaMais(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: aba,
        onTap: ir,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: roseEscuro,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Início'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Clientes'),
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale),
            label: 'Vender',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2),
            label: 'Estoque',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.more_horiz),
            label: 'Mais',
          ),
        ],
      ),
    );
  }
}

class TelaRelatorio extends StatefulWidget {
  final List<Venda> vendas;
  final List<Devedor> devedores;

  const TelaRelatorio({
    super.key,
    required this.vendas,
    required this.devedores,
  });

  @override
  State<TelaRelatorio> createState() => _RelatorioState();
}

class _RelatorioState extends State<TelaRelatorio> {
  String periodo = 'hoje';
  Set<int> abertos = {};

  @override
  Widget build(BuildContext context) {
    final DateTime hoje = DateTime.now();
    final String hojeStr = DateFormat('yyyy-MM-dd').format(hoje);
    final String mesStr = DateFormat('yyyy-MM').format(hoje);
    List<Venda> filtradas = [];
    String tituloRelatorio = 'Relatório Diário - Hoje';
    String subtituloRelatorio = 'Todas as vendas de Hoje';
    if (periodo == 'hoje') {
      filtradas = widget.vendas
          .where((v) => DateFormat('yyyy-MM-dd').format(v.data) == hojeStr)
          .toList();
      tituloRelatorio = 'Relatório Diário - Hoje';
      subtituloRelatorio = 'Todas as vendas de Hoje';
    } else if (periodo == '7dias') {
      final DateTime inicio = hoje.subtract(const Duration(days: 6));
      filtradas = widget.vendas
          .where(
            (v) =>
                !v.data.isBefore(
                  DateTime(inicio.year, inicio.month, inicio.day),
                ) &&
                !v.data.isAfter(
                  DateTime(hoje.year, hoje.month, hoje.day, 23, 59),
                ),
          )
          .toList();
      tituloRelatorio = 'Relatório - Últimos 7 dias';
      subtituloRelatorio = 'Todas as vendas dos últimos 7 dias';
    } else {
      filtradas = widget.vendas
          .where((v) => DateFormat('yyyy-MM').format(v.data) == mesStr)
          .toList();
      tituloRelatorio = 'Relatório - O mês todo';
      subtituloRelatorio = 'Todas as vendas do mês';
    }
    double totalVendido = 0;
    double totalCusto = 0;
    double totalLucro = 0;
    for (final Venda v in filtradas) {
      totalVendido += v.total;
      totalCusto += v.custoTotal;
      totalLucro += v.lucro;
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Relatórios',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      periodo = 'hoje';
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: periodo == 'hoje' ? roseEscuro : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'só de hoje',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: periodo == 'hoje' ? Colors.white : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      periodo = '7dias';
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: periodo == '7dias' ? roseEscuro : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '7 dias',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: periodo == '7dias' ? Colors.white : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      periodo = 'mes';
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: periodo == 'mes' ? roseEscuro : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                     'o mês todo',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: periodo == 'mes' ? Colors.white : Colors.grey,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFAD1457), Color(0xFFD4A98A)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        tituloRelatorio,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Icon(Icons.favorite, color: Colors.white, size: 20),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  reais(totalVendido),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'Total vendido',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '📈 Lucro',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              reais(totalLucro),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '💳 Entrou',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              reais(totalVendido),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: rosaCard,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.shopping_bag,
                          color: roseEscuro,
                          size: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'VENDEU',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      Text(
                        reais(totalVendido),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${filtradas.length} vendas',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.inventory_2,
                          color: dourado,
                          size: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'CUSTO',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      Text(
                        reais(totalCusto),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const Text(
                        'o que você pagou',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.attach_money,
                          color: verde,
                          size: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'LUCRO',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      Text(
                        reais(totalLucro),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const Text(
                        'seu ganho',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.receipt_long, color: roseEscuro),
                    SizedBox(width: 6),
                    Text(
                      'Vendas detalhadas',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Text(
                  subtituloRelatorio,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 14),
                if (filtradas.isEmpty)
                  const Text('Nenhuma venda nesse período ainda'),
                for (int idx = 0; idx < filtradas.length; idx++)
                  Builder(
                    builder: (_) {
                      final Venda v = filtradas[filtradas.length - 1 - idx];
                      final bool aberto = abertos.contains(idx);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withValues(alpha: 0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: rosaCard,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.person,
                                    color: roseEscuro,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        v.cliente.isEmpty
                                            ? 'Venda'
                                            : v.cliente,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        DateFormat(
                                          'dd/MM/yyyy HH:mm',
                                        ).format(v.data),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: v.pagamento == 'Pix'
                                              ? const Color(0xFFE0F7FA)
                                              : v.pagamento == 'Dinheiro'
                                                  ? const Color(0xFFE8F5E9)
                                                  : v.pagamento == 'Credito'
                                                      ? const Color(0xFFF3E5F5)
                                                      : const Color(0xFFFFF3E0),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          v.pagamento == 'Credito'
                                              ? '💳 Crédito'
                                              : v.pagamento == 'Debito'
                                                  ? '💳 Débito'
                                                  : v.pagamento == 'Pix'
                                                      ? '⚡ Pix'
                                                      : '💵 Dinheiro',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      reais(v.total),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 17,
                                        color: roseEscuro,
                                      ),
                                    ),
                                    const Text(
                                      'Total',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            InkWell(
                              onTap: () {
                                setState(() {
                                  if (aberto) {
                                    abertos.remove(idx);
                                  } else {
                                    abertos.add(idx);
                                  }
                                });
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: rosaFundo,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      aberto
                                          ? 'Menos detalhes'
                                          : 'Mais detalhes',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        color: roseEscuro,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      aberto
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                      color: roseEscuro,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (aberto) ...[
                              const SizedBox(height: 12),
                              for (final ItemVenda item in v.itens)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${item.qtd}x ${item.produto}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${reais(item.preco)} cada',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const Divider(),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: rosaFundo,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        const Text(
                                          '🧾 Tipo da venda:',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          v.pagamento == 'Credito'
                                              ? 'Crédito ${v.parcelas}x'
                                              : v.pagamento == 'Debito'
                                                  ? 'Débito à vista'
                                                  : v.pagamento == 'Pix'
                                                      ? 'Pix à vista'
                                                      : 'Dinheiro à vista',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    if (v.pagamento == 'Credito') ...[
                                      Row(
                                        children: [
                                          const Text(
                                            '🔢 Dividido em:',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            '${v.parcelas}x de ${reais(v.total / v.parcelas)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              color: roseEscuro,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Text(
                                            '💳 Valor da parcela:',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            reais(v.total / v.parcelas),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                    ] else ...[
                                      Row(
                                        children: [
                                          const Text(
                                            '🔢 Dividido em:',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const Spacer(),
                                          const Text(
                                            'À vista - 1x',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                    Row(
                                      children: [
                                        const Text(
                                          '💰 Total da venda:',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          reais(v.total),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Text(
                                          '📦 Custo:',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          reais(v.custoTotal),
                                          style: const TextStyle(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    if (v.taxa > 0) ...[
                                      Row(
                                        children: [
                                          const Text(
                                            '🏦 Taxa maquininha:',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            '- ${reais(v.taxa)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.red,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                    Row(
                                      children: [
                                        const Text(
                                          '💚 Lucro:',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          reais(v.lucro),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            color: verde,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TelaPrecificacao extends StatefulWidget {
  const TelaPrecificacao({super.key});

  @override
  State<TelaPrecificacao> createState() => _PrecState();
}

class _PrecState extends State<TelaPrecificacao> {
  final TextEditingController custoCtl = TextEditingController(text: '100,00');
  final TextEditingController embalagemCtl =
      TextEditingController(text: '5,00');
  final TextEditingController outrosCtl = TextEditingController(text: '0,00');
  final TextEditingController taxaCtl = TextEditingController(text: '4');
  final TextEditingController margemCtl = TextEditingController(text: '50');
  String calcTexto = '0';
  double? calcValor;
  String? calcOp;
  bool calcNovo = true;

  void calcPress(String t) {
    setState(() {
      if (t == 'C') {
        calcTexto = '0';
        calcValor = null;
        calcOp = null;
        calcNovo = true;
      } else if (t == '=') {
        if (calcValor != null && calcOp != null) {
          final double atual =
              double.tryParse(calcTexto.replaceAll(',', '.')) ?? 0;
          double res = calcValor!;
          if (calcOp == '+') {
            res = calcValor! + atual;
          }
          if (calcOp == '-') {
            res = calcValor! - atual;
          }
          if (calcOp == 'x') {
            res = calcValor! * atual;
          }
          if (calcOp == '/') {
            res = atual != 0 ? calcValor! / atual : 0;
          }
          calcTexto = res.toStringAsFixed(2).replaceAll('.', ',');
          calcValor = null;
          calcOp = null;
          calcNovo = true;
        }
      } else if (t == '%' ||
          t == '+' ||
          t == '-' ||
          t == 'x' ||
          t == '/') {
        if (t == '%') {
          final double atual =
              double.tryParse(calcTexto.replaceAll(',', '.')) ?? 0;
          calcTexto = (atual / 100).toStringAsFixed(2).replaceAll('.', ',');
        } else {
          calcValor = double.tryParse(calcTexto.replaceAll(',', '.')) ?? 0;
          calcOp = t;
          calcNovo = true;
        }
      } else {
        if (calcNovo) {
          calcTexto = t;
          calcNovo = false;
        } else {
          if (calcTexto == '0') {
            calcTexto = t;
          } else {
            calcTexto = calcTexto + t;
          }
        }
      }
    });
  }

  Widget campoPrecificacao({
    required String titulo,
    required String subtitulo,
    required TextEditingController controller,
    required IconData icone,
    required String hint,
    String? prefix,
    String? suffix,
    bool isPercent = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
            color: textoEscuro,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: isPercent
              ? [FilteringTextInputFormatter.digitsOnly]
              : [FormatadorReais()],
          decoration: InputDecoration(
            prefixIcon: Icon(icone, color: textoEscuro),
            hintText: hint,
            prefixText: prefix,
            suffixText: suffix,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 4),
        Text(
          subtitulo,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget botaoCalc(String t, Color cor, Color corTexto) {
    return Expanded(
      child: InkWell(
        onTap: () => calcPress(t),
        child: Container(
          height: 42,
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: cor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              t,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: corTexto,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double custo = lerValor(custoCtl.text);
    final double embalagem = lerValor(embalagemCtl.text);
    final double outros = lerValor(outrosCtl.text);
    final double taxa = lerValor(taxaCtl.text);
    final double margem = lerValor(margemCtl.text);
    final double custoTotal = custo + embalagem + outros;
    final double lucroDesejado = custoTotal * margem / 100;
    final double semTaxa = custoTotal + lucroDesejado;
    final double comTaxa =
        taxa > 0 ? semTaxa / (1 - taxa / 100) : semTaxa;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Precificação',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Precificação',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const Text(
            'Descubra por quanto vender sem tomar prejuízo.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          campoPrecificacao(
            titulo: '🛍️ Custo da compra',
            subtitulo: 'Quanto você pagou pelo produto?',
            controller: custoCtl,
            icone: Icons.shopping_bag,
            hint: 'R\$ 100,00',
            prefix: 'R\$ ',
          ),
          campoPrecificacao(
            titulo: '🎁 Embalagem',
            subtitulo: 'Caixinha, lacinho, sacolinha...',
            controller: embalagemCtl,
            icone: Icons.card_giftcard,
            hint: 'R\$ 5,00',
            prefix: 'R\$ ',
          ),
          campoPrecificacao(
            titulo: '🚚 Outros custos',
            subtitulo: 'Frete, gasolina, etc.',
            controller: outrosCtl,
            icone: Icons.local_shipping,
            hint: 'R\$ 0,00',
            prefix: 'R\$ ',
          ),
          campoPrecificacao(
            titulo: '% Taxa da maquininha (%)',
            subtitulo: 'Se vender no Pix ou dinheiro, coloque 0',
            controller: taxaCtl,
            icone: Icons.percent,
            hint: '4',
            isPercent: true,
          ),
          campoPrecificacao(
            titulo: '📈 Margem de lucro (%)',
            subtitulo: 'Quanto você quer ganhar em cima?',
            controller: margemCtl,
            icone: Icons.trending_up,
            hint: '50',
            isPercent: true,
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lightbulb, color: dourado),
                    SizedBox(width: 6),
                    Text(
                      'Exemplo:',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Comprou por ${reais(custo)}'),
                Text('Embalagem ${reais(embalagem)}'),
                if (outros > 0) Text('Outros custos ${reais(outros)}'),
                Text(
                  'Custo total ${reais(custoTotal)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text('Quer lucrar $margem% = ${reais(lucroDesejado)}'),
                Text('Sem taxa: vender por ${reais(semTaxa)}'),
                const SizedBox(height: 6),
                Text(
                  'Com taxa de $taxa%: ${reais(semTaxa)} / ${(1 - taxa / 100).toStringAsFixed(2)} = ${reais(comTaxa)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: roseEscuro,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Se vender mais barato que o custo total, você toma prejuízo!',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🧮 Calculadora rápida',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: rosaFundo,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    calcTexto,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    botaoCalc('C', const Color(0xFFE57373), Colors.white),
                    botaoCalc('%', dourado, Colors.white),
                    botaoCalc('/', roseEscuro, Colors.white),
                    botaoCalc('x', roseEscuro, Colors.white),
                  ],
                ),
                Row(
                  children: [
                    botaoCalc('7', Colors.white, textoEscuro),
                    botaoCalc('8', Colors.white, textoEscuro),
                    botaoCalc('9', Colors.white, textoEscuro),
                    botaoCalc('-', roseEscuro, Colors.white),
                  ],
                ),
                Row(
                  children: [
                    botaoCalc('4', Colors.white, textoEscuro),
                    botaoCalc('5', Colors.white, textoEscuro),
                    botaoCalc('6', Colors.white, textoEscuro),
                    botaoCalc('+', roseEscuro, Colors.white),
                  ],
                ),
                Row(
                  children: [
                    botaoCalc('1', Colors.white, textoEscuro),
                    botaoCalc('2', Colors.white, textoEscuro),
                    botaoCalc('3', Colors.white, textoEscuro),
                    botaoCalc('=', verde, Colors.white),
                  ],
                ),
                Row(
                  children: [
                    botaoCalc('0', Colors.white, textoEscuro),
                    botaoCalc('00', Colors.white, textoEscuro),
                    botaoCalc(',', Colors.white, textoEscuro),
                    botaoCalc('Apagar', Colors.grey.shade300, textoEscuro),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: roseEscuro,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Text(
                  'VENDA POR',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  reais(comTaxa),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Lucro: ${reais(comTaxa - custoTotal - (comTaxa * taxa / 100))}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}