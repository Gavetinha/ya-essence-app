import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('pt_BR');
    runApp(const YaApp());
  } catch (e, stack) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Text(
                'ERRO:\n\n$e\n\n$stack',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String reais(double v) {
  return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(v);
}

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

const rosaFundo = Color(0xFFFFF6F8);
const rosaCard = Color(0xFFFDECF0);
const rose = Color(0xFFF8BBD0);
const roseEscuro = Color(0xFFAD1457);
const dourado = Color(0xFFD4A98A);
const textoEscuro = Color(0xFF3E2A28);
const verde = Color(0xFF1A9E6B);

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
  double valor;

  ProdutoDevedor({
    required this.nome,
    required this.qtd,
    required this.valor,
  });

  Map<String, dynamic> toJson() {
    return {'nome': nome, 'qtd': qtd, 'valor': valor};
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
  int parcelas;
  List<ProdutoDevedor> produtos;

  Devedor({
    required this.nome,
    required this.cidade,
    required this.endereco,
    required this.telefone,
    required this.data,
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
      'data': data,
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
      data: j['data'],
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
        colorScheme: ColorScheme.fromSeed(
          seedColor: rose,
          primary: roseEscuro,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: rosaFundo,
          foregroundColor: textoEscuro,
          elevation: 0,
          centerTitle: false,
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
            padding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 20,
            ),
          ),
        ),
      ),
      home: const TelaBoasVindas(),
    );
  }
}

