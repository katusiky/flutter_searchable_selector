import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'searchable_selector.dart';

/// Wrapper del SearchableSelector para integrarse con ReactiveForms
///
/// Soporta dos tipos genéricos:
/// - [T]: Tipo del valor del FormControl (ej: String, int, Country)
/// - [V]: Tipo de los objetos en la lista (ej: Country, User)
///
/// Uso simple (mismo tipo):
/// ```dart
/// ReactiveSearchableSelector<Country>(
///   formControlName: 'country',
///   config: SearchableSelectorConfig(
///     label: 'País',
///     displayText: (country) => country.name,
///     localItems: countries,
///   ),
/// )
/// ```
///
/// Uso avanzado (tipos diferentes):
/// ```dart
/// ReactiveSearchableSelector<String, Country>(
///   formControlName: 'countryCode',
///   config: SearchableSelectorConfig(
///     label: 'País',
///     displayText: (country) => country.name,
///     localItems: countries,
///   ),
///   valueMapper: (country) => country.code,
///   itemFinder: (code) => countries.firstWhereOrNull((c) => c.code == code),
/// )
/// ```
class ReactiveSearchableSelector<T, V> extends ReactiveFormField<T, T> {
  ReactiveSearchableSelector({
    super.key,
    super.formControlName,
    super.formControl,
    super.validationMessages,
    required SearchableSelectorConfig<V> config,
    SearchMode mode = SearchMode.local,
    InputDecoration? decoration,
    bool enabled = true,
    T Function(V)? valueMapper,
    V? Function(T)? itemFinder,
    bool? autocorrect,
    bool? enableSuggestions,
  }) : super(
          builder: (ReactiveFormFieldState<T, T> field) {
            // Convertir el valor del control (T) al objeto para mostrar (V)
            V? selectedItem;
            final controlValue = field.value;
            if (controlValue != null) {
              if (itemFinder != null) {
                // Buscar el objeto V que corresponde al valor T del control
                selectedItem = itemFinder(controlValue);
              } else {
                // Si T == V, usar directamente
                selectedItem = controlValue as V?;
              }
            }

            // Fusionar decoration con errorText
            final effectiveDecoration = decoration?.copyWith(
                  errorText: field.errorText,
                ) ??
                InputDecoration(
                  errorText: field.errorText,
                );

            return SearchableSelector<V>(
              value: selectedItem,
              onChanged: (V? item) {
                if (item == null) {
                  field.didChange(null);
                } else if (valueMapper != null) {
                  // Convertir el objeto seleccionado (V) al tipo del control (T)
                  final mappedValue = valueMapper(item);
                  field.didChange(mappedValue);
                } else {
                  // Si T == V, usar directamente
                  field.didChange(item as T);
                }
              },
              config: config,
              mode: mode,
              decoration: effectiveDecoration,
              enabled: enabled && field.control.enabled,
              autocorrect: autocorrect,
              enableSuggestions: enableSuggestions,
            );
          },
        );

  @override
  ReactiveFormFieldState<T, T> createState() => ReactiveFormFieldState<T, T>();
}
