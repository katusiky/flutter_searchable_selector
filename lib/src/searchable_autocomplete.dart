import 'dart:async';

import 'package:flutter/material.dart';
import 'package:searchable_selector/src/constants.dart';

import 'models.dart';

// Exportar dependencias
export 'models.dart';
export 'reactive_searchable_autocomplete.dart';

/// Autocomplete con búsqueda que muestra overlay con resultados
///
/// A diferencia de SearchableSelector, este permite escribir directamente
/// en el TextField y solo muestra el overlay cuando hay resultados.
///
/// **Optimizado para búsqueda remota con listas largas:**
/// - El overlay se cierra automáticamente al borrar todo el contenido
/// - Muestra CircularProgressIndicator en el suffixIcon durante la búsqueda
/// - Debounce configurable para reducir llamadas a la API
/// - Perfecto para búsquedas en bases de datos o APIs con muchos registros
class SearchableAutocomplete<T> extends StatefulWidget {
  final T? value;
  final ValueChanged<T?>? onChanged;
  final ValueChanged<String>? onTextChanged;
  final SearchableSelectorConfig<T> config;
  final SearchMode mode;
  final InputDecoration? decoration;
  final bool enabled;
  final TextEditingController? controller;
  final bool? autocorrect;
  final bool? enableSuggestions;
  final bool useRootOverlay;

  SearchableAutocomplete({
    Key? key,
    required this.config,
    this.value,
    this.onChanged,
    this.onTextChanged,
    this.mode = SearchMode.local,
    this.decoration,
    this.enabled = true,
    this.controller,
    this.autocorrect,
    this.enableSuggestions,
    this.useRootOverlay = true,
  }) : super(
          key: key ??
              ValueKey('searchable_autocomplete_${value?.hashCode ?? "empty"}'),
        );

  @override
  State<SearchableAutocomplete<T>> createState() =>
      _SearchableAutocompleteState<T>();
}

class _SearchableAutocompleteState<T> extends State<SearchableAutocomplete<T>> {
  final LayerLink _layerLink = LayerLink();
  final FocusNode _focusNode = FocusNode();
  late TextEditingController _textController;
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  Timer? _debounce;

  // Estado de búsqueda
  List<T> _filteredItems = [];
  SearchState _state = SearchState.initial;

