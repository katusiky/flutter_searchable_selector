import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'constants.dart';
import 'models.dart';

// Exportar dependencias para que el usuario solo importe este archivo
export 'models.dart';
export 'reactive_searchable_selector.dart';
export 'searchable_selector_modal.dart';

/// Selector con búsqueda que se abre en un overlay dropdown
class SearchableSelector<T> extends StatefulWidget {
  final T? value;
  final ValueChanged<T?>? onChanged;
  final SearchableSelectorConfig<T> config;
  final SearchMode mode;
  final InputDecoration? decoration;
  final bool enabled;
  final bool? autocorrect;
  final bool? enableSuggestions;

  SearchableSelector({
    Key? key,
    required this.config,
    this.value,
    this.onChanged,
    this.mode = SearchMode.local,
    this.decoration,
    this.enabled = true,
    this.autocorrect,
    this.enableSuggestions,
  }) : super(
          key: key ??
              ValueKey('searchable_selector_${value?.hashCode ?? "empty"}'),
        );

  @override
  State<SearchableSelector<T>> createState() => _SearchableSelectorState<T>();
}

class _SearchableSelectorState<T> extends State<SearchableSelector<T>> {
  final LayerLink _layerLink = LayerLink();
  final FocusNode _fieldFocusNode = FocusNode();
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;

