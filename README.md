# Searchable Selector

A flexible and customizable searchable selector widget for Flutter with support for local, remote, and hybrid search modes.

[![pub package](https://img.shields.io/pub/v/searchable_selector.svg)](https://pub.dev/packages/searchable_selector)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

## Features

✨ **Multiple Widgets**
- 📋 SearchableSelector: Read-only dropdown selector
- ⌨️ SearchableAutocomplete: Editable field with suggestions
- 🎭 SearchableModal: Full-screen modal picker

✨ **Multiple Search Modes**
- 🏠 Local: Search in-memory lists
- 🌐 Remote: Search via API calls
- 🔄 Hybrid: Local first, fallback to remote

🎨 **Flexible UI**
- Dropdown overlay with intelligent positioning
- Autocomplete with type-ahead suggestions
- Modal bottom sheet option
- Fully customizable `InputDecoration`
- Automatic safe area handling (notch, dynamic island)
- Always-visible scrollbar
- Adaptive height based on content

⚡ **Performance**
- Debounced search input
- Lazy loading support
- Automatic initial search (`fetchOnOpen`)
- Configurable minimum search length

📱 **Responsive Design**
- Adapts to keyboard visibility
- Smart positioning (opens above when needed)
- Respects safe areas
- Touch-optimized item height

🔧 **Developer Friendly**
- Generic type support for any data model
- ReactiveFormField integration
- Custom validators and validation messages
- Leading/subtitle builders for rich item display
- Configurable max lines for item text

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  searchable_selector: ^1.1.0
```

Then run:

```bash
flutter pub get
```

## Usage

### Basic Local Search

```dart
import 'package:searchable_selector/searchable_selector.dart';

SearchableSelector<Country>(
  value: selectedCountry,
  onChanged: (country) {
    setState(() => selectedCountry = country);
  },
  config: SearchableSelectorConfig(
    label: 'País',
    displayText: (country) => country.name,
    searchHint: 'Buscar país...',
    localItems: countries,
  ),
)
```

### Remote Search

```dart
SearchableSelector<User>(
  value: selectedUser,
  onChanged: (user) => setState(() => selectedUser = user),
  config: SearchableSelectorConfig(
    displayText: (user) => user.name,
    searchHint: 'Buscar usuario...',
    onSearch: (query) async {
      final response = await api.searchUsers(query);
      return response.users;
    },
    fetchOnOpen: true, // Load results on open
    initialSearchQuery: '', // Empty query loads all
  ),
  mode: SearchMode.remote,
)
```

### Hybrid Search with Rich Items

```dart
SearchableSelector<Product>(
  value: selectedProduct,
  onChanged: (product) => setState(() => selectedProduct = product),
  config: SearchableSelectorConfig(
    displayText: (p) => p.name,
    subtitleBuilder: (p) => Text('\$${p.price}'),
    leadingBuilder: (p) => CircleAvatar(
      backgroundImage: NetworkImage(p.imageUrl),
    ),
    localItems: cachedProducts,
    onSearch: (query) => api.searchProducts(query),
    maxLines: 2, // Allow product names to wrap
  ),
  mode: SearchMode.hybrid,
)
```

### ReactiveForm Integration

```dart
ReactiveSearchableSelector<String, Country>(
  formControlName: 'country',
  config: SearchableSelectorConfig(
    label: 'País',
    displayText: (country) => country.name,
    localItems: countries,
  ),
  validationMessages: {
    'required': (error) => 'El país es requerido',
  },
  valueMapper: (country) => country.code,
  itemFinder: (code) => countries.firstWhere((c) => c.code == code),
)
```

### Custom Decoration

```dart
SearchableSelector<City>(
  value: selectedCity,
  onChanged: (city) => setState(() => selectedCity = city),
  decoration: InputDecoration(
    labelText: 'Ciudad',
    helperText: 'Seleccione su ciudad de residencia',
    prefixIcon: Icon(Icons.location_city),
    border: OutlineInputBorder(),
  ),
  config: SearchableSelectorConfig(
    displayText: (city) => city.name,
    localItems: cities,
  ),
)
```

### Autocomplete Usage (Local)

For scenarios where users need to type freely with suggestions:

```dart
SearchableAutocomplete<Country>(
  value: selectedCountry,
  onChanged: (country) {
    setState(() => selectedCountry = country);
  },
  onTextChanged: (text) {
    print('User is typing: $text');
  },
  config: SearchableSelectorConfig(
    label: 'Country',
    displayText: (country) => country.name,
    searchHint: 'Type to search...',
    localItems: countries,
    minSearchLength: 2, // Show results after 2 characters
  ),
)
```

### Autocomplete with Remote Search (Recommended)

**Perfect for large datasets and API searches:**

```dart
SearchableAutocomplete<User>(
  value: selectedUser,
  onChanged: (user) => setState(() => selectedUser = user),
  onTextChanged: (text) {
    // Optional: track what user is typing
    print('Searching for: $text');
  },
  config: SearchableSelectorConfig(
    label: 'Search Users',
    displayText: (user) => user.name,
    searchHint: 'Type to search users...',
    minSearchLength: 3, // Start searching after 3 characters
    debounceDuration: Duration(milliseconds: 500), // Wait 500ms after typing stops
    onSearch: (query) async {
      // Call your API
      final response = await api.searchUsers(query);
      return response.users;
    },
  ),
  mode: SearchMode.remote,
)
```

**Key features:**
- ✅ Overlay closes automatically when text is cleared
- ✅ Shows loading indicator (CircularProgressIndicator) while searching
- ✅ Debounced input to reduce API calls
- ✅ Only searches when minimum characters are typed

### ReactiveForm Autocomplete

```dart
ReactiveSearchableAutocomplete<String, Country>(
  formControlName: 'country',
  config: SearchableSelectorConfig(
    label: 'Country',
    displayText: (country) => country.name,
    localItems: countries,
    minSearchLength: 2,
  ),
  validationMessages: {
    'required': (error) => 'Country is required',
  },
  valueMapper: (country) => country.code,
  itemFinder: (code) => countries.firstWhere((c) => c.code == code),
  onTextChanged: (text) {
    // React to user typing
  },
)
```

### Disabling Autocorrect and Suggestions

For fields like email, document numbers, or codes where autocorrection is not desired:

```dart
SearchableAutocomplete<Country>(
  value: selectedCountry,
  onChanged: (country) => setState(() => selectedCountry = country),
  autocorrect: false,  // Disable autocorrection
  enableSuggestions: false,  // Disable keyboard suggestions
  config: SearchableSelectorConfig(
    displayText: (country) => country.name,
    localItems: countries,
  ),
)
```

Both parameters are `bool?` (nullable) and delegate to Flutter's TextField default behavior when `null`. Set them explicitly to `false` for:
- Email addresses
- Document/ID numbers
- Verification codes
- API keys or tokens
- Any field where autocorrection could cause issues

## Widgets Comparison

| Feature | SearchableSelector | SearchableAutocomplete |
|---------|-------------------|------------------------|
| TextField | Read-only (tap to open) | Editable (type directly) |
| Overlay opens | On tap | When typing shows results |
| Overlay closes | Manual or selection | When text is cleared |
| User can type | ❌ No | ✅ Yes |
| Loading indicator | In dropdown | In suffixIcon |
| Best for | Selecting from list | Large datasets, API search |
| Typical use | Fixed list of options | Search as you type |

## Configuration Options

### SearchableSelectorConfig

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `displayText` | `String Function(T)` | required | How to display each item |
| `label` | `String?` | `null` | Label for the field |
| `searchHint` | `String` | `'Escribe algo...'` | Placeholder in search field |
| `emptyMessage` | `String` | `'No se encontraron resultados'` | Message when no results |
| `errorMessage` | `String?` | `null` | Custom error message |
| `localItems` | `List<T>?` | `null` | Items for local search |
| `onSearch` | `Future<List<T>> Function(String)?` | `null` | Remote search function |
| `localFilter` | `bool Function(T, String)?` | `null` | Custom filter function |
| `leadingBuilder` | `Widget? Function(T)?` | `null` | Build leading widget |
| `subtitleBuilder` | `Widget? Function(T)?` | `null` | Build subtitle widget |
| `debounceDuration` | `Duration` | `300ms` | Debounce delay |
| `minSearchLength` | `int` | `0` | Min chars to trigger search |
| `showClearButton` | `bool` | `true` | Show X button when selected |
| `fetchOnOpen` | `bool` | `false` | Auto-search on open |
| `initialSearchQuery` | `String` | `''` | Initial search query |
| `maxLines` | `int` | `1` | Max lines for item text |

### SearchMode

- `SearchMode.local` - Search only in `localItems`
- `SearchMode.remote` - Search only via `onSearch`
- `SearchMode.hybrid` - Try local first, then remote

## Advanced Features

### Automatic Initial Search

Load data when dropdown opens:

```dart
config: SearchableSelectorConfig(
  fetchOnOpen: true, // Enable auto-search
  initialSearchQuery: '', // Empty = load all
  onSearch: (query) => api.fetchItems(query),
),
mode: SearchMode.remote,
```

### Type Mapping for ReactiveForms

Store a simple value while displaying rich objects:

```dart
ReactiveSearchableSelector<String, Country>(
  formControlName: 'countryCode', // Form stores string
  config: SearchableSelectorConfig(
    displayText: (country) => country.name, // Display Country object
    localItems: countries,
  ),
  valueMapper: (country) => country.code, // Country → String
  itemFinder: (code) => countries.firstWhereOrNull((c) => c.code == code), // String → Country
)
```

### Smart Positioning

The dropdown automatically:
- Opens below by default
- Opens above if not enough space below
- Respects safe areas (notch, dynamic island)
- Adapts height to available space
- Considers keyboard visibility

## Examples

See the `/example` folder for complete examples including:
- Basic usage
- Remote API integration
- ReactiveForm integration
- Custom styling
- Advanced filtering

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Credits

Built with ❤️ using Flutter
