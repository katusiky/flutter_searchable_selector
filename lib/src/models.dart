import 'package:flutter/material.dart';

/// Modo de búsqueda del selector
enum SearchMode {
  /// Búsqueda local en lista en memoria
  local,

  /// Búsqueda remota vía API
  remote,

  /// Búsqueda híbrida: local primero, luego remota
  hybrid,
}

/// Configuración del SearchableSelector
class SearchableSelectorConfig<T> {
  /// Etiqueta superior del campo (opcional si usas decoration personalizada)
  final String? label;

  /// Texto placeholder del campo de búsqueda en el modal
  final String searchHint;

  /// Mensaje cuando no hay resultados
  final String emptyMessage;

  /// Mensaje de error por defecto
  final String? errorMessage;

  /// Duración del debounce para búsqueda
  final Duration debounceDuration;

  /// Longitud mínima para iniciar búsqueda
  final int minSearchLength;

  /// Mostrar botón de limpiar selección
  final bool showClearButton;

  /// Altura del modal (porcentaje de la pantalla)
  final double modalHeightFraction;

  /// Función para convertir el objeto a texto mostrable
  final String Function(T) displayText;

  /// Builder opcional para el leading del ListTile
  final Widget? Function(T)? leadingBuilder;

  /// Builder opcional para el subtitle del ListTile
  final Widget? Function(T)? subtitleBuilder;

  /// Items locales (para modo local o híbrido)
  final List<T>? localItems;

  /// Callback para búsqueda remota (para modo remote o híbrido)
  final Future<List<T>> Function(String)? onSearch;

  /// Filtro personalizado para búsqueda local
  /// Si no se proporciona, se usa búsqueda por displayText
  final bool Function(T item, String query)? localFilter;

  /// Si true, ejecuta una búsqueda automática al abrir el dropdown
  /// Útil para cargar resultados iniciales en búsqueda remota
  final bool fetchOnOpen;

  /// Query inicial al abrir el dropdown (si fetchOnOpen es true)
  /// Por defecto es string vacío para cargar todos los resultados
  final String initialSearchQuery;

  /// Número máximo de líneas para el texto del título en los resultados
  final int maxLines;

  /// Indica que los datos iniciales están siendo cargados
  /// Si es true, muestra un indicador de carga en lugar de "Sin resultados"
  /// cuando el selector se abre antes de que los datos estén disponibles
  final bool isLoadingInitialData;

  const SearchableSelectorConfig({
    this.label,
    required this.displayText,
    this.searchHint = 'Escribe algo...',
    this.emptyMessage = 'No se encontraron resultados',
    this.errorMessage,
    this.debounceDuration = const Duration(milliseconds: 300),
    this.minSearchLength = 0,
    this.showClearButton = true,
    this.modalHeightFraction = 0.8,
    this.leadingBuilder,
    this.subtitleBuilder,
    this.localItems,
    this.onSearch,
    this.localFilter,
    this.fetchOnOpen = false,
    this.initialSearchQuery = '',
    this.maxLines = 1,
    this.isLoadingInitialData = false,
  });

  /// Valida que la configuración sea válida según el modo
  bool isValidForMode(SearchMode mode) {
    switch (mode) {
      case SearchMode.local:
        return localItems != null && localItems!.isNotEmpty;
      case SearchMode.remote:
        return onSearch != null;
      case SearchMode.hybrid:
        return localItems != null && onSearch != null;
    }
  }
}

/// Estado del selector de búsqueda
enum SearchState {
  /// Estado inicial, sin búsqueda
  initial,

  /// Buscando/cargando resultados
  loading,

  /// Búsqueda completada con resultados
  success,

  /// No se encontraron resultados
  empty,

  /// Error en la búsqueda
  error,
}
