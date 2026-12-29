import 'package:flutter/material.dart';

void main() {
  runApp(const YaEssenceApp());
}

const Color rosaCard = Color(0xFFFDE7EF);
const Color rosaFundo = Color(0xFFFFF5F8);
const Color roseEscuro = Color(0xFFC2185B);
const Color rosaPrincipal = Color(0xFFF06292);

class Cliente {
  String nome;
  String cidade;
  String celular;

  Cliente({
    required this.nome,
    required this.cidade,
    required this.celular,
  });
}

class Produto {
  String nome;
  double preco;
  int quantidade;
  String categoria;

  Produto({
    required this.nome,
    required this.preco,
    required this.quantidade,
    required this.categoria,
  });
}

class Venda {
  String clienteNome;
  String produtoNome;
  int quantidade;
  double total;
  DateTime data;

  Venda({
    required this.clienteNome,
    required this.produtoNome,
    required this.quantidade,
    required this.total,
    required this.data,
  });
}

class YaEssenceApp extends StatelessWidget {
  const YaEssenceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YA Essence',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: rosaPrincipal,
        scaffoldBackgroundColor: rosaFundo,
        colorScheme: ColorScheme.fromSeed(
          seedColor: rosaPrincipal,
        ),
        useMaterial3: true,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: roseEscuro,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: roseEscuro,
            side: const BorderSide(
              color: roseEscuro,
            ),
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: roseEscuro,
          foregroundColor: Colors.white,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int abaAtual = 0;

  List<Cliente> clientes = [
    Cliente(
      nome: 'Maria Silva',
      cidade: 'Uiraúna',
      celular: '(83) 99999-0000',
    ),
    Cliente(
      nome: 'Ana Souza',
      cidade: 'Sousa',
      celular: '(83) 98888-1111',
    ),
  ];

  List<Produto> produtos = [
    Produto(
      nome: 'Perfume YA 01',
      preco: 89.90,
      quantidade: 10,
      categoria: 'Perfume',
    ),
    Produto(
      nome: 'Body Splash',
      preco: 49.90,
      quantidade: 15,
      categoria: 'Body Splash',
    ),
    Produto(
      nome: 'Hidratante',
      preco: 39.90,
      quantidade: 8,
      categoria: 'Hidratante',
    ),
  ];

  List<Venda> vendas = [];

  Cliente? clienteSel;
  Produto? produtoSel;
  int qtdVenda = 1;

