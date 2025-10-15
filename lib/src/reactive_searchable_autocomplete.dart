import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import 'searchable_autocomplete.dart';

/// Wrapper del SearchableAutocomplete para integrarse con ReactiveForms
///
/// Soporta dos tipos genéricos:
/// - [T]: Tipo del valor del FormControl (ej: String, int, Country)
/// - [V]: Tipo de los objetos en la lista (ej: Country, User)
///
/// Uso simple (mismo tipo):
/// ```dart
/// ReactiveSearchableAutocomplete<Country>(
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
/// ReactiveSearchableAutocomplete<String, Country>(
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
class ReactiveSearchableAutocomplete<T, V> extends ReactiveFormField<T, T> {
  ReactiveSearchableAutocomplete({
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
    ValueChanged<String>? onTextChanged,
    bool? autocorrect,
    bool? enableSuggestions,
  }) : super(
          builder: (ReactiveFormFieldState<T, T> field) {
            // Convertir el valor del control (T) al objeto para mostrar (V)
            V? selectedItem;
            final controlValue = field.value;
            if (controlValue != null) {
              if (itemFinder != null) {
                selectedItem = itemFinder(controlValue);
              } else {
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

            return SearchableAutocomplete<V>(
              value: selectedItem,
              onChanged: (V? item) {
                if (item == null) {
                  field.didChange(null);
                } else if (valueMapper != null) {
                  final mappedValue = valueMapper(item);
                  field.didChange(mappedValue);
                } else {
                  field.didChange(item as T);
                }
              },
              onTextChanged: (text) {
                onTextChanged?.call(text);
                // Si el usuario está escribiendo, marcar el control como "touched"
                field.control.markAsTouched();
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