  @override
  void initState() {
    super.initState();
    _textController = widget.controller ?? TextEditingController();

    // Inicializar texto con el valor seleccionado
    if (widget.value != null) {
      _textController.text = widget.config.displayText(widget.value as T);
    }

    // Escuchar cambios en el texto
    _textController.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(SearchableAutocomplete<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Actualizar texto si el valor cambió externamente
    if (widget.value != oldWidget.value) {
      if (widget.value != null) {
        final displayText = widget.config.displayText(widget.value as T);
        if (_textController.text != displayText) {
          _textController.text = displayText;
        }
      } else if (_textController.text.isNotEmpty) {
        _textController.clear();
      }
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    if (widget.controller == null) {
      _textController.dispose();
    }
    _focusNode.dispose();
    _overlayEntry?.remove();
    _overlayEntry = null;
    _debounce?.cancel();
    super.dispose();
  }

  void _onTextChanged() {
    final query = _textController.text;
    widget.onTextChanged?.call(query);

    // Solo realizar búsqueda si el input tiene focus
    // Esto evita búsquedas innecesarias al restaurar el valor programáticamente
    if (_focusNode.hasFocus) {
      _performSearch(query);
    }
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      // Delay para verificar si realmente perdimos el foco
      // o solo estamos interactuando con el overlay
      Future.delayed(const Duration(milliseconds: 50), () {
        if (!_focusNode.hasFocus && mounted) {
          if (mounted) {
            setState(() => _isOpen = false);
          }

          // Restaurar texto al valor seleccionado o limpiar si no hay valor
          // Esto previene estados inconsistentes donde el texto no corresponde al valor
          if (widget.value != null) {
            final displayText = widget.config.displayText(widget.value as T);
            if (_textController.text != displayText) {
              _textController.text = displayText;
            }
          } else {
            if (_textController.text.isNotEmpty) {
              _textController.clear();
            }
          }
        }
      });
    }
  }

  Future<void> _performSearch(String query) async {
    _debounce?.cancel();

    // Si el query está completamente vacío, cerrar dropdown inmediatamente
    if (query.isEmpty) {
      _closeDropdown();
      setState(() {
        _filteredItems = [];
        _state = SearchState.initial;
      });
      return;
    }

    // Si el query es muy corto, cerrar dropdown
    if (query.length < widget.config.minSearchLength) {
      _closeDropdown();
      setState(() {
        _filteredItems = [];
        _state = SearchState.initial;
      });
      return;
    }

    // Mostrar loading INMEDIATAMENTE, antes del debounce
    setState(() {
      _state = SearchState.loading;
    });

    _debounce = Timer(widget.config.debounceDuration, () async {
      try {
        List<T> results = [];

        switch (widget.mode) {
          case SearchMode.local:
            results = _searchLocal(query);
            break;
          case SearchMode.remote:
            results = await _searchRemote(query);
            break;
          case SearchMode.hybrid:
            results = _searchLocal(query);
            if (results.isEmpty && widget.config.onSearch != null) {
              results = await _searchRemote(query);
            }
            break;
        }

        setState(() {
          _filteredItems = results;
          _state = results.isEmpty ? SearchState.empty : SearchState.success;
        });

        // Actualizar o abrir dropdown según resultados
        if (results.isNotEmpty && _focusNode.hasFocus) {
          // Si el overlay ya está abierto, cerrarlo y reabrirlo para actualizar
          if (_isOpen) {
            _closeDropdown();
          }
          _openDropdown();
        } else {
          _closeDropdown();
        }
      } catch (e) {
        setState(() {
          _state = SearchState.error;
          _filteredItems = [];
        });
        _closeDropdown();
      }
    });
  }

  List<T> _searchLocal(String query) {
    final items = widget.config.localItems ?? [];
    final lowercaseQuery = query.toLowerCase();

    if (widget.config.localFilter != null) {
      return items
          .where((item) => widget.config.localFilter!(item, query))
          .toList();
    }

    return items
        .where(
          (item) => widget.config
              .displayText(item)
              .toLowerCase()
              .contains(lowercaseQuery),
        )
        .toList();
  }

  Future<List<T>> _searchRemote(String query) async {
    if (widget.config.onSearch == null) {
      throw Exception('onSearch callback is null for remote search');
    }
    return await widget.config.onSearch!(query);
  }

  void _openDropdown() {
    if (!widget.enabled || _isOpen) return;

    _overlayEntry = _createOverlayEntry();
    Overlay.of(context, rootOverlay: widget.useRootOverlay)
        .insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  void _closeDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;

    if (mounted) {
      setState(() => _isOpen = false);
    }
  }

  void _closeAndUnfocus() {
    _closeDropdown();
    _focusNode.unfocus();
  }

  OverlayEntry _createOverlayEntry() {
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);

    return OverlayEntry(
      builder: (context) => _AutocompleteOverlay<T>(
        layerLink: _layerLink,
        fieldOffset: offset,
        fieldSize: size,
        items: _filteredItems,
        config: widget.config,
        onSelected: (value) {
          widget.onChanged?.call(value);
          _textController.text = widget.config.displayText(value);
          _closeDropdown();
          _focusNode.unfocus();
        },
        onClose: _closeAndUnfocus,
      ),
    );
  }