  void msg(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: roseEscuro,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  double get totalVendas {
    double total = 0;
    for (var v in vendas) {
      total += v.total;
    }
    return total;
  }

  void selecionarCliente() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Container(
            constraints: const BoxConstraints(
              maxHeight: 600,
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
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
                const SizedBox(
                  height: 16,
                ),
                Expanded(
                  child: clientes.isEmpty
                      ? const Center(
                          child: Text(
                            'Nenhuma cliente ainda',
                          ),
                        )
                      : ListView.builder(
                          itemCount: clientes.length,
                          itemBuilder: (_, int i) {
                            final Cliente cl = clientes[i];
                            return Card(
                              color: Colors.white,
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
                const SizedBox(
                  height: 16,
                ),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      formCliente();
                    },
                    icon: const Icon(
                      Icons.person_add,
                    ),
                    label: const Text(
                      'Cadastrar nova cliente',
                    ),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void formCliente() {
    final TextEditingController nomeCtrl = TextEditingController();
    final TextEditingController cidadeCtrl = TextEditingController();
    final TextEditingController celularCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 40,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Nova Cliente',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                TextField(
                  controller: nomeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome da cliente',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(
                      Icons.person,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 12,
                ),
                TextField(
                  controller: cidadeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(
                      Icons.location_city,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 12,
                ),
                TextField(
                  controller: celularCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Celular / WhatsApp',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(
                      Icons.phone,
                    ),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      if (nomeCtrl.text.trim().isEmpty) {
                        msg('Digite o nome da cliente');
                        return;
                      }
                      setState(() {
                        clientes.add(
                          Cliente(
                            nome: nomeCtrl.text.trim(),
                            cidade: cidadeCtrl.text.trim().isEmpty
                                ? 'Uiraúna'
                                : cidadeCtrl.text.trim(),
                            celular: celularCtrl.text.trim(),
                          ),
                        );
                      });
                      Navigator.pop(ctx);
                      msg('Cliente cadastrada com sucesso!');
                    },
                    child: const Text(
                      'Salvar Cliente',
                      style: TextStyle(
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void formProduto() {
    final TextEditingController nomeCtrl = TextEditingController();
    final TextEditingController precoCtrl = TextEditingController();
    final TextEditingController qtdCtrl = TextEditingController();
    String categoriaSel = 'Perfume';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, StateSetter setModal) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(ctx2).viewInsets.bottom + 40,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Novo Produto',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    TextField(
                      controller: nomeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nome do produto',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(
                          Icons.shopping_bag,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    TextField(
                      controller: precoCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Preço (ex: 89.90)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(
                          Icons.attach_money,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    TextField(
                      controller: qtdCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantidade em estoque',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(
                          Icons.inventory,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    DropdownButtonFormField<String>(
                      value: categoriaSel,
                      decoration: const InputDecoration(
                        labelText: 'Categoria',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Perfume',
                          child: Text('Perfume'),
                        ),
                        DropdownMenuItem(
                          value: 'Body Splash',
                          child: Text('Body Splash'),
                        ),
                        DropdownMenuItem(
                          value: 'Hidratante',
                          child: Text('Hidratante'),
                        ),
                        DropdownMenuItem(
                          value: 'Kit',
                          child: Text('Kit'),
                        ),
                      ],
                      onChanged: (String? v) {
                        if (v != null) {
                          setModal(() {
                            categoriaSel = v;
                          });
                        }
                      },
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          if (nomeCtrl.text.trim().isEmpty) {
                            msg('Digite o nome do produto');
                            return;
                          }
                          final double preco = double.tryParse(
                                precoCtrl.text.replaceAll(',', '.'),
                              ) ??
                              0;
                          final int qtd = int.tryParse(qtdCtrl.text) ?? 0;
                          setState(() {
                            produtos.add(
                              Produto(
                                nome: nomeCtrl.text.trim(),
                                preco: preco,
                                quantidade: qtd,
                                categoria: categoriaSel,
                              ),
                            );
                          });
                          Navigator.pop(ctx2);
                          msg('Produto cadastrado!');
                        },
                        child: const Text(
                          'Salvar Produto',
                          style: TextStyle(
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void iniciarVenda() {
    if (clientes.isEmpty) {
      msg('Cadastre uma cliente primeiro!');
      formCliente();
      return;
    }
    selecionarCliente();
  }

  void escolherProduto() {
    if (clienteSel == null) {
      msg('Escolha a cliente primeiro!');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Container(
            constraints: const BoxConstraints(
              maxHeight: 600,
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Escolher produto',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(
                  height: 16,
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: produtos.length,
                    itemBuilder: (_, int i) {
                      final Produto p = produtos[i];
                      return Card(
                        color: Colors.white,
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: rosaCard,
                            child: Icon(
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
                            'R\$ ${p.preco.toStringAsFixed(2)} - Estoque: ${p.quantidade}',
                          ),
                          onTap: () {
                            if (p.quantidade <= 0) {
                              msg('Produto sem estoque!');
                              return;
                            }
                            setState(() {
                              produtoSel = p;
                              qtdVenda = 1;
                            });
                            Navigator.pop(ctx);
                            finalizarVenda();
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(
                  height: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void finalizarVenda() {
    if (clienteSel == null || produtoSel == null) {
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx2, StateSetter setModal) {
            final double total = produtoSel!.preco * qtdVenda;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Finalizar Venda',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: rosaCard,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cliente: ${clienteSel!.nome}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(
                            height: 4,
                          ),
                          Text(
                            'Produto: ${produtoSel!.nome}',
                          ),
                          const SizedBox(
                            height: 4,
                          ),
                          Text(
                            'Preço: R\$ ${produtoSel!.preco.toStringAsFixed(2)}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Quantidade:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                if (qtdVenda > 1) {
                                  setModal(() {
                                    qtdVenda--;
                                  });
                                }
                              },
                              icon: const Icon(
                                Icons.remove_circle,
                                color: roseEscuro,
                                size: 32,
                              ),
                            ),
                            Text(
                              '$qtdVenda',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                if (qtdVenda < produtoSel!.quantidade) {
                                  setModal(() {
                                    qtdVenda++;
                                  });
                                } else {
                                  msg('Estoque máximo!');
                                }
                              },
                              icon: const Icon(
                                Icons.add_circle,
                                color: roseEscuro,
                                size: 32,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    Text(
                      'Total: R\$ ${total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: roseEscuro,
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            vendas.add(
                              Venda(
                                clienteNome: clienteSel!.nome,
                                produtoNome: produtoSel!.nome,
                                quantidade: qtdVenda,
                                total: total,
                                data: DateTime.now(),
                              ),
                            );
                            produtoSel!.quantidade -= qtdVenda;
                            clienteSel = null;
                            produtoSel = null;
                          });
                          Navigator.pop(ctx2);
                          msg('Venda finalizada com sucesso! 🎉');
                        },
                        icon: const Icon(
                          Icons.check,
                        ),
                        label: const Text(
                          'Confirmar Venda',
                          style: TextStyle(
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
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
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: rosaPrincipal,
                  child: Text(
                    'YA',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),
                const SizedBox(
                  width: 12,
                ),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Olá, Laninha! 💖',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'YA Essence - Perfumaria',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(
              height: 24,
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: roseEscuro,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total em Vendas',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    'R\$ ${totalVendas.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(
                    height: 4,
                  ),
                  Text(
                    '${vendas.length} vendas realizadas',
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            Row(
              children: [
                Expanded(
                  child: _cardResumo(
                    'Clientes',
                    '${clientes.length}',
                    Icons.people,
                  ),
                ),
                const SizedBox(
                  width: 12,
                ),
                Expanded(
                  child: _cardResumo(
                    'Produtos',
                    '${produtos.length}',
                    Icons.inventory,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 24,
            ),
            const Text(
              'Acesso rápido',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: iniciarVenda,
                icon: const Icon(
                  Icons.point_of_sale,
                ),
                label: const Text(
                  'Nova Venda',
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    abaAtual = 2;
                  });
                },
                icon: const Icon(
                  Icons.inventory,
                ),
                label: const Text(
                  'Ver Estoque',
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            const Text(
              'Últimas Vendas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(
              height: 12,
            ),
            if (vendas.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'Nenhuma venda ainda. Bora vender! 💖',
                  ),
                ),
              )
            else
              ...vendas.reversed.take(5).map((Venda v) {
                return Card(
                  color: Colors.white,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: rosaCard,
                      child: Icon(
                        Icons.receipt,
                        color: roseEscuro,
                      ),
                    ),
                    title: Text(
                      '${v.produtoNome} x${v.quantidade}',
                    ),
                    subtitle: Text(
                      v.clienteNome,
                    ),
                    trailing: Text(
                      'R\$ ${v.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: roseEscuro,
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(
              height: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardResumo(String titulo, String valor, IconData icone) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icone,
            color: roseEscuro,
          ),
          const SizedBox(
            height: 8,
          ),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            titulo,
            style: const TextStyle(
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget telaVendas() {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vendas',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(
                  height: 8,
                ),
                Text(
                  'Total: R\$ ${totalVendas.toStringAsFixed(2)} - ${vendas.length} vendas',
                  style: const TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: vendas.isEmpty
                ? const Center(
                    child: Text(
                      'Nenhuma venda ainda',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                    ),
                    itemCount: vendas.length,
                    itemBuilder: (_, int i) {
                      final Venda v = vendas[vendas.length - 1 - i];
                      return Card(
                        color: Colors.white,
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: rosaCard,
                            child: Icon(
                              Icons.receipt,
                              color: roseEscuro,
                            ),
                          ),
                          title: Text(
                            '${v.produtoNome} x${v.quantidade}',
                          ),
                          subtitle: Text(
                            v.clienteNome,
                          ),
                          trailing: Text(
                            'R\$ ${v.total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: roseEscuro,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (clienteSel == null) {
                    iniciarVenda();
                  } else {
                    escolherProduto();
                  }
                },
                icon: const Icon(
                  Icons.add,
                ),
                label: const Text(
                  'Nova Venda',
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget telaEstoque() {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Estoque',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              itemCount: produtos.length,
              itemBuilder: (_, int i) {
                final Produto p = produtos[i];
                return Card(
                  color: Colors.white,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: rosaCard,
                      child: Icon(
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
                      '${p.categoria} - Estoque: ${p.quantidade}',
                    ),
                    trailing: Text(
                      'R\$ ${p.preco.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: roseEscuro,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: formProduto,
                icon: const Icon(
                  Icons.add,
                ),
                label: const Text(
                  'Novo Produto',
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget telaClientes() {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Clientes',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ),
              itemCount: clientes.length,
              itemBuilder: (_, int i) {
                final Cliente c = clientes[i];
                return Card(
                  color: Colors.white,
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
                    subtitle: Text(
                      '${c.cidade} - ${c.celular}',
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: formCliente,
                icon: const Icon(
                  Icons.person_add,
                ),
                label: const Text(
                  'Nova Cliente',
                  style: TextStyle(
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'YA Essence 💖',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: rosaPrincipal,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: abaAtual == 0
          ? telaInicio()
          : abaAtual == 1
              ? telaVendas()
              : abaAtual == 2
                  ? telaEstoque()
                  : telaClientes(),
      bottomNavigationBar: SafeArea(
        child: BottomNavigationBar(
          currentIndex: abaAtual,
          selectedItemColor: roseEscuro,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          onTap: (int i) {
            setState(() {
              abaAtual = i;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(
                Icons.home,
              ),
              label: 'Início',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.point_of_sale,
              ),
              label: 'Vendas',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.inventory,
              ),
              label: 'Estoque',
            ),
            BottomNavigationBarItem(
              icon: Icon(
                Icons.people,
              ),
              label: 'Clientes',
            ),
          ],
        ),
      ),
      floatingActionButton: abaAtual == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                if (clienteSel == null) {
                  iniciarVenda();
                } else {
                  escolherProduto();
                }
              },
              icon: const Icon(
                Icons.add,
              ),
              label: const Text(
                'Vender',
              ),
            )
          : null,
    );
  }
}