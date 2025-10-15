import 'dart:async';

import 'constants.dart';
import 'package:flutter/material.dart';

import 'models.dart';

/// Modal de búsqueda para el SearchableSelector
class SearchableSelectorModal<T> extends StatefulWidget {
  final SearchableSelectorConfig<T> config;
  final SearchMode mode;
  final T? initialValue;
  final ValueChanged<T> onSelected;

  const SearchableSelectorModal({
    super.key,
    required this.config,
    required this.mode,
    required this.onSelected,
    this.initialValue,
  });

  @override
  State<SearchableSelectorModal<T>> createState() =>
      _SearchableSelectorModalState<T>();
}

class _SearchableSelectorModalState<T>
    extends State<SearchableSelectorModal<T>> {
  late TextEditingController _searchController;
  late FocusNode _focusNode;

  List<T> _filteredItems = [];
  SearchState _state = SearchState.initial;
  String? _errorMessage;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _focusNode = FocusNode();

    // Inicializar items locales si están disponibles
    if (widget.mode == SearchMode.local ||
        widget.mode == SearchMode.hybrid) {
      _filteredItems = widget.config.localItems ?? [];
      _state = _filteredItems.isEmpty ? SearchState.empty : SearchState.success;
    }

    // Auto-focus después de que el modal se haya construido
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// Realiza la búsqueda según el modo configurado
  Future<void> _performSearch(String query) async {
    // Cancelar búsqueda anterior
    _debounce?.cancel();

    // Si el query es menor que el mínimo, mostrar todos los items locales
    if (query.length < widget.config.minSearchLength) {
      setState(() {
        if (widget.mode == SearchMode.local ||
            widget.mode == SearchMode.hybrid) {
          _filteredItems = widget.config.localItems ?? [];
          _state = _filteredItems.isEmpty ? SearchState.empty : SearchState.success;
        } else {
          _filteredItems = [];
          _state = SearchState.initial;
        }
      });
      return;
    }

    // Aplicar debounce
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
            // Si no hay resultados locales, buscar remotamente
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

  /// Búsqueda local en la lista de items
  List<T> _searchLocal(String query) {
    final items = widget.config.localItems ?? [];
    final lowercaseQuery = query.toLowerCase();

    if (widget.config.localFilter != null) {
      return items
          .where((item) => widget.config.localFilter!(item, query))
          .toList();
    }

    return items
        .where((item) =>
            widget.config.displayText(item).toLowerCase().contains(lowercaseQuery))
        .toList();
  }

  /// Búsqueda remota mediante callback
  Future<List<T>> _searchRemote(String query) async {
    if (widget.config.onSearch == null) {
      throw Exception('onSearch callback is null for remote search');
    }
    return await widget.config.onSearch!(query);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * widget.config.modalHeightFraction,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Handle del modal
          Container(
            margin: EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Campo de búsqueda
          Padding(
            padding: EdgeInsets.symmetric(horizontal: spaceMD, vertical: spaceSM),
            child: TextField(
              controller: _searchController,
              focusNode: _focusNode,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: widget.config.searchHint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: theme.colorScheme.surface,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: spaceMD,
                  vertical: 12,
                ),
              ),
              onChanged: _performSearch,
            ),
          ),

          // Resultados
          Expanded(
            child: _buildResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    switch (_state) {
      case SearchState.initial:
        return _buildEmptyState(
          icon: Icons.search,
          message: 'Comienza a escribir para buscar',
        );

      case SearchState.loading:
        return Center(
          child: CircularProgressIndicator(),
        );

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
        return ListView.builder(
          itemCount: _filteredItems.length,
          itemBuilder: (context, index) {
            final item = _filteredItems[index];
            return _buildListItem(item);
          },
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
              size: 64,
              color: isError
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            verticalSpaceRegular,
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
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

  Widget _buildListItem(T item) {
    final theme = Theme.of(context);
    final isSelected = widget.initialValue == item;

    return ListTile(
      leading: widget.config.leadingBuilder?.call(item),
      title: Text(
        widget.config.displayText(item),
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      subtitle: widget.config.subtitleBuilder?.call(item),
      trailing: isSelected
          ? Icon(
              Icons.check_circle,
              color: theme.colorScheme.primary,
            )
          : null,
      onTap: () {
        widget.onSelected(item);
        Navigator.of(context).pop();
      },
    );
  }
}