class TelaBoasVindas extends StatelessWidget {
  const TelaBoasVindas({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: rosaFundo,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: dourado, width: 3),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/logo.png',
                    width: 150,
                    height: 150,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return Container(
                        width: 150,
                        height: 150,
                        color: rosaCard,
                        child: const Center(
                          child: Text(
                            'YA',
                            style: TextStyle(
                              fontSize: 52,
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
              const SizedBox(height: 20),
              const Text(
                'YA Essence',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: textoEscuro,
                ),
              ),
              const Text(
                'Seu app de vendas, na palma da mão',
                style: TextStyle(fontSize: 14, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HomeApp(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.waving_hand),
                  label: const Text(
                    'Entrar, Laninha',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Feito pra ser rápido e fácil',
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
  String relTab = 'Diario';
  bool carregando = true;

  @override
  void initState() {
    super.initState();
    carregar();
  }

  Future<void> carregar() async {
    try {
      final p = await SharedPreferences.getInstance();
      setState(() {
        final sp = p.getString('produtos_v2');
        if (sp != null) {
          produtos = (jsonDecode(sp) as List)
              .map((e) => Produto.fromJson(e))
              .toList();
        }
        final sv = p.getString('vendas_v2');
        if (sv != null) {
          vendas = (jsonDecode(sv) as List)
              .map((e) => Venda.fromJson(e))
              .toList();
        }
        final sd = p.getString('devedores_v2');
        if (sd != null) {
          devedores = (jsonDecode(sd) as List)
              .map((e) => Devedor.fromJson(e))
              .toList();
        }
        final sc = p.getString('clientes_v2');
        if (sc != null) {
          clientes = (jsonDecode(sc) as List)
              .map((e) => Cliente.fromJson(e))
              .toList();
        }
        final sr = p.getString('reservas_v2');
        if (sr != null) {
          reservas = (jsonDecode(sr) as List)
              .map((e) => Reserva.fromJson(e))
              .toList();
        }
        carregando = false;
      });
    } catch (_) {
      final p = await SharedPreferences.getInstance();
      await p.clear();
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
    final o = Overlay.of(context);
    late OverlayEntry e;
    e = OverlayEntry(
      builder: (_) => Positioned(
        top: 16,
        right: 16,
        left: 16,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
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
      ),
    );
    o.insert(e);
    Future.delayed(const Duration(seconds: 2), () => e.remove());
  }

  Produto? prodPorId(String id) {
    try {
      return produtos.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }

  List<Venda> get hojeList {
    return vendas.where((v) {
      return DateFormat('yyyy-MM-dd').format(v.data) ==
          DateFormat('yyyy-MM-dd').format(DateTime.now());
    }).toList();
  }

  double get vendidoHoje {
    return hojeList.fold(0, (s, v) => s + v.total);
  }

  double get lucroHoje {
    return hojeList.fold(0.0, (s, v) => s + v.lucro);
  }

  double get totalCarrinho {
    return carrinho.entries.fold(
      0,
      (s, e) => s + (prodPorId(e.key)?.preco ?? 0) * e.value,
    );
  }

  int get qtdCarrinho {
    return carrinho.values.fold(0, (a, b) => a + b);
  }

  void ir(int i) {
    setState(() {
      aba = i;
    });
  }

  void formCliente({Cliente? editar}) {
    final n = TextEditingController(text: editar?.nome ?? '');
    final cid = TextEditingController(text: editar?.cidade ?? '');
    final e = TextEditingController(text: editar?.endereco ?? '');
    final num = TextEditingController(text: editar?.numero ?? '');
    final c = TextEditingController(text: editar?.celular ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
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
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: rosaCard,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.person_add,
                        color: roseEscuro,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      editar == null ? 'Nova Cliente' : 'Editar Cliente',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: n,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nome *',
                    hintText: 'Ex: Maria Silva',
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: cid,
                  decoration: const InputDecoration(
                    labelText: 'Cidade *',
                    hintText: 'Uirauna',
                    prefixIcon: Icon(Icons.location_city),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: e,
                  decoration: const InputDecoration(
                    labelText: 'Endereço *',
                    hintText: 'Rua das Flores',
                    prefixIcon: Icon(Icons.home),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: num,
                  decoration: const InputDecoration(
                    labelText: 'Número da casa',
                    hintText: '123 ou vazio = S/N',
                    prefixIcon: Icon(Icons.tag),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Celular com DDD *',
                    hintText: '(83) 99999-9999',
                    prefixIcon: Icon(Icons.phone),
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
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      if (n.text.trim().isEmpty ||
                          cid.text.trim().isEmpty ||
                          e.text.trim().isEmpty) {
                        msg('Preencha nome, cidade e endereço!');
                        return;
                      }
                      if (!celularValido(c.text)) {
                        msg('Celular incompleto!');
                        return;
                      }
                      final novo = Cliente(
                        id: editar?.id ??
                            DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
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
                    icon: const Icon(Icons.check),
                    label: const Text('Salvar Cliente'),
                  ),
                ),
                const SizedBox(height: 20),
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
      builder: (ctx) {
        return Container(
          constraints: const BoxConstraints(maxHeight: 600),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Vender para quem?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Escolha a cliente pra vender rapidinho',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: clientes.isEmpty
                    ? const Center(
                        child: Text('Nenhuma cliente ainda'),
                      )
                    : ListView.builder(
                        itemCount: clientes.length,
                        itemBuilder: (_, i) {
                          final cl = clientes[i];
                          return Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: rosaCard,
                                child: Icon(
                                  Icons.person,
                                  color: roseEscuro,
                                ),
                              ),
                              title: Text(
                                cl.nome,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${cl.cidade} - ${cl.celular}',
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 14,
                              ),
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
      msg('Pra quem vai vender? Escolhe a pessoa');
      selecionarCliente();
      return;
    }
    final atual = carrinho[p.id] ?? 0;
    if (atual >= p.qtd) {
      msg('Só tem ${p.qtd} de ${p.nome}');
      return;
    }
    setState(() {
      carrinho[p.id] = atual + 1;
    });
  }

  void finalizarVenda() {
    if (carrinho.isEmpty) return;
    String forma = 'Pix';
    int parcelas = 1;
    final taxaCtl = TextEditingController();
    final parcCtl = TextEditingController(text: '1');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setD) {
            final comTaxa = forma == 'Debito' || forma == 'Credito';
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
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            reais(totalCarrinho),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: roseEscuro,
                            ),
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
                          .map(
                            (f) => ChoiceChip(
                              label: Text(f),
                              selected: forma == f,
                              selectedColor: rose,
                              onSelected: (_) {
                                setD(() => forma = f);
                              },
                            ),
                          )
                          .toList(),
                    ),
                    if (comTaxa) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: taxaCtl,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9,]'),
                          ),
                        ],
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
                        children: [1, 2, 3, 6, 12]
                            .map(
                              (n) => ChoiceChip(
                                label: Text('${n}x'),
                                selected: parcelas == n,
                                selectedColor: rose,
                                onSelected: (_) {
                                  setD(() {
                                    parcelas = n;
                                    parcCtl.text = '$n';
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: () {
                          final pct =
                              comTaxa ? lerValor(taxaCtl.text) : 0;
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
                          final nomeC = clienteSel!.nome;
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
                                parcelas:
                                    forma == 'Credito' ? parcelas : 1,
                                cliente: nomeC,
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
                          msg('Venda pra $nomeC feita!');
                          setState(() {
                            aba = 0;
                          });
                        },
                        icon: const Icon(Icons.check_circle),
                        label: Text(
                          'Confirmar - ${reais(totalCarrinho)}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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
  }

  Widget telaInicio() {
    final ultimas = vendas.reversed.take(4).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/logo.png',
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    width: 52,
                    height: 52,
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
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Olá, Laninha 💖',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    DateFormat(
                      "EEEE, d 'de' MMMM",
                      'pt_BR',
                    ).format(DateTime.now()),
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.favorite, color: rose),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [roseEscuro, Color(0xFFE8B4A8)],
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'HOJE VOCÊ VENDEU',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              Text(
                reais(vendidoHoje),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Lucro: ${reais(lucroHoje)} • ${hojeList.length} vendas',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 64,
          child: FilledButton.icon(
            onPressed: () => ir(2),
            icon: const Icon(Icons.point_of_sale, size: 28),
            label: const Text(
              'VENDER AGORA',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _miniCard(
                'A receber',
                reais(
                  devedores.where((d) => !d.pago).fold(
                    0.0,
                    (s, d) => s +
                        d.produtos.fold(
                          0.0,
                          (a, p) => a + p.qtd * p.valor,
                        ),
                  ),
                ),
                Icons.book,
                Colors.red,
                () => ir(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _miniCard(
                'Clientes',
                '${clientes.length}',
                Icons.people,
                roseEscuro,
                () => ir(1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          'Últimas vendas',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        const SizedBox(height: 10),
        if (ultimas.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'Nenhuma venda ainda. Bora vender a primeira?',
                ),
              ),
            ),
          ),
        ...ultimas.map(
          (v) => Card(
            child: ListTile(
              leading: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: rosaCard,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  v.pagamento == 'Pix'
                      ? Icons.qr_code
                      : Icons.payments,
                  color: roseEscuro,
                ),
              ),
              title: Text(
                '${v.cliente.isNotEmpty ? '${v.cliente} - ' : ''}${v.itens.map((i) => '${i.qtd}x ${i.produto}').join(', ')}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(DateFormat('dd/MM HH:mm').format(v.data)),
              trailing: Text(
                reais(v.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: verde,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniCard(
    String t,
    String v,
    IconData ic,
    Color cor,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ic, color: cor),
            const SizedBox(height: 8),
            Text(
              t,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            Text(
              v,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget telaClientesApp() {
    final tabs = ['Clientes', 'Devedores', 'Reservas'];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: List.generate(3, (i) {
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => abaCliente = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: abaCliente == i ? rose : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          tabs[i],
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: abaCliente == i
                                ? roseEscuro
                                : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        if (abaCliente == 0) Expanded(child: _listaClientes()),
        if (abaCliente == 1) Expanded(child: _listaDevedores()),
        if (abaCliente == 2) Expanded(child: _listaReservas()),
      ],
    );
  }

  Widget _listaClientes() {
    final f = clientes
        .where(
          (c) => c.nome.toLowerCase().contains(
            buscaCliente.toLowerCase(),
          ),
        )
        .toList();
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
                    hintText: 'Buscar cliente...',
                  ),
                  onChanged: (v) => setState(() => buscaCliente = v),
                ),
              ),
              const SizedBox(width: 10),
              FloatingActionButton.small(
                onPressed: () => formCliente(),
                backgroundColor: roseEscuro,
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ],
          ),
        ),
        Expanded(
          child: f.isEmpty
              ? const Center(child: Text('Nenhuma cliente ainda'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: f.length,
                  itemBuilder: (_, i) {
                    final cl = f[i];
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
                        subtitle: Text(
                          '${cl.cidade} - ${cl.endereco}\n${cl.celular}',
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: roseEscuro,
                          ),
                          onPressed: () => formCliente(editar: cl),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _listaDevedores() {
    if (devedores.isEmpty) {
      return const Center(child: Text('Nenhum devedor'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: devedores.length,
      itemBuilder: (_, i) {
        final d = devedores[i];
        final total = d.produtos.fold(
          0.0,
          (s, e) => s + e.qtd * e.valor,
        );
        return Card(
          color: d.pago
              ? const Color(0xFFE8F5E9)
              : const Color(0xFFFFEBEE),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        d.nome,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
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
                        d.pago ? 'PAGO' : 'NÃO PAGO',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Text('${d.cidade} - ${d.telefone}'),
                Text(
                  'Total: ${reais(total)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: roseEscuro,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          setState(() => d.pago = true);
                          salvar();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        child: const Text('Pago'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => d.pago = false);
                          salvar();
                        },
                        child: const Text('Não pago'),
                      ),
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
      padding: const EdgeInsets.all(16),
      itemCount: reservas.length,
      itemBuilder: (_, i) {
        final r = reservas[i];
        return Card(
          child: ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.bookmark, color: dourado),
            ),
            title: Text(
              r.clienteNome,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${r.qtd} x ${r.produtoNome} - ${r.data}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () async {
                final p = prodPorId(r.produtoId);
                setState(() {
                  if (p != null) p.qtd += r.qtd;
                  reservas.remove(r);
                });
                salvar();
                msg('Reserva cancelada');
              },
            ),
          ),
        );
      },
    );
  }

  Widget telaVender() {
    final f = produtos
        .where(
          (p) => p.nome.toLowerCase().contains(busca.toLowerCase()),
        )
        .toList();
    return Column(
      children: [
        if (clienteSel == null)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: rose),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vender para quem?',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: selecionarCliente,
                        icon: const Icon(Icons.people),
                        label: const Text('Selecionar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => formCliente(),
                        icon: const Icon(Icons.person_add),
                        label: const Text('Nova'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, color: verde),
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
                        ),
                      ),
                      Text(
                        clienteSel!.nome,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.swap_horiz),
                  onPressed: selecionarCliente,
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red),
                  onPressed: () => setState(() {
                    clienteSel = null;
                    carrinho.clear();
                  }),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar perfume...',
            ),
            onChanged: (v) => setState(() => busca = v),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: f.isEmpty
              ? const Center(
                  child: Text('Cadastre produto no Estoque'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: f.length,
                  itemBuilder: (_, i) {
                    final p = f[i];
                    final q = carrinho[p.id] ?? 0;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: rosaCard,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.spa,
                                color: roseEscuro,
                              ),
                            ),
                            const SizedBox(width: 12),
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
                                    reais(p.preco),
                                    style: const TextStyle(
                                      color: verde,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    p.esgotado
                                        ? 'ESGOTADO'
                                        : 'Estoque: ${p.qtd}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: p.esgotado
                                          ? Colors.red
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (q > 0)
                              IconButton(
                                icon: const Icon(
                                  Icons.remove_circle,
                                  color: Colors.red,
                                ),
                                onPressed: () => setState(() {
                                  if (q == 1) {
                                    carrinho.remove(p.id);
                                  } else {
                                    carrinho[p.id] = q - 1;
                                  }
                                }),
                              ),
                            if (q > 0)
                              Text(
                                '$q',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            IconButton(
                              icon: const Icon(
                                Icons.add_circle,
                                size: 34,
                                color: roseEscuro,
                              ),
                              onPressed: p.esgotado
                                  ? null
                                  : () => addCarrinho(p),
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
            child: SizedBox(
              width: double.infinity,
              height: 60,
              child: FilledButton.icon(
                onPressed: finalizarVenda,
                icon: const Icon(Icons.shopping_cart),
                label: Text(
                  'Ver carrinho • $qtdCarrinho itens • ${reais(totalCarrinho)}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget telaEstoque() {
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
                  onChanged: (v) => setState(() => busca = v),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _formProduto(),
                icon: const Icon(Icons.add),
                label: const Text('Novo'),
              ),
            ],
          ),
        ),
        Expanded(
          child: produtos.isEmpty
              ? const Center(child: Text('Nenhum produto'))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: produtos.length,
                  itemBuilder: (_, i) {
                    final p = produtos[i];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: rosaCard,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.spa,
                            color: roseEscuro,
                          ),
                        ),
                        title: Text(
                          p.nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          'Estoque: ${p.qtd} • ${reais(p.preco)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: roseEscuro,
                              ),
                              onPressed: () => _formProduto(editar: p),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                              onPressed: () => setState(() {
                                produtos.remove(p);
                                salvar();
                              }),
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

  void _formProduto({Produto? editar}) {
    final n = TextEditingController(text: editar?.nome ?? '');
    final c = TextEditingController(
      text: editar != null
          ? editar.custo.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    final pr = TextEditingController(
      text: editar != null
          ? editar.preco.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    final q = TextEditingController(text: editar != null ? '0' : '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Text(
                  'Produto',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: n,
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    prefixIcon: Icon(Icons.spa),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9,]'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Custo',
                    prefixText: 'R\$ ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pr,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9,]'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Preço de venda',
                    prefixText: 'R\$ ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: q,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    labelText: editar != null
                        ? 'Somar quantas?'
                        : 'Quantidade',
                    prefixIcon: const Icon(Icons.inventory),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: () {
                      if (n.text.isEmpty || lerValor(pr.text) <= 0) {
                        msg('Preencha nome e preço!');
                        return;
                      }
                      final novo = Produto(
                        id: editar?.id ??
                            DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
                        nome: n.text.trim(),
                        custo: lerValor(c.text),
                        preco: lerValor(pr.text),
                        qtd: editar != null
                            ? editar.qtd + (int.tryParse(q.text) ?? 0)
                            : (int.tryParse(q.text) ?? 0),
                      );
                      setState(() {
                        if (editar == null) {
                          produtos.add(novo);
                        } else {
                          editar.nome = novo.nome;
                          editar.custo = novo.custo;
                          editar.preco = novo.preco;
                          editar.qtd = novo.qtd;
                        }
                      });
                      salvar();
                      Navigator.pop(ctx);
                      msg('Produto salvo!');
                    },
                    child: const Text(
                      'Salvar',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget telaRelatorios() {
    final hoje = DateTime.now();
    final hojeStr = DateFormat('yyyy-MM-dd').format(hoje);
    final lista = relTab == 'Diario'
        ? vendas
              .where(
                (v) =>
                    DateFormat('yyyy-MM-dd').format(v.data) == hojeStr,
              )
              .toList()
        : relTab == 'Semanal'
        ? vendas
              .where(
                (v) => v.data.isAfter(
                  hoje.subtract(const Duration(days: 7)),
                ),
              )
              .toList()
        : vendas
              .where(
                (v) =>
                    DateFormat('yyyy-MM').format(v.data) ==
                    DateFormat('yyyy-MM').format(hoje),
              )
              .toList();
    final vendido = lista.fold(0.0, (s, v) => s + v.total);
    final lucro = lista.fold(0.0, (s, v) => s + v.lucro);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Relatórios',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        Row(
          children: ['Diario', 'Semanal', 'Mensal']
              .map(
                (t) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Center(child: Text(t)),
                      selected: relTab == t,
                      selectedColor: rose,
                      onSelected: (_) => setState(() => relTab = t),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [roseEscuro, Color(0xFFE8B4A8)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                relTab,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                reais(vendido),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Lucro ${reais(lucro)} • ${lista.length} vendas',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...lista.reversed.map(
          (v) => Card(
            child: ListTile(
              title: Text(
                '${v.cliente} - ${v.itens.map((i) => '${i.qtd}x ${i.produto}').join(', ')}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                '${DateFormat('dd/MM HH:mm').format(v.data)} • ${v.pagamento}',
              ),
              trailing: Text(
                reais(v.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: verde,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (carregando) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: roseEscuro),
        ),
      );
    }
    final telas = [
      telaInicio(),
      telaClientesApp(),
      telaVender(),
      telaEstoque(),
      telaRelatorios(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/logo.png',
                width: 38,
                height: 38,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    width: 38,
                    height: 38,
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
            const Text(
              'YA Essence',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 19,
              ),
            ),
          ],
        ),
      ),
      body: telas[aba],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 8,
              horizontal: 6,
            ),
            child: Row(
              children: [
                _abaBtn(0, Icons.home, 'Início'),
                _abaBtn(1, Icons.people, 'Clientes'),
                Expanded(
                  child: InkWell(
                    onTap: () => ir(2),
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: roseEscuro,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.point_of_sale, color: Colors.white),
                          Text(
                            'VENDER',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _abaBtn(3, Icons.inventory_2, 'Estoque'),
                _abaBtn(4, Icons.bar_chart, 'Relatórios'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _abaBtn(int i, IconData ic, String label) {
    final ativo = aba == i;
    return Expanded(
      child: InkWell(
        onTap: () => ir(i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ic,
              color: ativo ? roseEscuro : Colors.grey,
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: ativo
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: ativo ? roseEscuro : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}