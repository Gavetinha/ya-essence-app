import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  runApp(const YaEssenceApp());
}

String reais(double v) {
  return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(v);
}

String hojeChave() {
  return DateFormat('yyyy-MM-dd').format(DateTime.now());
}

const rosaFundo = Color(0xFFFFF6F8);
const rosaCard = Color(0xFFFDECF0);
const rose = Color(0xFFF8BBD0);
const roseEscuro = Color(0xFFAD1457);
const dourado = Color(0xFFD4A98A);
const textoEscuro = Color(0xFF3E2A28);
const verdeLucro = Color(0xFF1A9E6B);

double lerValor(String t) {
  if (t.trim().isEmpty) return 0;
  return double.tryParse(t.replaceAll(',', '.').trim()) ?? 0;
}

String soDigitos(String t) {
  return t.replaceAll(RegExp(r'[^0-9]'), '');
}

String formatarCelular(String t) {
  String d = soDigitos(t);
  if (d.length > 11) d = d.substring(0, 11);
  if (d.isEmpty) return '';
  if (d.length <= 2) return '($d';
  if (d.length <= 6) return '(${d.substring(0, 2)}) ${d.substring(2)}';
  if (d.length <= 10) {
    return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
  }
  return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
}

bool celularValido(String t) {
  String d = soDigitos(t);
  return d.length == 10 || d.length == 11;
}

String enderecoCliente(Cliente c) {
  String num = c.numero.trim().isEmpty ? 'S/N' : 'Nº ${c.numero.trim()}';
  return '${c.cidade} - ${c.endereco} - $num';
}

class Produto {
  String id;
  String nome;
  double custo;
  double preco;
  int qtd;
  int minimo;
  Produto({
    required this.id,
    required this.nome,
    required this.custo,
    required this.preco,
    required this.qtd,
    this.minimo = 1,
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
      cidade: j['cidade'] ?? j['rua'] ?? '',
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
  double get total => itens.fold(0, (s, i) => s + i.preco * i.qtd);
  double get custoTotal => itens.fold(0, (s, i) => s + i.custo * i.qtd);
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
  double valorDigitado;
  ProdutoDevedor({
    required this.nome,
    required this.qtd,
    required this.valorDigitado,
  });
  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'qtd': qtd,
      'valor': valorDigitado,
    };
  }
  factory ProdutoDevedor.fromJson(Map<String, dynamic> j) {
    return ProdutoDevedor(
      nome: j['nome'],
      qtd: j['qtd'],
      valorDigitado: (j['valor'] as num).toDouble(),
    );
  }
}

class Devedor {
  String nome;
  String cidade;
  String endereco;
  String telefone;
  String dataCadastro;
  bool pago;
  int parcelas;
  List<ProdutoDevedor> produtos;
  Devedor({
    required this.nome,
    required this.cidade,
    required this.endereco,
    required this.telefone,
    required this.dataCadastro,
    this.pago = false,
    this.parcelas = 1,
    required this.produtos,
  });
  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'cidade': cidade,
      'endereco': endereco,
      'telefone': telefone,
      'data': dataCadastro,
      'pago': pago,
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
      dataCadastro: j['data'],
      pago: j['pago'] ?? false,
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

class YaEssenceApp extends StatelessWidget {
  const YaEssenceApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YA Essence',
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
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.shade100),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: rose,
            foregroundColor: roseEscuro,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          ),
        ),
      ),
      home: const Splash(),
    );
  }
}

