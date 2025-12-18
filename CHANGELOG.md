## 1.1.6

* Added automatic scroll behavior when keyboard appears:
  * Implements Flutter's native TextField pattern using `WidgetsBindingObserver.didChangeMetrics()`
  * Smoothly scrolls the parent `ScrollView` to keep the selector visible above the keyboard
  * Adds 20px padding between the input and keyboard (matching Flutter's `scrollPadding`)
  * Works seamlessly with forms at the bottom of scrollable views

## 1.1.5

* Added loading state support for SearchableSelector:
  * Added `isLoadingInitialData` parameter to `SearchableSelectorConfig`
  * Shows `CircularProgressIndicator` in suffixIcon when loading initial data
  * Prevents opening dropdown while `isLoadingInitialData` is true
  * Fixes issue where opening selector before data loads shows "No results" permanently

## 1.1.4

* Improved SearchableAutocomplete stability:
  * Fixed potential race condition when closing dropdown - replaced `_closeDropdown()` with safer setState approach
  * Added additional mounted check before updating state to prevent errors during widget disposal

## 1.1.3

* Fixed SearchableAutocomplete interaction issues:
  * Added `useRootOverlay` parameter to control overlay placement (defaults to true)
  * Improved focus handling with delay to prevent premature dropdown closure when interacting with overlay items
  * Fixed suffixIcon not hiding when widget is disabled (now returns null instead of disabled icon)
* Improved disabled state visual feedback:
  * Added opacity effect (0.5) to both SearchableAutocomplete and SearchableSelector when disabled
  * Better visual distinction between enabled and disabled states

## 1.1.2

* Added `autocorrect` and `enableSuggestions` optional parameters to SearchableAutocomplete and ReactiveSearchableAutocomplete
  * Both are `bool?` (nullable) to delegate default behavior to Flutter framework
  * Set explicitly to `false` for email, document numbers, or other fields where autocorrection is not desired
  * Leave as `null` (default) to use Flutter's standard TextField behavior

## 1.1.1

* Fixed SearchableAutocomplete bugs:
  * CircularProgressIndicator now shows immediately when typing starts (before debounce)
  * Overlay now updates correctly with new search results when typing while overlay is open
  * Fixed issue where search would only work once until overlay was manually closed

## 1.1.0

* Added SearchableAutocomplete widget
  * TextField editable - permite escribir directamente
  * Optimizado para búsqueda remota con listas largas
  * Overlay se muestra solo cuando hay resultados
  * Overlay se cierra automáticamente al borrar todo el contenido
  * Muestra CircularProgressIndicator en suffixIcon durante búsqueda
  * Callback onTextChanged para escuchar cambios de texto
  * Debounce configurable para reducir llamadas a API
  * Mismo posicionamiento inteligente que SearchableSelector
* Added ReactiveSearchableAutocomplete for ReactiveForm integration
* Improved documentation with autocomplete examples and remote search patterns

## 1.0.0

* Initial release
* Local, remote, and hybrid search modes
* Dropdown and modal implementations
* ReactiveForm integration (supports reactive_forms 18.x)
* Customizable appearance and behavior
* Smart positioning with safe area support
* Automatic initial search support
* Type mapping for form values
* Validation messages support
* Always-visible scrollbar
* Adaptive height based on content
* Keyboard-aware positioning