  @override
  void dispose() {
    _fieldFocusNode.dispose();
    // Limpiar overlay sin llamar a setState
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  void _toggleDropdown() {
    if (_isOpen) {
      _closeDropdown();
    } else {
      _openDropdown();
    }
  }

  void _openDropdown() {
    if (!widget.enabled) return;

    // No permitir abrir si está cargando datos iniciales
    if (widget.config.isLoadingInitialData) return;

    _overlayEntry = _createOverlayEntry();
    Overlay.of(context).insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  void _closeDropdown() {
    _overlayEntry?.remove();
    _overlayEntry = null;

    // Solo llamar setState si el widget está montado
    if (mounted) {
      setState(() => _isOpen = false);
    }

    // Quitar el foco del TextField al cerrar
    _fieldFocusNode.unfocus();
  }

  OverlayEntry _createOverlayEntry() {
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final offset = renderBox.localToGlobal(Offset.zero);

    return OverlayEntry(
      builder: (overlayContext) => _DropdownOverlay<T>(
        layerLink: _layerLink,
        fieldOffset: offset,
        fieldSize: size,
        config: widget.config,
        mode: widget.mode,
        initialValue: widget.value,
        onSelected: (value) {
          widget.onChanged?.call(value);
          _closeDropdown();
        },
        onClose: _closeDropdown,
        autocorrect: widget.autocorrect,
        enableSuggestions: widget.enableSuggestions,
        parentContext: context,
      ),
    );
  }

  /// Construye el suffixIcon por defecto
  /// Si está cargando datos iniciales → Muestra loading spinner
  /// Si hay valor seleccionado → Muestra X
  /// Si no hay valor → Muestra flecha
  /// Si está deshabilitado → No muestra nada (null)
  Widget? _buildDefaultSuffixIcon() {
    // Si está deshabilitado, no mostrar suffixIcon
    if (!widget.enabled) {
      return null;
    }

    // Si está cargando datos iniciales, mostrar loading spinner
    if (widget.config.isLoadingInitialData) {
      return Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    // Si hay valor seleccionado y se permite limpiar, mostrar X
    if (widget.value != null && widget.config.showClearButton) {
      return GestureDetector(
        onTap: () {
          widget.onChanged?.call(null);
          _closeDropdown();
        },
        child: Icon(Icons.close, size: 20),
      );
    }

    // Si no hay valor, mostrar flecha
    return Icon(
      _isOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
      size: 24,
    );
  }

  /// Construye el decoration fusionando el personalizado con el por defecto
  InputDecoration _buildDecoration() {
    final defaultSuffixIcon = _buildDefaultSuffixIcon();

    // Si no hay decoration personalizada, usar la por defecto
    if (widget.decoration == null) {
      return InputDecoration(
        labelText: widget.config.label,
        suffixIcon: defaultSuffixIcon,
      );
    }

    // Si hay decoration personalizada, fusionar con el suffixIcon por defecto
    // solo si el usuario no especificó su propio suffixIcon
    return widget.decoration!.copyWith(
      // Solo agregar labelText si no está en la decoration y está en el config
      labelText: widget.decoration!.labelText ?? widget.config.label,
      suffixIcon: widget.decoration!.suffixIcon ?? defaultSuffixIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textField = TextField(
      focusNode: _fieldFocusNode,
      enabled: widget.enabled,
      readOnly: true,
      onTap: widget.enabled ? _toggleDropdown : null,
      decoration: _buildDecoration(),
      controller: TextEditingController(
        text: widget.value != null
            ? widget.config.displayText(widget.value as T)
            : null,
      ),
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

/// Overlay del dropdown con posicionamiento inteligente
class _DropdownOverlay<T> extends StatefulWidget {
  final LayerLink layerLink;
  final Offset fieldOffset;
  final Size fieldSize;
  final SearchableSelectorConfig<T> config;
  final SearchMode mode;
  final T? initialValue;
  final ValueChanged<T> onSelected;
  final VoidCallback onClose;
  final bool? autocorrect;
  final bool? enableSuggestions;
  final BuildContext parentContext;

  const _DropdownOverlay({
    required this.layerLink,
    required this.fieldOffset,
    required this.fieldSize,
    required this.config,
    required this.mode,
    required this.onSelected,
    required this.onClose,
    required this.parentContext,
    this.initialValue,
    this.autocorrect,
    this.enableSuggestions,
  });

  @override
  State<_DropdownOverlay<T>> createState() => _DropdownOverlayState<T>();
}

class _DropdownOverlayState<T> extends State<_DropdownOverlay<T>>
    with WidgetsBindingObserver {
  late TextEditingController _searchController;
  late FocusNode _searchFocusNode;
  late ScrollController _scrollController;

  List<T> _filteredItems = [];
  SearchState _state = SearchState.initial;
  String? _errorMessage;
  Timer? _debounce;

  /// Padding to ensure space between input and keyboard (like TextField)
  static const EdgeInsets _scrollPadding = EdgeInsets.all(spaceSM);

  /// Track last keyboard height to detect changes
  double _lastBottomViewInset = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _scrollController = ScrollController();

    // Observer to detect keyboard appearance (called every frame during animation)
    WidgetsBinding.instance.addObserver(this);

    // Initialize local items
    if (widget.mode == SearchMode.local || widget.mode == SearchMode.hybrid) {
      _filteredItems = widget.config.localItems ?? [];
      _state = _filteredItems.isEmpty ? SearchState.empty : SearchState.success;
    }

    // Auto-focus after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.requestFocus();

      if (widget.config.fetchOnOpen) {
        _performInitialSearch();
      }
    });
  }

  /// Called EVERY FRAME during keyboard animation (like EditableText)
  @override
  void didChangeMetrics() {
    if (!mounted) return;

    final view = View.of(context);
    final currentBottomInset = view.viewInsets.bottom;

    // If keyboard is appearing (bottom inset increasing), scroll into view
    if (currentBottomInset != _lastBottomViewInset) {
      if (_lastBottomViewInset < currentBottomInset) {
        // Keyboard is appearing - schedule scroll (no animation since called every frame)
        _scheduleShowOnScreen(withAnimation: false);
      }
      _lastBottomViewInset = currentBottomInset;
    }
  }

  /// Schedule showOnScreen for next frame (like EditableText._scheduleShowCaretOnScreen)
  bool _showOnScreenScheduled = false;

  void _scheduleShowOnScreen({required bool withAnimation}) {
    if (_showOnScreenScheduled) return;
    _showOnScreenScheduled = true;

    SchedulerBinding.instance.addPostFrameCallback((_) {
      _showOnScreenScheduled = false;
      if (!mounted || !widget.parentContext.mounted) return;

      final renderObject =
          widget.parentContext.findRenderObject() as RenderBox?;
      if (renderObject == null) return;

      // Get the rect of the parent widget and inflate it by scrollPadding
      // This ensures space between the input and the keyboard
      final Rect rect = Offset.zero & renderObject.size;
      final Rect paddedRect = _scrollPadding.inflateRect(rect);

      if (withAnimation) {
        renderObject.showOnScreen(
          rect: paddedRect,
          duration: const Duration(milliseconds: 100),
          curve: Curves.fastOutSlowIn,
        );
      } else {
        // No animation since this is called every frame during keyboard animation
        renderObject.showOnScreen(rect: paddedRect);
      }
    });
  }

  /// Ejecuta la búsqueda inicial al abrir el dropdown
  void _performInitialSearch() {
    final query = widget.config.initialSearchQuery;

    // Si el query inicial es menor que minSearchLength, no buscar
    if (query.length >= widget.config.minSearchLength) {
      _performSearch(query);
    } else if (widget.mode == SearchMode.remote && query.isEmpty) {
      // Para búsqueda remota con query vacío, buscar de todos modos
      _performSearch(query);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    _debounce?.cancel();

    if (query.length < widget.config.minSearchLength) {
      setState(() {
        if (widget.mode == SearchMode.local ||
            widget.mode == SearchMode.hybrid) {
          _filteredItems = widget.config.localItems ?? [];
          _state =
              _filteredItems.isEmpty ? SearchState.empty : SearchState.success;
        } else {
          _filteredItems = [];
          _state = SearchState.initial;
        }
      });
      return;
    }

    _debounce = Timer(widget.config.debounceDuration, () async {
      setState(() {
        _state = SearchState.loading;
        _errorMessage = null;
      });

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
      } catch (e) {
        setState(() {
          _state = SearchState.error;
          _errorMessage = widget.config.errorMessage ?? 'Error al buscar: $e';
          _filteredItems = [];
        });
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mediaQuery = MediaQuery.of(context);
    final screenHeight = mediaQuery.size.height;
    final keyboardHeight = mediaQuery.viewInsets.bottom;

    // Altura máxima del dropdown
    const maxDropdownHeight = 400.0;
    const dropdownPadding = 16.0; // Padding de seguridad

    // Calcular altura necesaria según cantidad de items PRIMERO
    const searchFieldHeight = 76.0; // Campo búsqueda + padding
    const dividerHeight = 24.0;
    const itemHeight = 40.0; // Altura aproximada de cada ListTile dense
    const emptyStateHeight = 150.0; // Para estados sin items

    double contentHeight;
    if (_state == SearchState.success && _filteredItems.isNotEmpty) {
      // Altura basada en items (máximo 6 items visibles antes de scroll)
      final visibleItems = _filteredItems.length.clamp(1, 6);
      contentHeight =
          searchFieldHeight + dividerHeight + (visibleItems * itemHeight);
    } else {
      // Para estados vacíos, loading, error
      contentHeight = searchFieldHeight + dividerHeight + emptyStateHeight;
    }

    // Calcular espacio disponible considerando el teclado y safe area
    final topPadding =
        mediaQuery.padding.top; // Status bar, notch, dynamic island
    final safeAreaMargin =
        24 + topPadding; // Margen adicional de seguridad (más generoso)

    final availableSpaceBelow = screenHeight -
        widget.fieldOffset.dy -
        widget.fieldSize.height -
        keyboardHeight -
        dropdownPadding;
    // Reservar espacio para el safe area + margen desde el inicio
    final availableSpaceAbove =
        widget.fieldOffset.dy - dropdownPadding - topPadding - safeAreaMargin;

    // Decidir si abrir arriba o abajo basado en la altura REAL del contenido
    final shouldOpenAbove = availableSpaceBelow < contentHeight &&
        availableSpaceAbove > availableSpaceBelow;

    // Calcular height adaptativo basado en contenido
    final availableSpace =
        shouldOpenAbove ? availableSpaceAbove : availableSpaceBelow;

    // Calcular altura final: usar contenido real o espacio disponible (lo que sea menor)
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

    // Calcular offset (simple porque availableSpaceAbove ya considera safe area)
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
              child: Column(
                children: [
                  // Campo de búsqueda
                  TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    textInputAction: TextInputAction.search,
                    autocorrect: widget.autocorrect ?? true,
                    enableSuggestions: widget.enableSuggestions ?? true,
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search, size: 20),
                      hintText: widget.config.searchHint,
                    ),
                    onChanged: _performSearch,
                  ),

                  SizedBox(height: spaceLG),

                  // Resultados
                  Expanded(child: _buildResults()),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResults() {
    final theme = Theme.of(context);

    switch (_state) {
      case SearchState.initial:
        return _buildEmptyState(
          icon: Icons.search,
          message: 'Comienza a escribir para buscar',
        );

      case SearchState.loading:
        return Center(child: CircularProgressIndicator());

      case SearchState.empty:
        return _buildEmptyState(
          icon: Icons.inbox_outlined,
          message: widget.config.emptyMessage,
        );

      case SearchState.error:
        return _buildEmptyState(
          icon: Icons.error_outline,
          message: _errorMessage ?? 'Ha ocurrido un error',
          isError: true,
        );

      case SearchState.success:
        return MediaQuery.removePadding(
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
              itemCount: _filteredItems.length,
              itemBuilder: (context, index) {
                final item = _filteredItems[index];
                final isSelected = widget.initialValue == item;

                return ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: spaceMD),
                  leading: widget.config.leadingBuilder?.call(item),
                  title: Text(
                    widget.config.displayText(item),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                    maxLines: widget.config.maxLines,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: widget.config.subtitleBuilder?.call(item),
                  trailing: isSelected ? Icon(Icons.check, size: 20) : null,
                  onTap: () => widget.onSelected(item),
                );
              },
            ),
          ),
        );
    }
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    bool isError = false,
  }) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.all(spaceLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: isError
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            verticalSpaceRegular,
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isError
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
