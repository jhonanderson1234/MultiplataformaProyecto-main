import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/pda_styles.dart';
import '../../../core/enums/merma_tipo.dart';
import '../../../data/models/merma_model.dart';
import '../../../data/models/producto_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventario_provider.dart';
import 'package:excel/excel.dart' as excel;
import 'dart:html' as html;

class MermaScreen extends StatefulWidget {
  const MermaScreen({super.key});

  @override
  State<MermaScreen> createState() => _MermaScreenState();
}

class _MermaScreenState extends State<MermaScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _fechaSeleccionada = DateTime.now();

  final _barcodeCtrl = TextEditingController();
  final _cantidadCtrl = TextEditingController(text: '1');
  final _focusNodeBarcode = FocusNode();

  ProductoModel? _productoActual;
  MermaTipo? _motivoSeleccionado;

  final List<MermaDraft> _itemsMermados = [];
  final Set<int> _seleccionados = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index == 0) {
        _focusNodeBarcode.requestFocus();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodeBarcode.requestFocus();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _barcodeCtrl.dispose();
    _cantidadCtrl.dispose();
    _focusNodeBarcode.dispose();
    super.dispose();
  }

  // --- LÓGICA DE OPERARIO ---
  Future<void> _buscarProducto() async {
    final codigo = _barcodeCtrl.text.trim();
    if (codigo.isEmpty) return;

    final producto = await context.read<InventarioProvider>().buscarPorCodigo(codigo);
    if (producto != null) {
      setState(() {
        _productoActual = producto;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto no encontrado'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _agregarRegistro() {
    if (_productoActual == null) return;
    if (_motivoSeleccionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleccione un motivo'),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final cant = int.tryParse(_cantidadCtrl.text) ?? 0;
    if (cant <= 0) return;

    setState(() {
      _itemsMermados.add(MermaDraft(
        producto: _productoActual!,
        tipo: _motivoSeleccionado!,
        cantidad: cant,
      ));
      _productoActual = null;
      _barcodeCtrl.clear();
      _cantidadCtrl.text = '1';
      _motivoSeleccionado = null;
    });
    _focusNodeBarcode.requestFocus();
  }

  void _eliminarSeleccionados() {
    setState(() {
      final list = _seleccionados.toList()..sort((a, b) => b.compareTo(a));
      for (var index in list) {
        _itemsMermados.removeAt(index);
      }
      _seleccionados.clear();
    });
  }

  Future<void> _confirmarMermas() async {
    if (_itemsMermados.isEmpty) return;

    final inventarioProvider = context.read<InventarioProvider>();
    final usuario = context.read<AuthProvider>().usuario!;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFC8102E)))),
    );

    try {
      final mermasParaProcesar = _itemsMermados.map((draft) => MermaModel(
        id: '',
        codigoProducto: draft.producto.codigo,
        nombreProducto: draft.producto.nombre,
        tipo: draft.tipo,
        cantidad: draft.cantidad,
        observacion: 'Registro masivo PDA',
        registradoPor: usuario.nombre,
        fecha: DateTime.now(),
      )).toList();

      // 1. Guardamos la lista de nombres para la alerta antes de borrar el borrador
      final productosConAlerta = _itemsMermados.map((e) => e.producto.nombre).join(', ');

      await inventarioProvider.procesarMermasMasivas(mermasParaProcesar, usuario);

      if (mounted) {
        Navigator.pop(context);
        setState(() {
          _itemsMermados.clear();
          _seleccionados.clear();
        });

        // 2. LANZAMOS LA ALERTA AUTOMATIZADA SIMULADA EN PANTALLA
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF18181C), // Fondo negro premium fijo
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFC8102E), width: 1),
            ),
            content: Row(
              children: [
                const Icon(Icons.bolt_rounded, color: Colors.amber, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SISTEMA DE ALERTA AUTOMÁTICO',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Stock crítico en ($productosConAlerta). Registro enviado a la bitácora del Supervisor.',
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
        _focusNodeBarcode.requestFocus();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  // --- LÓGICA DE SUPERVISOR ---
  Future<void> _seleccionarFecha(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFC8102E),
              onPrimary: Colors.white,
              surface: Color(0xFF18181C),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _fechaSeleccionada) {
      setState(() {
        _fechaSeleccionada = picked;
      });
    }
  }

  void _exportarExcel() {
    final invProvider = context.read<InventarioProvider>();
    final mermasFiltradas = invProvider.mermas.where((m) {
      return m.fecha.year == _fechaSeleccionada.year &&
          m.fecha.month == _fechaSeleccionada.month &&
          m.fecha.day == _fechaSeleccionada.day;
    }).toList();

    try {
      final excelObject = excel.Excel.createExcel();
      final String nombreHoja = "Mermas_${_fechaSeleccionada.day}_${_fechaSeleccionada.month}";

      excelObject.rename('Sheet1', nombreHoja);
      final excel.Sheet sheet = excelObject[nombreHoja];

      final excel.CellStyle headerStyle = excel.CellStyle(
        bold: true,
        backgroundColorHex: excel.ExcelColor.fromHexString('#E0E0E0'),
        fontFamily: excel.getFontFamily(excel.FontFamily.Calibri),
      );

      final List<String> encabezados = [
        'CÓDIGO PRODUCTO',
        'NOMBRE PRODUCTO',
        'MOTIVO / TIPO',
        'CANTIDAD',
        'REGISTRADO POR',
        'OBSERVACIÓN'
      ];

      sheet.appendRow(encabezados.map((e) => excel.TextCellValue(e)).toList());

      for (int i = 0; i < encabezados.length; i++) {
        final cell = sheet.cell(excel.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.cellStyle = headerStyle;
      }

      for (final merma in mermasFiltradas) {
        sheet.appendRow([
          excel.TextCellValue(merma.codigoProducto),
          excel.TextCellValue(merma.nombreProducto),
          excel.TextCellValue(merma.tipo.etiqueta),
          excel.IntCellValue(merma.cantidad),
          excel.TextCellValue(merma.registradoPor),
          excel.TextCellValue(merma.observacion),
        ]);
      }

      final List<int>? fileBytes = excelObject.save();

      if (fileBytes != null) {
        final blob = html.Blob([fileBytes], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        final url = html.Url.createObjectUrlFromBlob(blob);

        html.AnchorElement(href: url)
          ..setAttribute("download", "Reporte_Mermas_${_fechaSeleccionada.day}_${_fechaSeleccionada.month}_${_fechaSeleccionada.year}.xlsx")
          ..click();

        html.Url.revokeObjectUrl(url);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('¡Archivo Excel descargado con éxito!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al generar Excel: $e'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F12),
      appBar: AppBar(
        title: const Text('GESTIÓN DE MERMAS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.1)),
        backgroundColor: const Color(0xFF18181C),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFC8102E),
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8),
          tabs: const [
            Tab(icon: Icon(Icons.edit_note_rounded, size: 20), text: 'OPERARIO'),
            Tab(icon: Icon(Icons.insights_rounded, size: 20), text: 'SUPERVISOR'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOperarioView(),
          _buildSupervisorView(),
        ],
      ),
    );
  }

  // --- VISTA DE OPERARIO ---
  Widget _buildOperarioView() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle('CAPTURAR PRODUCTO'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildModernTextField(
                        controller: _barcodeCtrl,
                        focusNode: _focusNodeBarcode,
                        hint: 'Escanear código de barras o buscar producto...',
                        icon: Icons.qr_code_scanner_rounded,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onSubmitted: (_) => _buscarProducto(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildActionButton(
                      icon: Icons.search_rounded,
                      color: const Color(0xFFC8102E),
                      onPressed: _buscarProducto,
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                _buildProductCard(_productoActual),
                const SizedBox(height: 20),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle('CANTIDAD'),
                          const SizedBox(height: 10),
                          Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: const Color(0xFF18181C),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline_rounded, color: Color(0xFFC8102E), size: 20),
                                  onPressed: () {
                                    int actual = int.tryParse(_cantidadCtrl.text) ?? 1;
                                    if (actual > 1) {
                                      setState(() => _cantidadCtrl.text = (actual - 1).toString());
                                    }
                                  },
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _cantidadCtrl,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                                    decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.green, size: 20),
                                  onPressed: () {
                                    int actual = int.tryParse(_cantidadCtrl.text) ?? 0;
                                    setState(() => _cantidadCtrl.text = (actual + 1).toString());
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle('MOTIVO DE MERMA'),
                          const SizedBox(height: 10),
                          _buildModernDropdown(),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _productoActual != null ? _agregarRegistro : null,
                    icon: const Icon(Icons.add_rounded, size: 20),
                    label: const Text('AGREGAR A LA LISTA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC8102E),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white.withOpacity(0.04),
                      disabledForegroundColor: Colors.white24,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionTitle('RESUMEN DE CARGA'),
                    if (_itemsMermados.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFF18181C), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white10)),
                        child: Text(
                          '${_itemsMermados.length} Items',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildModernList(),
              ],
            ),
          ),
        ),
        if (_itemsMermados.isNotEmpty) _buildBottomSummaryBar(),
      ],
    );
  }

  // --- VISTA DE SUPERVISOR ---
  Widget _buildSupervisorView() {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.esSupervisor) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_person_rounded, size: 64, color: const Color(0xFFC8102E).withOpacity(0.2)),
            const SizedBox(height: 16),
            const Text('ACCESO RESTRINGIDO', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 6),
            const Text('Solo los supervisores autorizados pueden consultar este historial.', style: TextStyle(color: Colors.white38, fontSize: 13), textAlign: TextAlign.center),
          ],
        ),
      );
    }

    final invProvider = context.watch<InventarioProvider>();
    final mermasFiltradas = invProvider.mermas.where((m) {
      return m.fecha.year == _fechaSeleccionada.year &&
          m.fecha.month == _fechaSeleccionada.month &&
          m.fecha.day == _fechaSeleccionada.day;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _seleccionarFecha(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(color: const Color(0xFF18181C), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Fecha: ${_fechaSeleccionada.day}/${_fechaSeleccionada.month}/${_fechaSeleccionada.year}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                        ),
                        const Icon(Icons.calendar_month_rounded, color: Color(0xFFC8102E), size: 18),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _buildActionButton(
                icon: Icons.border_all_rounded,
                color: const Color(0xFF1D6F42),
                onPressed: _exportarExcel,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('DETALLADO EN EL SISTEMA'),
          const SizedBox(height: 12),
          Expanded(
            child: mermasFiltradas.isEmpty
                ? Container(
              width: double.infinity,
              decoration: BoxDecoration(color: const Color(0xFF18181C), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.folder_open_rounded, size: 54, color: Colors.white10),
                  const SizedBox(height: 12),
                  const Text('Sin mermas en esta fecha', style: TextStyle(color: Colors.white30, fontSize: 13, fontWeight: FontWeight.w500)),
                ],
              ),
            )
                : Container(
              decoration: BoxDecoration(color: const Color(0xFF18181C), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
              child: ListView.separated(
                itemCount: mermasFiltradas.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: Colors.white.withOpacity(0.05)),
                itemBuilder: (context, i) {
                  final m = mermasFiltradas[i];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFC8102E).withOpacity(0.1),
                      child: const Icon(Icons.remove_circle_outline_rounded, color: Color(0xFFC8102E), size: 18),
                    ),
                    title: Text(m.nombreProducto, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
                    subtitle: Text('${m.tipo.etiqueta} • por ${m.registradoPor}', style: const TextStyle(fontSize: 12, color: Colors.white38)),
                    // CORREGIDO: m.cantidad en lugar de m.amount
                    trailing: Text('x${m.cantidad}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFC8102E), fontSize: 15)),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- AUXILIARES INTERNOS DE DISEÑO ---
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white38, letterSpacing: 0.8),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    FocusNode? focusNode,
    required String hint,
    required IconData icon,
    void Function(String)? onSubmitted,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF18181C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: Colors.white38, size: 18),
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildModernDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF18181C),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: DropdownButtonFormField<MermaTipo>(
        value: _motivoSeleccionado,
        dropdownColor: const Color(0xFF18181C),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
        decoration: const InputDecoration(border: InputBorder.none, isDense: true),
        hint: const Text('Selecciona el motivo...', style: TextStyle(color: Colors.white24, fontSize: 13, fontWeight: FontWeight.normal)),
        items: MermaTipo.values.map((tipo) {
          return DropdownMenuItem(
            value: tipo,
            child: Text(tipo.etiqueta, style: const TextStyle(color: Colors.white)),
          );
        }).toList(),
        onChanged: (val) => setState(() => _motivoSeleccionado = val),
      ),
    );
  }

  Widget _buildModernList() {
    if (_itemsMermados.isEmpty) {
      return Container(
        height: 140, width: double.infinity,
        decoration: BoxDecoration(color: const Color(0xFF18181C), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.playlist_add_rounded, size: 40, color: Colors.white10),
            SizedBox(height: 6),
            Text('La lista de carga está vacía', style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(color: const Color(0xFF18181C), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white10)),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _itemsMermados.length,
        separatorBuilder: (_, __) => Divider(height: 1, color: Colors.white.withOpacity(0.05)),
        itemBuilder: (context, index) {
          final item = _itemsMermados[index];
          final isSelected = _seleccionados.contains(index);
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            leading: Checkbox(
              value: isSelected,
              activeColor: const Color(0xFFC8102E),
              checkColor: Colors.white,
              side: const BorderSide(color: Colors.white30, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    _seleccionados.add(index);
                  } else {
                    _seleccionados.remove(index);
                  }
                });
              },
            ),
            title: Text(item.producto.nombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
            subtitle: Text('${item.producto.codigo} • ${item.tipo.etiqueta}', style: const TextStyle(fontSize: 11, color: Colors.white38)),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFC8102E).withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'x${item.cantidad}',
                style: const TextStyle(color: Color(0xFFC8102E), fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductCard(ProductoModel? producto) {
    if (producto == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF18181C),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: const Column(
          children: [
            Icon(Icons.shopping_basket_outlined, size: 36, color: Colors.white10),
            SizedBox(height: 8),
            Text('Aún no hay productos agregados', style: TextStyle(color: Colors.white38, fontSize: 13, fontWeight: FontWeight.w500)),
            Text('Escanea o busca un producto para comenzar', style: TextStyle(color: Colors.white24, fontSize: 11)),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF18181C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFC8102E).withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('CÓDIGO: ${producto.codigo}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber, fontSize: 12, letterSpacing: 0.5)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.12), borderRadius: BorderRadius.circular(6)),
                child: const Text('DETECTADO', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 9)),
              )
            ],
          ),
          const SizedBox(height: 8),
          Text(producto.nombre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.inventory_2_outlined, color: Colors.white38, size: 14),
              const SizedBox(width: 6),
              const Text('Stock disponible en base: ', style: TextStyle(color: Colors.white38, fontSize: 12)),
              Text('${producto.stockReal} und', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildActionButton({required IconData icon, required Color color, required VoidCallback onPressed}) {
    return Container(
      height: 48, width: 48,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 20),
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildBottomSummaryBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: Color(0xFF18181C),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 46,
                child: OutlinedButton(
                  onPressed: _seleccionados.isNotEmpty ? _eliminarSeleccionados : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC8102E),
                    side: BorderSide(color: _seleccionados.isNotEmpty ? const Color(0xFFC8102E) : Colors.white10, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('ELIMINAR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _itemsMermados.isNotEmpty ? _confirmarMermas : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC8102E),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white.withOpacity(0.04),
                    disabledForegroundColor: Colors.white24,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                  child: const Text('CONFIRMAR TRANSFERENCIA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MermaDraft {
  final ProductoModel producto;
  final MermaTipo tipo;
  final int cantidad;

  MermaDraft({
    required this.producto,
    required this.tipo,
    required this.cantidad,
  });
}