  Widget? _buildSuffixIcon() {
    // Si está deshabilitado, no mostrar suffixIcon
    if (!widget.enabled) {
      return null;
    }

    Widget icon;

    // PRIORIDAD 1: Si está cargando, mostrar loading (incluso si hay valor seleccionado)
    if (_state == SearchState.loading) {
      icon = Padding(
        padding: const EdgeInsets.all(12.0),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    // PRIORIDAD 2: Si hay valor seleccionado y NO está buscando, mostrar X para limpiar
    else if (widget.value != null && widget.config.showClearButton) {
      icon = GestureDetector(
        onTap: () {
          widget.onChanged?.call(null);
          _textController.clear();
          _closeDropdown();
        },
        child: Icon(Icons.close, size: 20),
      );
    }
    // PRIORIDAD 3: Por defecto, mostrar ícono de búsqueda
    else {
      icon = Icon(Icons.search, size: 20);
    }

    return icon;
  }

  InputDecoration _buildDecoration() {
    // Siempre usar _buildSuffixIcon() para mostrar loader cuando está buscando
    final suffixIcon = _buildSuffixIcon();

    if (widget.decoration == null) {
      return InputDecoration(
        labelText: widget.config.label,
        hintText: widget.config.searchHint,
        suffixIcon: suffixIcon,
      );
    }

    // Forzar el uso de nuestro suffixIcon para mostrar estados (loading, clear, search)
    return widget.decoration!.copyWith(
      labelText: widget.decoration!.labelText ?? widget.config.label,
      hintText: widget.decoration!.hintText ?? widget.config.searchHint,
      suffixIcon: suffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textField = TextField(
      controller: _textController,
      focusNode: _focusNode,
      enabled: widget.enabled,
      decoration: _buildDecoration(),
      autocorrect: widget.autocorrect ?? true,
      enableSuggestions: widget.enableSuggestions ?? true,
    );

    return CompositedTransformTarget(
      link: _layerLink,
      child: Opacity(
        opacity: widget.enabled ? 1.0 : 0.5,
        child: textField,
      ),
    );
  }
}

/// Overlay del autocomplete con posicionamiento inteligente
class _AutocompleteOverlay<T> extends StatefulWidget {
  final LayerLink layerLink;
  final Offset fieldOffset;
  final Size fieldSize;
  final List<T> items;
  final SearchableSelectorConfig<T> config;
  final ValueChanged<T> onSelected;
  final VoidCallback onClose;

  const _AutocompleteOverlay({
    required this.layerLink,
    required this.fieldOffset,
    required this.fieldSize,
    required this.items,
    required this.config,
    required this.onSelected,
    required this.onClose,
  });

  @override
  State<_AutocompleteOverlay<T>> createState() =>
      _AutocompleteOverlayState<T>();
}

class _AutocompleteOverlayState<T> extends State<_AutocompleteOverlay<T>> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final screenHeight = mediaQuery.size.height;
    final keyboardHeight = mediaQuery.viewInsets.bottom;

    // Altura máxima del dropdown
    const maxDropdownHeight = 300.0;
    const dropdownPadding = 16.0;

    // Calcular altura necesaria según cantidad de items
    const itemHeight = 40.0;
    final visibleItems = widget.items.length.clamp(1, 6);
    final contentHeight = visibleItems * itemHeight;

    // Calcular espacio disponible considerando el teclado y safe area
    final topPadding = mediaQuery.padding.top;
    final safeAreaMargin = 8 + topPadding;

    final availableSpaceBelow = screenHeight -
        widget.fieldOffset.dy -
        widget.fieldSize.height -
        keyboardHeight -
        dropdownPadding;

    final availableSpaceAbove =
        widget.fieldOffset.dy - dropdownPadding - topPadding - safeAreaMargin;

    // Decidir si abrir arriba o abajo
    final shouldOpenAbove = availableSpaceBelow < contentHeight &&
        availableSpaceAbove > availableSpaceBelow;

    // Calcular height adaptativo
    final availableSpace =
        shouldOpenAbove ? availableSpaceAbove : availableSpaceBelow;

    final dropdownHeight = contentHeight
        .clamp(0.0, availableSpace.clamp(0.0, maxDropdownHeight))
        .toDouble();

    // Calcular width adaptativo
    const minDropdownWidth = 200.0;
    final screenWidth = mediaQuery.size.width;
    final maxAvailableWidth =
        screenWidth - widget.fieldOffset.dx - dropdownPadding;
    final dropdownWidth = maxAvailableWidth
        .clamp(minDropdownWidth, widget.fieldSize.width)
        .toDouble();

    // Calcular offset
    final verticalOffset =
        shouldOpenAbove ? -dropdownHeight - 8 : widget.fieldSize.height + 8;

    return Stack(
      children: [
        // Backdrop para cerrar al hacer clic fuera
        Positioned.fill(
          child: GestureDetector(
            onTap: widget.onClose,
            behavior: HitTestBehavior.translucent,
            child: Container(color: Colors.transparent),
          ),
        ),

        // Dropdown
        CompositedTransformFollower(
          link: widget.layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, verticalOffset),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(spaceSM),
            child: Container(
              width: dropdownWidth,
              height: dropdownHeight,
              padding: const EdgeInsets.all(spaceMD),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(spaceSM),
              ),
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                removeBottom: true,
                child: Scrollbar(
                  controller: _scrollController,
                  scrollbarOrientation: ScrollbarOrientation.right,
                  thumbVisibility: true,
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.zero,
                    physics: AlwaysScrollableScrollPhysics(),
                    itemCount: widget.items.length,
                    itemBuilder: (context, index) {
                      final item = widget.items[index];

                      return ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: spaceMD),
                        leading: widget.config.leadingBuilder?.call(item),
                        title: Text(
                          widget.config.displayText(item),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: widget.config.maxLines,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: widget.config.subtitleBuilder?.call(item),
                        onTap: () => widget.onSelected(item),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