class Splash extends StatefulWidget {
  const Splash({super.key});
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => TelaLogin()),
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
            ClipOval(
              child: Image.asset(
                'assets/logo.png',
                width: 160,
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    width: 160,
                    height: 160,
                    color: rosaCard,
                    child: const Center(
                      child: Text(
                        'YA',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: roseEscuro,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'YA  ESSENCE',
              style: TextStyle(
                letterSpacing: 6,
                fontSize: 13,
                color: roseEscuro,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TelaLogin extends StatelessWidget {
  const TelaLogin({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: rosaFundo,
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(24),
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
                      width: 190,
                      height: 190,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return Container(
                          width: 190,
                          height: 190,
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
                const SizedBox(height: 28),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.spa, color: roseEscuro),
                    SizedBox(width: 8),
                    Text(
                      'YA Essence',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: textoEscuro,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Seu controle de vendas',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: Tooltip(
                    message: 'Entrar no seu controle de vendas',
                    child: FilledButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => Home()),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: rose,
                        foregroundColor: roseEscuro,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.waving_hand),
                          SizedBox(width: 8),
                          Text(
                            'Bem vindo de volta Laninha',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<Produto> produtos = [];
  List<Venda> vendas = [];
  List<Devedor> devedores = [];
  List<Cliente> clientes = [];
  List<Reserva> reservas = [];
  Cliente? clienteSel;
  Map<String, int> carrinho = {};
  int aba = 0;
  String busca = '';
  String buscaCliente = '';
  String relatorioTab = 'Diario';
  String abaCliente = 'Clientes';
  bool carregando = true;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    try {
      final p = await SharedPreferences.getInstance();
      final sp = p.getString('produtos_v2');
      final sv = p.getString('vendas_v2');
      final sd = p.getString('devedores_v2');
      final sc = p.getString('clientes_v2');
      final sr = p.getString('reservas_v2');
      setState(() {
        if (sp != null) {
          produtos = (jsonDecode(sp) as List)
              .map((e) => Produto.fromJson(e))
              .toList();
        }
        if (sv != null) {
          vendas = (jsonDecode(sv) as List)
              .map((e) => Venda.fromJson(e))
              .toList();
        }
        if (sd != null) {
          devedores = (jsonDecode(sd) as List)
              .map((e) => Devedor.fromJson(e))
              .toList();
        }
        if (sc != null) {
          clientes = (jsonDecode(sc) as List)
              .map((e) => Cliente.fromJson(e))
              .toList();
        }
        if (sr != null) {
          reservas = (jsonDecode(sr) as List)
              .map((e) => Reserva.fromJson(e))
              .toList();
        }
        carregando = false;
      });
    } catch (e) {
      setState(() {
        carregando = false;
      });
    }
  }

  Future<void> salvar() async {
    final p = await SharedPreferences.getInstance();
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
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 16,
        right: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 320),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: textoEscuro,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    t,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 2), () {
      entry.remove();
    });
  }

  Produto? prodPorId(String id) {
    try {
      return produtos.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }

  List<Venda> get vendasHojeList {
    return vendas
        .where((v) => DateFormat('yyyy-MM-dd').format(v.data) == hojeChave())
        .toList();
  }

  double get vendidoHoje => vendasHojeList.fold(0, (s, v) => s + v.total);
  double get lucroHoje => vendasHojeList.fold(0.0, (s, v) => s + v.lucro);

  double get vendidoMes {
    final m = DateFormat('yyyy-MM').format(DateTime.now());
    return vendas
        .where((v) => DateFormat('yyyy-MM').format(v.data) == m)
        .fold(0.0, (s, v) => s + v.total);
  }

  double get totalCarrinho {
    return carrinho.entries.fold(0, (s, e) {
      final pr = prodPorId(e.key);
      return s + (pr?.preco ?? 0) * e.value;
    });
  }

  int get qtdCarrinho => carrinho.values.fold(0, (a, b) => a + b);
  List<Produto> get baixos => produtos.where((p) => p.baixo).toList();
  List<Produto> get esgotados => produtos.where((p) => p.esgotado).toList();

  void fazerBackup() {
    final dados = jsonEncode({
      'produtos': produtos.map((e) => e.toJson()).toList(),
      'vendas': vendas.map((e) => e.toJson()).toList(),
      'devedores': devedores.map((e) => e.toJson()).toList(),
      'clientes': clientes.map((e) => e.toJson()).toList(),
      'reservas': reservas.map((e) => e.toJson()).toList(),
    });
    Clipboard.setData(ClipboardData(text: dados));
    msg('Backup copiado!');
  }

  void formProduto({Produto? editar}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TelaFormProduto(
          editar: editar,
          nomesExistentes: produtos
              .where((p) => p.id != editar?.id)
              .map((p) => p.nome.toLowerCase().trim())
              .toList(),
          onSalvar: (novo) {
            setState(() {
              if (editar == null) {
                produtos.add(novo);
              } else {
                editar.nome = novo.nome;
                editar.custo = novo.custo;
                editar.preco = novo.preco;
                editar.qtd = novo.qtd;
                editar.minimo = novo.minimo;
              }
            });
            salvar();
            msg('Produto salvo!');
          },
        ),
      ),
    );
  }

  void confirmarApagar(Produto p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.delete_forever, color: Colors.red),
            SizedBox(width: 8),
            Text('Apagar produto?'),
          ],
        ),
        content: Text('${p.nome} vai sair do estoque.'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            label: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () {
              setState(() {
                carrinho.remove(p.id);
                produtos.remove(p);
              });
              salvar();
              Navigator.pop(context);
            },
            icon: const Icon(Icons.delete),
            label: const Text('Apagar'),
          ),
        ],
      ),
    );
  }

  Future<bool> confirmarExcluir(String titulo, String mensagem) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(child: Text(titulo)),
          ],
        ),
        content: Text(mensagem),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context, false),
            icon: const Icon(Icons.close),
            label: const Text('Cancelar'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade100,
              foregroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete),
            label: const Text('Excluir'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void formCliente({Cliente? editar}) {
    final n = TextEditingController(text: editar?.nome ?? '');
    final cid = TextEditingController(text: editar?.cidade ?? '');
    final e = TextEditingController(text: editar?.endereco ?? '');
    final num = TextEditingController(text: editar?.numero ?? '');
    final c = TextEditingController(text: editar?.celular ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.person_add, color: roseEscuro),
            const SizedBox(width: 8),
            Text(editar == null ? 'Cadastrar Cliente' : 'Editar Cliente'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: n,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nome do cliente *',
                  hintText: 'Ex: Maria Silva',
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cid,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Cidade *',
                  hintText: 'Ex: Uirauna',
                  prefixIcon: Icon(Icons.location_city),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: e,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Endereco *',
                  hintText: 'Ex: Rua das Flores',
                  prefixIcon: Icon(Icons.home),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: num,
                decoration: const InputDecoration(
                  labelText: 'Numero da casa / apto',
                  hintText: 'Ex: 123 ou vazio = S/N',
                  prefixIcon: Icon(Icons.tag),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: c,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Celular com DDD *',
                  hintText: '(83) 99999-9999',
                  prefixIcon: Icon(Icons.phone_android),
                ),
                onChanged: (v) {
                  final f = formatarCelular(v);
                  if (f != v) {
                    c.text = f;
                    c.selection = TextSelection.fromPosition(
                      TextPosition(offset: f.length),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx),
            icon: const Icon(Icons.close),
            label: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () {
              if (n.text.trim().isEmpty ||
                  cid.text.trim().isEmpty ||
                  e.text.trim().isEmpty) {
                msg('Preencha nome, cidade e endereco!');
                return;
              }
              if (!celularValido(c.text)) {
                msg('Celular incompleto!');
                return;
              }
              final novo = Cliente(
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
              msg('Cliente ${novo.nome} salva!');
            },
            icon: const Icon(Icons.check_circle),
            label: const Text('Salvar Cliente'),
          ),
        ],
      ),
    );
  }

  void apagarCliente(Cliente cl) async {
    final ok = await confirmarExcluir(
      'Excluir ${cl.nome}?',
      'Excluir ${cl.nome}?',
    );
    if (ok) {
      setState(() {
        clientes.remove(cl);
        if (clienteSel?.id == cl.id) clienteSel = null;
      });
      salvar();
    }
  }

  Widget _botaoAbaCliente(String nome, IconData ic, String sub) {
    final ativo = abaCliente == nome;
    return Expanded(
      child: Tooltip(
        message: 'Ver $nome',
        child: InkWell(
          onTap: () {
            setState(() {
              abaCliente = nome;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: ativo ? rose : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Icon(
                  ic,
                  color: ativo ? roseEscuro : Colors.grey,
                  size: 22,
                ),
                const SizedBox(height: 2),
                Text(
                  nome,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: ativo ? roseEscuro : Colors.grey.shade700,
                  ),
                ),
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 10,
                    color: ativo ? roseEscuro : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _botoesAbaCliente() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Row(
          children: [
            _botaoAbaCliente(
              'Clientes',
              Icons.people_rounded,
              '${clientes.length}',
            ),
            _botaoAbaCliente(
              'Devedores',
              Icons.book_rounded,
              '${devedores.where((d) => !d.pago).length} a receber',
            ),
            _botaoAbaCliente(
              'Reservas',
              Icons.bookmark_rounded,
              '${reservas.length}',
            ),
          ],
        ),
      ),
    );
  }

  Widget telaClientes() {
    if (abaCliente == 'Devedores') {
      return telaDevedores();
    }
    if (abaCliente == 'Reservas') {
      return telaReservas();
    }
    final filtrados = clientes.where((c) {
      return c.nome.toLowerCase().contains(buscaCliente.toLowerCase()) ||
          c.celular.contains(buscaCliente) ||
          c.cidade.toLowerCase().contains(buscaCliente.toLowerCase());
    }).toList();
    return Column(
      children: [
        _botoesAbaCliente(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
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
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: 'Cadastrar uma cliente nova',
                    child: FilledButton.icon(
                      onPressed: () => formCliente(),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Novo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: rosaCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.people, color: roseEscuro, size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${clientes.length} cliente(s). Cadastre aqui, depois selecione na aba Vender.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtrados.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_add_alt_1,
                        size: 48,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Nenhum cliente ainda',
                        style: TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => formCliente(),
                        icon: const Icon(Icons.person_add),
                        label: const Text('Cadastrar primeira cliente'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtrados.length,
                  itemBuilder: (_, i) {
                    final cl = filtrados[i];
                    final qtdVendas = vendas
                        .where((v) => v.cliente == cl.nome)
                        .length;
                    final reservasDaCliente = reservas
                        .where((r) => r.clienteId == cl.id)
                        .toList();
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const CircleAvatar(
                              backgroundColor: rosaCard,
                              child: Icon(Icons.person, color: roseEscuro),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cl.nome,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    enderecoCliente(cl),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  Text(
                                    cl.celular,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  if (qtdVendas > 0)
                                    Text(
                                      '$qtdVendas compra(s)',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: verdeLucro,
                                      ),
                                    ),
                                  for (var r in reservasDaCliente)
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF3E0),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        border: Border.all(color: dourado),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.bookmark,
                                            size: 14,
                                            color: dourado,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Reservado: ${r.qtd} x ${r.produtoNome} - ${r.data}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => cancelarReserva(r),
                                            child: const Icon(
                                              Icons.close,
                                              size: 16,
                                              color: Colors.red,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                Tooltip(
                                  message:
                                      'Reservar produto para ${cl.nome}',
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.bookmark_add,
                                      color: dourado,
                                    ),
                                    onPressed: () => reservarProduto(cl),
                                  ),
                                ),
                                Tooltip(
                                  message: 'Editar ${cl.nome}',
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.edit,
                                      color: roseEscuro,
                                    ),
                                    onPressed: () => formCliente(editar: cl),
                                  ),
                                ),
                                Tooltip(
                                  message: 'Excluir ${cl.nome}',
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: () => apagarCliente(cl),
                                  ),
                                ),
                              ],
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

  void reservarProduto(Cliente cl) {
    if (produtos.isEmpty) {
      msg('Cadastre produto no Estoque primeiro!');
      return;
    }
    Produto? produtoSel = produtos.firstWhere(
      (p) => p.qtd > 0,
      orElse: () => produtos.first,
    );
    int qtdReservar = 1;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final maxQtd = produtoSel?.qtd ?? 0;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                const Icon(Icons.bookmark_added, color: roseEscuro),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Reservar para ${cl.nome}'),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Qual produto do estoque?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<Produto>(
                    value: produtoSel,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.spa),
                    ),
                    items: produtos.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Text(
                          '${p.nome} - Estoque: ${p.qtd} - ${reais(p.preco)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setD(() {
                        produtoSel = v;
                        qtdReservar = 1;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Quantas unidades separar?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          if (qtdReservar > 1) {
                            setD(() => qtdReservar--);
                          }
                        },
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$qtdReservar',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle,
                          color: roseEscuro,
                        ),
                        onPressed: () {
                          if (qtdReservar < maxQtd) {
                            setD(() => qtdReservar++);
                          } else {
                            msg('Só tem $maxQtd no estoque!');
                          }
                        },
                      ),
                    ],
                  ),
                  Center(
                    child: Text(
                      'Disponível: $maxQtd',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close),
                label: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: () {
                  if (produtoSel == null) return;
                  if (qtdReservar > produtoSel!.qtd) {
                    msg('Não tem tanto no estoque!');
                    return;
                  }
                  final agora = DateTime.now();
                  final data =
                      '${agora.day.toString().padLeft(2, '0')}/${agora.month.toString().padLeft(2, '0')}/${agora.year}';
                  setState(() {
                    produtoSel!.qtd -= qtdReservar;
                    reservas.add(
                      Reserva(
                        clienteId: cl.id,
                        clienteNome: cl.nome,
                        produtoId: produtoSel!.id,
                        produtoNome: produtoSel!.nome,
                        qtd: qtdReservar,
                        data: data,
                      ),
                    );
                  });
                  salvar();
                  Navigator.pop(ctx);
                  msg(
                    'Separado $qtdReservar x ${produtoSel!.nome} para ${cl.nome}!',
                  );
                },
                icon: const Icon(Icons.bookmark_added),
                label: const Text('Reservar'),
              ),
            ],
          );
        },
      ),
    );
  }

  void cancelarReserva(Reserva r) async {
    final ok = await confirmarExcluir(
      'Cancelar reserva?',
      'Devolver ${r.qtd} x ${r.produtoNome} para o estoque?',
    );
    if (ok) {
      setState(() {
        final p = prodPorId(r.produtoId);
        if (p != null) p.qtd += r.qtd;
        reservas.remove(r);
      });
      salvar();
      msg('Reserva cancelada, voltou pro estoque!');
    }
  }

  void editarReserva(Reserva r) {
    final produtoAtual = prodPorId(r.produtoId);
    int novaQtd = r.qtd;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final estoqueAtual = produtoAtual?.qtd ?? 0;
          final maxPermitido = estoqueAtual + r.qtd;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                const Icon(Icons.edit, color: roseEscuro),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Editar reserva de ${r.clienteNome}'),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  r.produtoNome,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'No estoque agora: $estoqueAtual - Máximo: $maxPermitido',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: Colors.red,
                      ),
                      onPressed: () {
                        if (novaQtd > 1) setD(() => novaQtd--);
                      },
                    ),
                    Text(
                      '$novaQtd',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle, color: roseEscuro),
                      onPressed: () {
                        if (novaQtd < maxPermitido) {
                          setD(() => novaQtd++);
                        } else {
                          msg('Não tem tanto no estoque!');
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton.icon(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close),
                label: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    final diferenca = novaQtd - r.qtd;
                    if (produtoAtual != null) {
                      produtoAtual.qtd -= diferenca;
                    }
                    r.qtd = novaQtd;
                  });
                  salvar();
                  Navigator.pop(ctx);
                  msg('Reserva atualizada para $novaQtd x ${r.produtoNome}!');
                },
                icon: const Icon(Icons.check_circle),
                label: const Text('Salvar edição'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget telaReservas() {
    return Column(
      children: [
        _botoesAbaCliente(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: rosaCard,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                Icon(Icons.bookmark_added, color: roseEscuro),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Produtos separados para as clientes. Edite a quantidade ou cancele para devolver pro estoque.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: reservas.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bookmark_border, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text(
                        'Nenhuma reserva ainda',
                        style: TextStyle(color: Colors.grey),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Vai em Clientes > botão dourado de reservar',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: reservas.length,
                  itemBuilder: (_, i) {
                    final r = reservas[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Icon(
                                Icons.bookmark,
                                color: dourado,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.clienteNome,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    '${r.qtd} x ${r.produtoNome}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'Reservado em ${r.data}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Tooltip(
                              message: 'Editar reserva',
                              child: IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: roseEscuro,
                                ),
                                onPressed: () => editarReserva(r),
                              ),
                            ),
                            Tooltip(
                              message: 'Cancelar e devolver pro estoque',
                              child: IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => cancelarReserva(r),
                              ),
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

  void selecionarCliente() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.people, color: roseEscuro),
            SizedBox(width: 8),
            Text('Vender para quem?'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: clientes.isEmpty
              ? const Text(
                  'Nenhuma pessoa cadastrada. Vai na aba Cliente e cadastre primeiro!',
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Para qual cliente esta vendendo?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...clientes.map(
                        (cl) => Card(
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
                            subtitle: Text(
                              '${enderecoCliente(cl)}\nTel: ${cl.celular}',
                            ),
                            isThreeLine: true,
                            onTap: () {
                              setState(() {
                                clienteSel = cl;
                              });
                              Navigator.pop(ctx);
                              msg('Vai vender para: ${cl.nome}');
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx),
            icon: const Icon(Icons.close),
            label: const Text('Fechar'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              formCliente();
            },
            icon: const Icon(Icons.person_add),
            label: const Text('Cadastrar novo cliente'),
          ),
        ],
      ),
    );
  }

  Widget cardVenderParaQuem() {
    if (clienteSel == null) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: rose, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vender para quem?',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(
              clientes.isEmpty
                  ? 'Nenhuma cliente cadastrada. Cadastre aqui mesmo.'
                  : 'Para qual cliente esta vendendo? Selecione ou cadastre.',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Tooltip(
                    message: 'Escolher quem já está cadastrada',
                    child: FilledButton.icon(
                      onPressed: selecionarCliente,
                      icon: const Icon(Icons.people),
                      label: const Text('Selecionar pessoa'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Tooltip(
                    message: 'Cadastrar uma cliente nova sem sair da venda',
                    child: OutlinedButton.icon(
                      onPressed: () => formCliente(),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Cadastrar cliente'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }
    final cl = clienteSel!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(Icons.person, color: verdeLucro),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vender para:',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  cl.nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(enderecoCliente(cl), style: const TextStyle(fontSize: 12)),
                Text(
                  cl.celular,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          Tooltip(
            message: 'Trocar de cliente',
            child: IconButton(
              icon: const Icon(Icons.swap_horiz, color: roseEscuro),
              onPressed: selecionarCliente,
            ),
          ),
          Tooltip(
            message: 'Limpar cliente',
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.red),
              onPressed: () {
                setState(() {
                  clienteSel = null;
                  carrinho.clear();
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  void addCarrinho(Produto p) {
    if (clienteSel == null) {
      msg('Para quem vai vender? Selecione a pessoa');
      selecionarCliente();
      return;
    }
    final atual = carrinho[p.id] ?? 0;
    if (atual >= p.qtd) {
      msg('So tem ${p.qtd} de ${p.nome} no estoque!');
      return;
    }
    setState(() {
      carrinho[p.id] = atual + 1;
    });
  }

  void remCarrinho(Produto p) {
    setState(() {
      final q = (carrinho[p.id] ?? 0) - 1;
      if (q <= 0) {
        carrinho.remove(p.id);
      } else {
        carrinho[p.id] = q;
      }
    });
  }

  void abrirCarrinho() {
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setC) {
          void att() {
            setC(() {});
            setState(() {});
          }
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            insetPadding: const EdgeInsets.all(20),
            child: Container(
              constraints: const BoxConstraints(
                maxWidth: 600,
                maxHeight: 600,
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  if (clienteSel != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Vender para: ${clienteSel!.nome} - ${clienteSel!.celular}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      const Text(
                        'Carrinho',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        reais(totalCarrinho),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: roseEscuro,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  Expanded(
                    child: carrinho.isEmpty
                        ? const Center(child: Text('Carrinho vazio'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            itemCount: carrinho.length,
                            itemBuilder: (_, i) {
                              final id = carrinho.keys.elementAt(i);
                              final q = carrinho[id]!;
                              final p = prodPorId(id)!;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: rosaFundo,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.nome,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            '${reais(p.preco)} cada - Total ${reais(p.preco * q)}',
                                            style: const TextStyle(
                                              color: verdeLucro,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.remove_circle_outline,
                                        color: Colors.red,
                                      ),
                                      onPressed: () {
                                        remCarrinho(p);
                                        att();
                                      },
                                    ),
                                    Text(
                                      '$q',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.add_circle,
                                        color: roseEscuro,
                                      ),
                                      onPressed: () {
                                        if (q >= p.qtd) {
                                          msg('So tem ${p.qtd} no estoque!');
                                          return;
                                        }
                                        addCarrinho(p);
                                        att();
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Continuar'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: carrinho.isEmpty
                              ? null
                              : () {
                                  Navigator.pop(ctx);
                                  finalizarVenda();
                                },
                          icon: const Icon(Icons.check_circle),
                          label: Text(
                            'Finalizar - ${reais(totalCarrinho)}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void finalizarVenda() {
    if (carrinho.isEmpty) return;
    if (clienteSel == null) {
      msg('Selecione a pessoa!');
      selecionarCliente();
      return;
    }
    String forma = 'Pix';
    int parcelas = 1;
    final taxaCtl = TextEditingController();
    final parcelasCtl = TextEditingController(text: '1');
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setD) {
          final comTaxa = forma == 'Debito' || forma == 'Credito';
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            insetPadding: const EdgeInsets.all(20),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: rosaCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text('$qtdCarrinho item(ns)'),
                              const Spacer(),
                              Text(
                                reais(totalCarrinho),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: roseEscuro,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Vender para: ${clienteSel!.nome} - ${clienteSel!.celular}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            enderecoCliente(clienteSel!),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Como o cliente pagou?',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['Pix', 'Dinheiro', 'Debito', 'Credito']
                          .map(
                            (f) => ChoiceChip(
                              label: Text(f),
                              selected: forma == f,
                              onSelected: (_) {
                                setD(() {
                                  forma = f;
                                });
                              },
                            ),
                          )
                          .toList(),
                    ),
                    if (comTaxa) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: taxaCtl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9,]'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Taxa da maquininha (%)',
                          prefixIcon: Icon(Icons.percent),
                        ),
                      ),
                    ],
                    if (forma == 'Credito') ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Dividir em quantas vezes?',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [1, 2, 3, 4, 5, 6, 10, 12]
                            .map(
                              (n) => ChoiceChip(
                                label: Text('${n}x'),
                                selected: parcelas == n,
                                onSelected: (_) {
                                  setD(() {
                                    parcelas = n;
                                    parcelasCtl.text = '$n';
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: parcelasCtl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Ou digite quantas vezes',
                          prefixIcon: Icon(Icons.edit),
                        ),
                        onChanged: (v) {
                          setD(() {
                            parcelas = int.tryParse(v) ?? 1;
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          final pct = comTaxa ? lerValor(taxaCtl.text) : 0;
                          final taxa = totalCarrinho * pct / 100;
                          final itens = carrinho.entries.map((e) {
                            final pr = prodPorId(e.key)!;
                            return ItemVenda(
                              pr.nome,
                              e.value,
                              pr.preco,
                              pr.custo,
                            );
                          }).toList();
                          final nomeCliente = clienteSel!.nome;
                          setState(() {
                            vendas.add(
                              Venda(
                                id: DateTime.now()
                                    .millisecondsSinceEpoch
                                    .toString(),
                                data: DateTime.now(),
                                itens: itens,
                                pagamento: forma,
                                taxa: taxa,
                                parcelas: forma == 'Credito' ? parcelas : 1,
                                cliente: nomeCliente,
                              ),
                            );
                            carrinho.forEach((id, q) {
                              final pr = prodPorId(id);
                              if (pr != null) pr.qtd -= q;
                            });
                            carrinho.clear();
                          });
                          salvar();
                          Navigator.pop(ctx);
                          msg('Venda pra $nomeCliente feita!');
                          setState(() {
                            aba = 0;
                          });
                        },
                        icon: const Icon(Icons.check_circle),
                        label: Text(
                          'Confirmar - ${reais(totalCarrinho)}',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget campoParcela(
    String titulo,
    int atual,
    Function(int) onSel,
    Function(String) onDig,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [1, 2, 3, 4, 5, 6, 10, 12]
              .map(
                (n) => ChoiceChip(
                  label: Text('${n}x'),
                  selected: atual == n,
                  onSelected: (_) => onSel(n),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 10),
        TextField(
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Ou digite quantas vezes',
            hintText: 'Atual: ${atual}x - Ex: 7, 8, 15...',
            prefixIcon: const Icon(Icons.edit_rounded),
          ),
          onChanged: onDig,
        ),
      ],
    );
  }

  void editarDevedor(Devedor d) {
    final n = TextEditingController(text: d.nome);
    final c = TextEditingController(text: d.cidade);
    final e = TextEditingController(text: d.endereco);
    final t = TextEditingController(text: d.telefone);
    List<ProdutoDevedor> sels = List.from(d.produtos);
    int parcelas = d.parcelas;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.edit, color: roseEscuro),
              SizedBox(width: 8),
              Text('Editar Devedor'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: n,
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: c,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    prefixIcon: Icon(Icons.location_city),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: e,
                  decoration: const InputDecoration(
                    labelText: 'Endereco',
                    prefixIcon: Icon(Icons.home),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: t,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Telefone com DDD',
                    hintText: '(83) 99999-9999',
                    prefixIcon: Icon(Icons.phone_android),
                  ),
                  onChanged: (v) {
                    final f = formatarCelular(v);
                    if (f != v) {
                      t.text = f;
                      t.selection = TextSelection.fromPosition(
                        TextPosition(offset: f.length),
                      );
                    }
                  },
                ),
                const SizedBox(height: 14),
                campoParcela(
                  'Dividir em quantas vezes?',
                  parcelas,
                  (v) => setD(() => parcelas = v),
                  (v) {
                    final nn = int.tryParse(v);
                    if (nn != null && nn > 0) setD(() => parcelas = nn);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final r = await showDialog<List<ProdutoDevedor>>(
                        context: context,
                        builder: (_) => SelecionarProdutos(produtos: produtos),
                      );
                      if (r != null && r.isNotEmpty) {
                        setD(() => sels = r);
                      }
                    },
                    icon: const Icon(Icons.shopping_bag),
                    label: const Text('Trocar Produtos'),
                  ),
                ),
                for (var p in sels)
                  ListTile(
                    leading: const Icon(Icons.spa, color: roseEscuro),
                    title: Text(p.nome),
                    subtitle: Text(
                      '${p.qtd} x R\$ ${p.valorDigitado.toStringAsFixed(2)}',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
              label: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () {
                if (n.text.isEmpty) {
                  msg('Coloca o nome!');
                  return;
                }
                setState(() {
                  d.nome = n.text;
                  d.cidade = c.text;
                  d.endereco = e.text;
                  d.telefone = t.text;
                  d.parcelas = parcelas;
                  d.produtos = sels;
                });
                salvar();
                Navigator.pop(context);
                msg('Devedor atualizado!');
              },
              icon: const Icon(Icons.check_circle),
              label: const Text('Salvar edicao'),
            ),
          ],
        ),
      ),
    );
  }

  void addDevedor() {
    final n = TextEditingController();
    final c = TextEditingController();
    final e = TextEditingController();
    final t = TextEditingController();
    List<ProdutoDevedor> sels = [];
    int parcelasNovo = 1;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.person_add, color: roseEscuro),
              SizedBox(width: 8),
              Text('Novo Devedor'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: n,
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: c,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    prefixIcon: Icon(Icons.location_city),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: e,
                  decoration: const InputDecoration(
                    labelText: 'Endereco',
                    prefixIcon: Icon(Icons.home),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: t,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Telefone com DDD',
                    hintText: '(83) 99999-9999',
                    prefixIcon: Icon(Icons.phone_android),
                  ),
                  onChanged: (v) {
                    final f = formatarCelular(v);
                    if (f != v) {
                      t.text = f;
                      t.selection = TextSelection.fromPosition(
                        TextPosition(offset: f.length),
                      );
                    }
                  },
                ),
                const SizedBox(height: 14),
                campoParcela(
                  'Dividir em quantas vezes?',
                  parcelasNovo,
                  (v) => setD(() => parcelasNovo = v),
                  (v) {
                    final nn = int.tryParse(v);
                    if (nn != null && nn > 0) setD(() => parcelasNovo = nn);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final r = await showDialog<List<ProdutoDevedor>>(
                        context: context,
                        builder: (_) => SelecionarProdutos(produtos: produtos),
                      );
                      if (r != null) {
                        setD(() => sels = r);
                      }
                    },
                    icon: const Icon(Icons.shopping_bag),
                    label: const Text('Adicionar Produtos'),
                  ),
                ),
                for (var p in sels)
                  ListTile(
                    leading: const Icon(Icons.spa, color: roseEscuro),
                    title: Text(p.nome),
                    subtitle: Text(
                      '${p.qtd} x R\$ ${p.valorDigitado.toStringAsFixed(2)}',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
              label: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () {
                if (n.text.isEmpty) {
                  msg('Coloca o nome!');
                  return;
                }
                if (t.text.isNotEmpty && !celularValido(t.text)) {
                  msg('Telefone incompleto!');
                  return;
                }
                final agora = DateTime.now();
                final data =
                    '${agora.day.toString().padLeft(2, '0')}/${agora.month.toString().padLeft(2, '0')}/${agora.year}';
                devedores.add(
                  Devedor(
                    nome: n.text,
                    cidade: c.text,
                    endereco: e.text,
                    telefone: t.text,
                    dataCadastro: data,
                    parcelas: parcelasNovo,
                    produtos: sels,
                  ),
                );
                salvar();
                setState(() {});
                Navigator.pop(context);
                msg('Devedor salvo!');
              },
              icon: const Icon(Icons.check_circle),
              label: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget telaDevedores() {
    return Column(
      children: [
        _botoesAbaCliente(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: 'Cadastrar um devedor novo',
                  child: FilledButton.icon(
                    onPressed: addDevedor,
                    icon: const Icon(Icons.person_add),
                    label: const Text('Novo Devedor'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: devedores.isEmpty
                    ? null
                    : () async {
                        if (await confirmarExcluir(
                          'Excluir Todos?',
                          'Excluir TODOS?',
                        )) {
                          devedores.clear();
                          salvar();
                          setState(() {});
                        }
                      },
                icon: const Icon(Icons.delete_forever),
                label: const Text('Excluir Todos'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade100,
                  foregroundColor: Colors.red,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: devedores.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.book, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text(
                        'Nenhum devedor ainda',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: devedores.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemBuilder: (_, i) {
                    final d = devedores[i];
                    final total = d.produtos.fold<double>(
                      0,
                      (s, e) => s + (e.qtd * e.valorDigitado),
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: d.pago
                            ? const Color(0xFFE8F5E9)
                            : const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: d.pago ? Colors.green : Colors.red,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  d.nome,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: d.pago ? Colors.green : Colors.red,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  d.pago ? 'PAGO' : 'NAO PAGO',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: roseEscuro,
                                ),
                                onPressed: () => editarDevedor(d),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () async {
                                  if (await confirmarExcluir(
                                    'Excluir ${d.nome}?',
                                    'Excluir ${d.nome}?',
                                  )) {
                                    devedores.removeAt(i);
                                    salvar();
                                    setState(() {});
                                  }
                                },
                              ),
                            ],
                          ),
                          Text('${d.cidade} - ${d.endereco}'),
                          Text('Tel: ${d.telefone} - ${d.dataCadastro}'),
                          Text(
                            d.parcelas > 1
                                ? 'Parcelas: ${d.parcelas}x de ${reais(total / d.parcelas)}'
                                : 'A vista - 1x',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: roseEscuro,
                            ),
                          ),
                          if (d.produtos.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            for (var p in d.produtos)
                              Text(
                                '${p.nome} - ${p.qtd} x R\$ ${p.valorDigitado.toStringAsFixed(2)}',
                              ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Total: ${reais(total)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: roseEscuro,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      d.pago = true;
                                    });
                                    salvar();
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.check_circle),
                                  label: const Text('Pago'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      d.pago = false;
                                    });
                                    salvar();
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.cancel),
                                  label: const Text('Nao Pago'),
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (carregando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: rose)),
      );
    }
    final isWeb = MediaQuery.of(context).size.width > 700;
    final telas = [
      telaInicio(),
      telaClientes(),
      telaEstoque(),
      telaVender(),
      telaRelatorios(),
      TelaPrecificacao(),
    ];
    if (isWeb) {
      return Scaffold(
        backgroundColor: rosaFundo,
        body: Row(
          children: [
            Container(
              width: 260,
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipOval(
                          child: Image.asset(
                            'assets/logo.png',
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return Container(
                                width: 48,
                                height: 48,
                                color: rosaCard,
                                child: const Center(
                                  child: Text(
                                    'YA',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: roseEscuro,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'YA Essence',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 19,
                              ),
                            ),
                            Row(
                              children: [
                                Icon(Icons.spa, size: 12, color: dourado),
                                SizedBox(width: 4),
                                Text(
                                  'Controle de vendas',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    _itemMenuWeb(0, Icons.home_rounded, 'Inicio'),
                    _itemMenuWeb(1, Icons.people_rounded, 'Cliente'),
                    _itemMenuWeb(2, Icons.inventory_2_rounded, 'Estoque'),
                    _itemMenuWeb(3, Icons.point_of_sale_rounded, 'Vender'),
                    _itemMenuWeb(4, Icons.bar_chart_rounded, 'Relatorios'),
                    _itemMenuWeb(5, Icons.calculate_rounded, 'Precificacao'),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: rosaCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hoje',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          Text(
                            reais(vendidoHoje),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: roseEscuro,
                            ),
                          ),
                          Text(
                            'Lucro: ${reais(lucroHoje)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: verdeLucro,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: fazerBackup,
                        icon: const Icon(Icons.backup),
                        label: const Text('Fazer backup'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: telas[aba],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/logo.png',
                width: 48,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    width: 48,
                    height: 48,
                    color: rosaCard,
                    child: const Center(
                      child: Text(
                        'YA',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: roseEscuro,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.spa, size: 16, color: roseEscuro),
                    SizedBox(width: 4),
                    Text(
                      'YA Essence',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                        color: textoEscuro,
                      ),
                    ),
                  ],
                ),
                Text(
                  DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(DateTime.now()),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Fazer backup',
            icon: const Icon(Icons.backup_outlined),
            onPressed: fazerBackup,
          ),
          IconButton(
            tooltip: 'Cadastrar produto novo',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => formProduto(),
          ),
        ],
      ),
      body: telas[aba],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                _botaoAba(0, Icons.home_rounded, 'Inicio'),
                _botaoAba(1, Icons.people_rounded, 'Cliente'),
                _botaoAba(2, Icons.inventory_2_rounded, 'Estoque'),
                _botaoAba(3, Icons.point_of_sale_rounded, 'Vender'),
                _botaoAba(4, Icons.bar_chart_rounded, 'Relat.'),
                _botaoAba(5, Icons.calculate_rounded, 'Preco'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _itemMenuWeb(int i, IconData ic, String label) {
    final ativo = aba == i;
    return Tooltip(
      message: 'Ir para $label',
      child: InkWell(
        onTap: () {
          setState(() {
            aba = i;
          });
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: ativo ? rose.withOpacity(0.6) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(ic, color: ativo ? roseEscuro : Colors.grey),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontWeight: ativo ? FontWeight.bold : FontWeight.normal,
                  color: ativo ? roseEscuro : Colors.grey.shade700,
                ),
              ),
              if (ativo) const Spacer(),
              if (ativo)
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 12,
                  color: roseEscuro,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _botaoAba(int i, IconData ic, String label) {
    final ativo = aba == i;
    return Expanded(
      child: Tooltip(
        message: 'Ir para $label',
        child: InkWell(
          onTap: () {
            setState(() {
              aba = i;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: ativo ? rose.withOpacity(0.4) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Icon(ic, color: ativo ? roseEscuro : Colors.grey),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: ativo ? FontWeight.bold : FontWeight.normal,
                    color: ativo ? roseEscuro : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniCard(String t, String v, String s, IconData ic, Color cor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: cor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(ic, color: cor, size: 18),
            ),
            const SizedBox(height: 10),
            Text(t, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            Text(v, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(s, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget telaInicio() {
    final ultimas = vendas.reversed.take(5).toList();
    final dias = List.generate(7, (i) => DateTime.now().subtract(Duration(days: i)));
    final totalDev = devedores.where((d) => !d.pago).fold(
      0.0,
      (s, d) => s + d.produtos.fold(0.0, (a, p) => a + (p.qtd * p.valorDigitado)),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Row(
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/logo.png',
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) {
                    return Container(
                      width: 64,
                      height: 64,
                      color: rosaCard,
                      child: const Center(
                        child: Text(
                          'YA',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: roseEscuro,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YA Essence', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                    Text('Seu controle de vendas', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Text('Uirauna - PB', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
              const Icon(Icons.favorite, color: rose, size: 28),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [rose, Color(0xFFE8B4A8)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Hoje', style: TextStyle(color: Colors.white70, fontSize: 13)),
              Text(
                reais(vendidoHoje),
                style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  Text('${vendasHojeList.length} vendas hoje', style: const TextStyle(color: Colors.white, fontSize: 12)),
                  const SizedBox(width: 12),
                  Text('Lucro ${reais(lucroHoje)}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _miniCard('No mes', reais(vendidoMes), '${vendas.length} vendas', Icons.calendar_month_rounded, roseEscuro),
            const SizedBox(width: 12),
            _miniCard('Produtos', '${produtos.length}', baixos.isEmpty && esgotados.isEmpty ? 'Estoque ok' : '${baixos.length + esgotados.length} atencao', Icons.inventory_2_rounded, dourado),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _miniCard('A receber', reais(totalDev), '${devedores.where((d) => !d.pago).length} devedores', Icons.book_rounded, Colors.red),
            const SizedBox(width: 12),
            _miniCard('Clientes', '${clientes.length}', 'Na aba Cliente', Icons.people_rounded, roseEscuro),
          ],
        ),
        if (esgotados.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(16)),
            child: Text('Sem estoque: ${esgotados.map((e) => e.nome).join(', ')}', style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
        if (baixos.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16)),
            child: Text('Acabando: ${baixos.map((e) => '${e.nome} (${e.qtd})').join(', ')}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
          ),
        ],
        const SizedBox(height: 16),
        const Text('Ultimos 7 dias', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: List.generate(7, (i) {
                final dia = dias[i];
                final chave = DateFormat('yyyy-MM-dd').format(dia);
                final vd = vendas.where((v) => DateFormat('yyyy-MM-dd').format(v.data) == chave).toList();
                final valorDia = vd.fold(0.0, (s, v) => s + v.total);
                final lucroDia = vd.fold(0.0, (s, v) => s + v.lucro);
                final valores = dias.map((dd) {
                  final cc = DateFormat('yyyy-MM-dd').format(dd);
                  return vendas.where((v) => DateFormat('yyyy-MM-dd').format(v.data) == cc).fold(0.0, (s, v) => s + v.total);
                }).toList();
                final maxV = valores.reduce((a, b) => a > b ? a : b);
                final max = maxV == 0 ? 1.0 : maxV;
                final pct = valorDia / max;
                final isHoje = chave == hojeChave();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 45,
                            child: Text(
                              isHoje ? 'Hoje' : DateFormat('EEE', 'pt_BR').format(dia).replaceAll('.', ''),
                              style: TextStyle(fontWeight: FontWeight.bold, color: isHoje ? roseEscuro : textoEscuro),
                            ),
                          ),
                          Text(DateFormat('dd/MM').format(dia), style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                          const Spacer(),
                          Text('${vd.length} venda(s)', style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                          const SizedBox(width: 8),
                          Text(reais(valorDia), style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 12,
                                backgroundColor: Colors.grey.shade100,
                                valueColor: AlwaysStoppedAnimation<Color>(isHoje ? dourado : rose),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('Lucro ${reais(lucroDia)}', style: const TextStyle(fontSize: 11, color: verdeLucro)),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Text('Ultimas vendas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const Spacer(),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  aba = 3;
                });
              },
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Vender +'),
            ),
          ],
        ),
        if (ultimas.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('Nenhuma venda ainda. Bora vender a primeira?')),
            ),
          ),
        ...ultimas.map(
          (v) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: rosaCard, borderRadius: BorderRadius.circular(12)),
                child: Icon(v.pagamento == 'Pix' ? Icons.pix : Icons.payments, color: roseEscuro),
              ),
              title: Text(
                '${v.cliente.isNotEmpty ? '${v.cliente} - ' : ''}${v.itens.map((i) => '${i.qtd}x ${i.produto}').join(', ')}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              subtitle: Text('${DateFormat('dd/MM HH:mm').format(v.data)} - ${v.pagamento}'),
              trailing: Text(reais(v.total), style: const TextStyle(fontWeight: FontWeight.bold, color: verdeLucro)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: fazerBackup,
            icon: const Icon(Icons.backup),
            label: const Text('Fazer backup'),
          ),
        ),
      ],
    );
  }

  Widget telaVender() {
    final filtrados = produtos.where((p) {
      return p.nome.toLowerCase().contains(busca.toLowerCase());
    }).toList();
    return Column(
      children: [
        cardVenderParaQuem(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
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
        ),
        Expanded(
          child: filtrados.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shopping_bag_outlined, size: 48, color: Colors.grey),
                      const SizedBox(height: 8),
                      Text(
                        produtos.isEmpty ? 'Cadastre seu primeiro produto no Estoque' : 'Nenhum produto encontrado',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      if (produtos.isEmpty)
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              aba = 2;
                            });
                          },
                          icon: const Icon(Icons.inventory_2),
                          label: const Text('Ir para Estoque'),
                        ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: filtrados.length,
                  itemBuilder: (_, i) {
                    final p = filtrados[i];
                    final q = carrinho[p.id] ?? 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: p.esgotado ? Colors.grey.shade200 : rosaCard,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                Icons.spa_outlined,
                                color: p.esgotado ? Colors.grey : roseEscuro,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.nome, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  Text(reais(p.preco), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                  if (p.esgotado)
                                    const Text('SEM ESTOQUE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red))
                                  else if (p.baixo)
                                    Text('ACABANDO! So ${p.qtd}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red))
                                  else
                                    Text('Estoque: ${p.qtd}', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                            if (q > 0) ...[
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                onPressed: () => remCarrinho(p),
                              ),
                              Text('$q', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                            Tooltip(
                              message: p.esgotado ? 'Sem estoque' : 'Adicionar ${p.nome} no carrinho',
                              child: IconButton(
                                icon: Icon(Icons.add_circle, size: 32, color: p.esgotado ? Colors.grey.shade300 : roseEscuro),
                                onPressed: p.esgotado ? null : () => addCarrinho(p),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (carrinho.isNotEmpty)
          Container(
            margin: const EdgeInsets.all(16),
            child: Tooltip(
              message: 'Ver carrinho e finalizar venda',
              child: InkWell(
                onTap: abrirCarrinho,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: roseEscuro,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shopping_cart_outlined, color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${clienteSel?.nome ?? ''} - $qtdCarrinho item(ns)', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                            Text(reais(totalCarrinho), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                          ],
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_up, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget telaEstoque() {
    final lista = produtos.where((p) {
      return p.nome.toLowerCase().contains(busca.toLowerCase());
    }).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar no estoque...',
                  ),
                  onChanged: (v) {
                    setState(() {
                      busca = v;
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'Cadastrar produto novo',
                child: FilledButton.icon(
                  onPressed: () => formProduto(),
                  icon: const Icon(Icons.add),
                  label: const Text('Novo'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: produtos.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('Nenhum produto ainda', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: lista.length,
                  itemBuilder: (_, i) {
                    final p = lista[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: p.esgotado ? Colors.grey.shade200 : rosaCard,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(Icons.spa_outlined, color: p.esgotado ? Colors.grey : roseEscuro),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text('Estoque: ${p.qtd} - Min: ${p.minimo}', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                  Text(reais(p.preco), style: const TextStyle(fontWeight: FontWeight.w600)),
                                  if (p.esgotado)
                                    const Text('ESGOTADO', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12))
                                  else if (p.baixo)
                                    Text('ACABANDO! So ${p.qtd}', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12)),
                                ],
                              ),
                            ),
                            Tooltip(
                              message: 'Editar ${p.nome} e somar estoque',
                              child: IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => formProduto(editar: p),
                              ),
                            ),
                            Tooltip(
                              message: 'Apagar ${p.nome}',
                              child: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => confirmarApagar(p),
                              ),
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

  Widget telaRelatorios() {
    final hoje = DateTime.now();
    final hojeStr = DateFormat('yyyy-MM-dd').format(hoje);
    final mesAtual = DateFormat('yyyy-MM').format(hoje);
    final inicioSemana = hoje.subtract(const Duration(days: 6));
    final vendasHoje = vendas.where((v) => DateFormat('yyyy-MM-dd').format(v.data) == hojeStr).toList();
    final vendasSemana = vendas.where((v) => v.data.isAfter(inicioSemana.subtract(const Duration(days: 1)))).toList();
    final vendasMes = vendas.where((v) => DateFormat('yyyy-MM').format(v.data) == mesAtual).toList();
    List<Venda> listaAtual;
    String tituloAtual;
    String emojiAtual;
    if (relatorioTab == 'Diario') {
      listaAtual = vendasHoje;
      tituloAtual = 'Relatorio Diario';
      emojiAtual = 'Hoje';
    } else if (relatorioTab == 'Semanal') {
      listaAtual = vendasSemana;
      tituloAtual = 'Relatorio Semanal';
      emojiAtual = 'Semana';
    } else {
      listaAtual = vendasMes;
      tituloAtual = 'Relatorio Mensal';
      emojiAtual = 'Mes';
    }
    final vendido = listaAtual.fold(0.0, (s, v) => s + v.total);
    final lucro = listaAtual.fold(0.0, (s, v) => s + v.lucro);
    final taxa = listaAtual.fold(0.0, (s, v) => s + v.taxa);
    final custoTotal = vendido - lucro - taxa;
    Widget botaoRel(String nome, IconData ic, String sub) {
      final ativo = relatorioTab == nome;
      return Expanded(
        child: Tooltip(
          message: 'Ver relatório $nome',
          child: InkWell(
            onTap: () {
              setState(() {
                relatorioTab = nome;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: BoxDecoration(
                color: ativo ? roseEscuro : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ativo ? roseEscuro : Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(ic, size: 22, color: ativo ? Colors.white : roseEscuro),
                  const SizedBox(height: 4),
                  Text(nome, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: ativo ? Colors.white : textoEscuro)),
                  Text(sub, style: TextStyle(fontSize: 10, color: ativo ? Colors.white70 : Colors.grey)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    Widget cardResumo(String titulo, String valor, IconData ic, Color cor, String sub) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: cor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(ic, color: cor, size: 20),
              ),
              const SizedBox(height: 10),
              Text(titulo, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
              Text(valor, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(sub, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: rosaCard, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.bar_chart_rounded, color: roseEscuro, size: 26),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Relatorios', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text('Acompanhe seu dinheiro com carinho', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, size: 14, color: verdeLucro),
                  const SizedBox(width: 4),
                  Text('${listaAtual.length} vendas', style: const TextStyle(fontWeight: FontWeight.bold, color: verdeLucro, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            botaoRel('Diario', Icons.today_rounded, 'so de hoje'),
            const SizedBox(width: 8),
            botaoRel('Semanal', Icons.date_range_rounded, '7 dias'),
            const SizedBox(width: 8),
            botaoRel('Mensal', Icons.calendar_month_rounded, 'o mes todo'),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [roseEscuro, Color(0xFFE8B4A8)]),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.spa, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text('$tituloAtual - $emojiAtual', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12)),
                  const Spacer(),
                  const Icon(Icons.favorite, color: Colors.white, size: 16),
                ],
              ),
              const SizedBox(height: 8),
              Text(reais(vendido), style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
              const Text('Total vendido', style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.trending_up, color: Colors.white, size: 14),
                              SizedBox(width: 4),
                              Text('Lucro', style: TextStyle(color: Colors.white70, fontSize: 11)),
                            ],
                          ),
                          Text(reais(lucro), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.wallet, color: Colors.white, size: 14),
                              SizedBox(width: 4),
                              Text('Entrou', style: TextStyle(color: Colors.white70, fontSize: 11)),
                            ],
                          ),
                          Text(reais(vendido - taxa), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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
            cardResumo('VENDEU', reais(vendido), Icons.shopping_bag_rounded, roseEscuro, '${listaAtual.length} vendas'),
            const SizedBox(width: 10),
            cardResumo('CUSTO', reais(custoTotal), Icons.inventory_rounded, Colors.orange, 'o que voce pagou'),
            const SizedBox(width: 10),
            cardResumo('LUCRO', reais(lucro), Icons.attach_money_rounded, verdeLucro, 'seu ganho'),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.receipt_long_rounded, color: roseEscuro),
                    SizedBox(width: 8),
                    Text('Vendas detalhadas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Todas as vendas de $emojiAtual', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                const SizedBox(height: 14),
                if (listaAtual.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: rosaFundo, borderRadius: BorderRadius.circular(14)),
                    child: const Column(
                      children: [
                        Icon(Icons.shopping_bag_outlined, size: 36, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Nenhuma venda nesse periodo.'),
                        Text('Bora vender a primeira?', style: TextStyle(color: roseEscuro, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ...listaAtual.reversed.map(
                  (v) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: rosaFundo,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                          child: Icon(
                            v.pagamento == 'Pix' ? Icons.pix : v.pagamento == 'Dinheiro' ? Icons.money_rounded : Icons.credit_card_rounded,
                            color: roseEscuro,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${v.cliente.isNotEmpty ? '${v.cliente} - ' : ''}${v.itens.map((i) => '${i.qtd}x ${i.produto}').join(', ')}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today, size: 11, color: Colors.grey.shade500),
                                  const SizedBox(width: 4),
                                  Text(DateFormat('dd/MM HH:mm').format(v.data), style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                                  const SizedBox(width: 8),
                                  Icon(Icons.payments, size: 11, color: Colors.grey.shade500),
                                  const SizedBox(width: 4),
                                  Text(v.pagamento, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.trending_up, size: 11, color: verdeLucro),
                                  const SizedBox(width: 4),
                                  Text('Lucro ${reais(v.lucro)}', style: const TextStyle(color: verdeLucro, fontSize: 11, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(reais(v.total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: rosaCard, borderRadius: BorderRadius.circular(10)),
                              child: Text(v.pagamento, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: roseEscuro)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3E0),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.shade100),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Taxas da maquininha: ${reais(taxa)} - Custo total: ${reais(custoTotal)}', style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TelaFormProduto extends StatefulWidget {
  final Produto? editar;
  final Function(Produto) onSalvar;
  final List<String> nomesExistentes;
  const TelaFormProduto({
    super.key,
    this.editar,
    required this.onSalvar,
    this.nomesExistentes = const [],
  });
  @override
  State<TelaFormProduto> createState() => _TelaFormProdutoState();
}

class _TelaFormProdutoState extends State<TelaFormProduto> {
  late TextEditingController nome;
  late TextEditingController custo;
  late TextEditingController preco;
  late TextEditingController qtd;
  late TextEditingController minimo;
  bool porCaixa = false;
  final valorCaixaCtl = TextEditingController();
  final qtdPorCaixaCtl = TextEditingController(text: '12');
  final qtdCaixasCtl = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    nome = TextEditingController(text: widget.editar?.nome ?? '');
    custo = TextEditingController(
      text: widget.editar != null && widget.editar!.custo > 0
          ? widget.editar!.custo.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    preco = TextEditingController(
      text: widget.editar != null && widget.editar!.preco > 0
          ? widget.editar!.preco.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    qtd = TextEditingController(text: widget.editar != null ? '0' : '');
    minimo = TextEditingController(
      text: widget.editar != null ? widget.editar!.minimo.toString() : '1',
    );
    if (widget.editar != null) {
      qtdCaixasCtl.text = '0';
    }
  }

  double get valorCaixa => lerValor(valorCaixaCtl.text);
  int get qtdPorCaixa => int.tryParse(qtdPorCaixaCtl.text) ?? 0;
  int get qtdCaixas => int.tryParse(qtdCaixasCtl.text) ?? 0;
  double get custoPorUnidade {
    if (qtdPorCaixa == 0) return 0;
    return valorCaixa / qtdPorCaixa;
  }
  int get totalUnidades => qtdPorCaixa * qtdCaixas;

  void erro(String t) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void salvarProd() {
    if (nome.text.trim().isEmpty) {
      erro('Preencha o nome');
      return;
    }
    if (lerValor(preco.text) <= 0) {
      erro('Preencha o preco');
      return;
    }
    if (widget.editar == null &&
        widget.nomesExistentes.contains(nome.text.trim().toLowerCase())) {
      erro('Ja tem esse produto! Edite para SOMAR.');
      return;
    }
    double custoFinal;
    int qtdFinal;
    if (porCaixa) {
      if (valorCaixaCtl.text.trim().isEmpty && widget.editar == null) {
        erro('Preencha valor da caixa');
        return;
      }
      if (qtdPorCaixa <= 0) {
        erro('Preencha qtd por caixa');
        return;
      }
      if (widget.editar != null && valorCaixaCtl.text.trim().isEmpty) {
        custoFinal = widget.editar!.custo;
        qtdFinal = widget.editar!.qtd + totalUnidades;
      } else {
        custoFinal = custoPorUnidade;
        qtdFinal = widget.editar != null
            ? widget.editar!.qtd + totalUnidades
            : totalUnidades;
      }
    } else {
      if (lerValor(custo.text) <= 0) {
        erro('Preencha o custo');
        return;
      }
      if (widget.editar == null && (int.tryParse(qtd.text) ?? 0) <= 0) {
        erro('Preencha quantas unidades');
        return;
      }
      custoFinal = lerValor(custo.text);
      qtdFinal = widget.editar != null
          ? widget.editar!.qtd + (int.tryParse(qtd.text) ?? 0)
          : (int.tryParse(qtd.text) ?? 0);
    }
    final novo = Produto(
      id: widget.editar?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      nome: nome.text.trim(),
      custo: custoFinal,
      preco: lerValor(preco.text),
      qtd: qtdFinal,
      minimo: int.tryParse(minimo.text) ?? 1,
    );
    widget.onSalvar(novo);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = MediaQuery.of(context).size.width > 800;
    return Scaffold(
      backgroundColor: rosaFundo,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: rosaCard,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.spa_rounded, color: roseEscuro),
            ),
            const SizedBox(width: 10),
            Text(
              widget.editar == null
                  ? 'Novo produto'
                  : 'Editar produto - Somar estoque',
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: isWeb
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: formularioProduto()),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: exemploVerdeLado()),
                    ],
                  )
                : Column(
                    children: [
                      formularioProduto(),
                      const SizedBox(height: 16),
                      exemploVerdeLado(),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget formularioProduto() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.label_rounded, size: 16, color: roseEscuro),
            SizedBox(width: 6),
            Text('Nome do produto', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: nome,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Ex: Perfume Quasar, Avon',
            prefixIcon: Icon(Icons.spa_rounded),
          ),
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 20),
        const Row(
          children: [
            Icon(Icons.how_to_reg_rounded, size: 16, color: roseEscuro),
            SizedBox(width: 6),
            Text('Como voce quer cadastrar?', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: 'Cadastrar 1 por 1',
                child: InkWell(
                  onTap: () {
                    setState(() {
                      porCaixa = false;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: !porCaixa ? const Color(0xFF8D5A4A) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: !porCaixa ? const Color(0xFF8D5A4A) : Colors.grey.shade300,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.spa_rounded, color: !porCaixa ? Colors.white : roseEscuro),
                        const SizedBox(height: 4),
                        Text(
                          'Por Unidade',
                          style: TextStyle(fontWeight: FontWeight.bold, color: !porCaixa ? Colors.white : textoEscuro),
                        ),
                        Text(
                          '1 por 1',
                          style: TextStyle(fontSize: 11, color: !porCaixa ? Colors.white70 : Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Tooltip(
                message: 'Cadastrar por caixa, ex: caixa com 12',
                child: InkWell(
                  onTap: () {
                    setState(() {
                      porCaixa = true;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: porCaixa ? const Color(0xFF8D5A4A) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: porCaixa ? const Color(0xFF8D5A4A) : Colors.grey.shade300,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.inventory_2_rounded, color: porCaixa ? Colors.white : roseEscuro),
                        const SizedBox(height: 4),
                        Text(
                          'Por Caixa',
                          style: TextStyle(fontWeight: FontWeight.bold, color: porCaixa ? Colors.white : textoEscuro),
                        ),
                        Text(
                          'Ex: caixa com 12',
                          style: TextStyle(fontSize: 11, color: porCaixa ? Colors.white70 : Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.editar != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_rounded, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Estoque atual de ${widget.editar!.nome}: ${widget.editar!.qtd} unidades. Voce vai SOMAR!',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blue),
                  ),
                ),
              ],
            ),
          ),
        if (widget.editar != null) const SizedBox(height: 16),
            if (porCaixa) ...[
          const Row(
            children: [
              Icon(Icons.attach_money_rounded, size: 16, color: roseEscuro),
              SizedBox(width: 6),
              Text('Valor da caixa', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: valorCaixaCtl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
            ],
            decoration: const InputDecoration(
              prefixText: 'R\$ ',
              hintText: 'Ex: 150',
              prefixIcon: Icon(Icons.payments_rounded),
            ),
            onChanged: (_) {
              setState(() {});
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Qtd por caixa', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: qtdPorCaixaCtl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: '12',
                        prefixIcon: Icon(Icons.numbers_rounded),
                      ),
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Qtd de caixas', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: qtdCaixasCtl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: '1',
                        prefixIcon: Icon(Icons.inventory_rounded),
                      ),
                      onChanged: (_) {
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: Colors.green, size: 16),
                    SizedBox(width: 6),
                    Text('Calculado automaticamente:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
                const SizedBox(height: 8),
                if (valorCaixa <= 0 || qtdPorCaixa <= 0)
                  const Text('Ex: Caixa R\$ 150 com 12 = R\$ 12,50 por unidade')
                else
                  Text(
                    '${reais(valorCaixa)} / $qtdPorCaixa = ${reais(custoPorUnidade)} por unidade - Total $totalUnidades unidades',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ] else ...[
          const Row(
            children: [
              Icon(Icons.attach_money_rounded, size: 16, color: roseEscuro),
              SizedBox(width: 6),
              Text('Custo por unidade (voce pagou)', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: custo,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
            ],
            decoration: const InputDecoration(
              prefixText: 'R\$ ',
              hintText: 'Ex: 50 ou 50,00',
              prefixIcon: Icon(Icons.shopping_bag_rounded),
            ),
            onChanged: (_) {
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.inventory_rounded, size: 16, color: roseEscuro),
              const SizedBox(width: 6),
              Text(
                widget.editar != null ? 'Adicionar quantas unidades?' : 'Em estoque',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: qtd,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              hintText: widget.editar != null ? '0 = so atualiza valor' : '0',
              prefixIcon: const Icon(Icons.numbers_rounded),
            ),
            onChanged: (_) {
              setState(() {});
            },
          ),
          const SizedBox(height: 16),
        ],
        const Row(
          children: [
            Icon(Icons.sell_rounded, size: 16, color: roseEscuro),
            SizedBox(width: 6),
            Text('Preco de venda por unidade', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: preco,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
          ],
          decoration: const InputDecoration(
            prefixText: 'R\$ ',
            hintText: 'Ex: 80',
            prefixIcon: Icon(Icons.price_check_rounded),
          ),
          onChanged: (_) {
            setState(() {});
          },
        ),
        const SizedBox(height: 16),
        const Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 16, color: roseEscuro),
            SizedBox(width: 6),
            Text('Avisar quando estoque chegar em', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: minimo,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: '1',
            prefixIcon: Icon(Icons.notifications_active_rounded),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: Tooltip(
            message: 'Salvar produto no estoque',
            child: FilledButton.icon(
              onPressed: salvarProd,
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text(
                'Salvar',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: rose,
                foregroundColor: roseEscuro,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget exemploVerdeLado() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.green.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_rounded, color: Colors.green, size: 20),
              SizedBox(width: 6),
              Text(
                'Calculado automaticamente:',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Exemplo:', style: TextStyle(fontWeight: FontWeight.bold, color: textoEscuro)),
          const SizedBox(height: 6),
          const Row(
            children: [
              Icon(Icons.shopping_bag_rounded, size: 14, color: Colors.green),
              SizedBox(width: 6),
              Text('Custo R\$ 50,00 por unidade'),
            ],
          ),
          const SizedBox(height: 4),
          const Row(
            children: [
              Icon(Icons.inventory_rounded, size: 14, color: Colors.green),
              SizedBox(width: 6),
              Text('10 unidades'),
            ],
          ),
          const SizedBox(height: 4),
          const Row(
            children: [
              Icon(Icons.calculate_rounded, size: 14, color: Colors.green),
              SizedBox(width: 6),
              Text('50 x 10 = R\$ 500,00 custo total'),
            ],
          ),
          const SizedBox(height: 4),
          const Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 14, color: Colors.green),
              SizedBox(width: 6),
              Expanded(child: Text('Voce vai ter 10 unidades no estoque')),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.inventory_2_rounded, size: 16, color: roseEscuro),
              SizedBox(width: 6),
              Text('Por Caixa:', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Caixa R\$ 150,00 com 12 unidades'),
          const Text('150 / 12 = R\$ 12,50 por unidade'),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_rounded, size: 16, color: roseEscuro),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Se editar, o valor vai SOMAR no estoque, nao vai zerar!',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: roseEscuro),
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

class TelaPrecificacao extends StatefulWidget {
  const TelaPrecificacao({super.key});
  @override
  State<TelaPrecificacao> createState() => _TelaPrecificacaoState();
}

class _TelaPrecificacaoState extends State<TelaPrecificacao> {
  final custoCtl = TextEditingController(text: '100,00');
  final embalagemCtl = TextEditingController(text: '5,00');
  final outrosCtl = TextEditingController(text: '0,00');
  final taxaCtl = TextEditingController(text: '4');
  final margemCtl = TextEditingController(text: '50');
  String calcTexto = '0';
  String calcHistorico = '';
  double? calcPrimeiro;
  String? calcOperacao;

  void calcClicou(String v) {
    setState(() {
      if (v == 'C') {
        calcTexto = '0';
        calcHistorico = '';
        calcPrimeiro = null;
        calcOperacao = null;
        return;
      }
      if (v == '%') {
        final atual = double.tryParse(calcTexto.replaceAll(',', '.')) ?? 0;
        if (calcPrimeiro != null && calcOperacao != null) {
          final res = calcPrimeiro! * atual / 100;
          calcTexto = res.toStringAsFixed(2).replaceAll('.', ',');
          calcHistorico = '$calcPrimeiro $calcOperacao $atual% =';
        } else {
          final res = atual / 100;
          calcTexto = res.toString().replaceAll('.', ',');
        }
        return;
      }
      if (v == '=') {
        if (calcPrimeiro != null && calcOperacao != null) {
          final s = double.tryParse(calcTexto.replaceAll(',', '.')) ?? 0;
          double r = 0;
          if (calcOperacao == '+') r = calcPrimeiro! + s;
          if (calcOperacao == '-') r = calcPrimeiro! - s;
          if (calcOperacao == 'x') r = calcPrimeiro! * s;
          if (calcOperacao == '/') r = s == 0 ? 0 : calcPrimeiro! / s;
          calcHistorico = '${calcPrimeiro!.toStringAsFixed(0)} $calcOperacao ${s.toStringAsFixed(0)} =';
          calcTexto = r.toStringAsFixed(2).replaceAll('.', ',');
          calcPrimeiro = null;
          calcOperacao = null;
        }
        return;
      }
      if (v == '+' || v == '-' || v == 'x' || v == '/') {
        if (calcPrimeiro != null && calcOperacao != null && calcTexto != '0') {
          calcClicou('=');
        }
        calcPrimeiro = double.tryParse(calcTexto.replaceAll(',', '.')) ?? 0;
        calcOperacao = v;
        calcHistorico = '$calcTexto $v';
        calcTexto = '0';
        return;
      }
      if (calcTexto == '0' && v != ',') {
        calcTexto = v;
      } else {
        if (v == ',' && calcTexto.contains(',')) return;
        calcTexto += v;
      }
    });
  }

  double get custoCompra => lerValor(custoCtl.text);
  double get embalagem => lerValor(embalagemCtl.text);
  double get outros => lerValor(outrosCtl.text);
  double get taxaPct => lerValor(taxaCtl.text);
  double get margemPct => lerValor(margemCtl.text);
  double get custoTotal => custoCompra + embalagem + outros;
  double get lucroDesejado => custoTotal * margemPct / 100;
  double get precoSemTaxa => custoTotal + lucroDesejado;
  double get precoFinal {
    if (taxaPct >= 100) return precoSemTaxa;
    return precoSemTaxa / (1 - taxaPct / 100);
  }
  double get taxaValor => precoFinal - precoSemTaxa;

  Widget campo(
    String titulo,
    String subtitulo,
    TextEditingController ctl, {
    String prefix = 'R\$ ',
    String hint = '',
    IconData icone = Icons.attach_money,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icone, size: 14, color: roseEscuro),
            const SizedBox(width: 4),
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        TextField(
          controller: ctl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
          ],
          decoration: InputDecoration(
            prefixText: prefix,
            hintText: hint,
            prefixIcon: Icon(icone),
          ),
          onChanged: (_) {
            setState(() {});
          },
        ),
        const SizedBox(height: 2),
        Text(subtitulo, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget botaoCalc(String v, {Color? cor}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Tooltip(
          message: 'Calculadora: $v',
          child: InkWell(
            onTap: () {
              if (v == 'Apagar') {
                setState(() {
                  if (calcTexto.length > 1) {
                    calcTexto = calcTexto.substring(0, calcTexto.length - 1);
                  } else {
                    calcTexto = '0';
                  }
                });
              } else {
                calcClicou(v);
              }
            },
            child: Container(
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cor ?? Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Text(
                v,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: cor != null ? Colors.white : textoEscuro,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget calculadora() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calculate, color: roseEscuro, size: 18),
              SizedBox(width: 6),
              Text('Calculadora rapida', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: rosaFundo, borderRadius: BorderRadius.circular(10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  calcHistorico.isEmpty ? ' ' : calcHistorico,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
                Text(calcTexto, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [botaoCalc('C', cor: Colors.red.shade400), botaoCalc('%', cor: dourado), botaoCalc('/', cor: roseEscuro), botaoCalc('x', cor: roseEscuro)]),
          Row(children: [botaoCalc('7'), botaoCalc('8'), botaoCalc('9'), botaoCalc('-', cor: roseEscuro)]),
          Row(children: [botaoCalc('4'), botaoCalc('5'), botaoCalc('6'), botaoCalc('+', cor: roseEscuro)]),
          Row(children: [botaoCalc('1'), botaoCalc('2'), botaoCalc('3'), botaoCalc('=', cor: verdeLucro)]),
          Row(children: [botaoCalc('0'), botaoCalc(','), botaoCalc('00'), botaoCalc('Apagar', cor: Colors.grey)]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.of(context).size.width;
    final isWeb = largura > 900;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Row(
          children: [
            Icon(Icons.calculate, color: roseEscuro),
            SizedBox(width: 8),
            Text('Precificacao', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        Text('Descubra por quanto vender sem tomar prejuizo.', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        const SizedBox(height: 16),
        if (isWeb)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: formulario()),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    exemplo(),
                    const SizedBox(height: 16),
                    calculadora(),
                  ],
                ),
              ),
            ],
          )
        else ...[
          formulario(),
          const SizedBox(height: 16),
          exemplo(),
          const SizedBox(height: 16),
          calculadora(),
        ],
      ],
    );
  }

  Widget formulario() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        campo('Custo da compra', 'Quanto voce pagou pelo produto?', custoCtl, hint: '100,00', icone: Icons.shopping_bag_rounded),
        const SizedBox(height: 14),
        campo('Embalagem', 'Caixinha, lacinho, sacolinha...', embalagemCtl, hint: '5,00', icone: Icons.card_giftcard_rounded),
        const SizedBox(height: 14),
        campo('Outros custos', 'Frete, gasolina, etc.', outrosCtl, hint: '0,00', icone: Icons.local_shipping_rounded),
        const SizedBox(height: 14),
        campo('Taxa da maquininha (%)', 'Se vender no Pix ou dinheiro, coloque 0', taxaCtl, prefix: '% ', hint: '4', icone: Icons.percent_rounded),
        const SizedBox(height: 14),
        campo('Margem de lucro (%)', 'Quanto voce quer ganhar em cima?', margemCtl, prefix: '% ', hint: '50', icone: Icons.trending_up_rounded),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.green.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: verdeLucro),
                  SizedBox(width: 6),
                  Text('Venda por:', style: TextStyle(fontWeight: FontWeight.bold, color: verdeLucro, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 6),
              Text(reais(precoFinal), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: verdeLucro)),
              Text(
                'Custo total ${reais(custoTotal)} + Lucro ${reais(lucroDesejado)} + Taxa ${reais(taxaValor)}',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Lucro por venda', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(reais(lucroDesejado), style: const TextStyle(fontWeight: FontWeight.bold, color: verdeLucro)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Custo total', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(reais(custoTotal), style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget exemplo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_rounded, color: dourado),
              SizedBox(width: 6),
              Text('Exemplo:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 10),
          const Text('Comprou por R\$ 100,00'),
          const Text('Embalagem R\$ 5,00'),
          const Text('Custo total R\$ 105,00'),
          const Text('Quer lucrar 50% = R\$ 52,50'),
          const Text('Sem taxa: vender por R\$ 157,50'),
          const SizedBox(height: 8),
          const Text(
            'Com taxa de 4%: 157,50 / 0,96 = R\$ 164,06',
            style: TextStyle(fontWeight: FontWeight.bold, color: roseEscuro),
          ),
          const SizedBox(height: 8),
          const Text(
            'Se vender mais barato que o custo total, voce toma prejuizo!',
            style: TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
      ),
    );
  }
}

class SelecionarProdutos extends StatefulWidget {
  final List<Produto> produtos;
  const SelecionarProdutos({super.key, required this.produtos});
  @override
  State<SelecionarProdutos> createState() => _SelecionarProdutosState();
}

class _SelecionarProdutosState extends State<SelecionarProdutos> {
  Map<int, int> qtds = {};
  Map<int, TextEditingController> valores = {};

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 600),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Row(
              children: [
                Icon(Icons.shopping_bag, color: roseEscuro),
                SizedBox(width: 8),
                Text('Selecione os produtos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: widget.produtos.isEmpty
                  ? const Center(child: Text('Nenhum produto cadastrado ainda.'))
                  : ListView.builder(
                      itemCount: widget.produtos.length,
                      itemBuilder: (_, i) {
                        final p = widget.produtos[i];
                        final q = qtds[i] ?? 0;
                        valores.putIfAbsent(
                          i,
                          () => TextEditingController(
                            text: p.preco.toStringAsFixed(2).replaceAll('.', ','),
                          ),
                        );
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(p.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                      onPressed: () {
                                        setState(() {
                                          if (q > 0) qtds[i] = q - 1;
                                        });
                                      },
                                    ),
                                    Text('$q', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle, color: roseEscuro),
                                      onPressed: () {
                                        setState(() {
                                          qtds[i] = q + 1;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: valores[i],
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'[0-9,]')),
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Valor que vai cobrar',
                                    prefixText: 'R\$ ',
                                    prefixIcon: Icon(Icons.attach_money),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                    label: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      final lista = <ProdutoDevedor>[];
                      qtds.forEach((i, q) {
                        if (q > 0) {
                          lista.add(
                            ProdutoDevedor(
                              nome: widget.produtos[i].nome,
                              qtd: q,
                              valorDigitado: lerValor(valores[i]?.text ?? '0'),
                            ),
                          );
                        }
                      });
                      Navigator.pop(context, lista);
                    },
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Confirmar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
