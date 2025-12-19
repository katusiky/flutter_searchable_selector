import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:searchable_selector/searchable_selector.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Searchable Selector Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ExamplePage(),
    );
  }
}

class Country {
  final String code;
  final String name;

  const Country(this.code, this.name);
}

const countries = [
  Country('US', 'United States'),
  Country('CA', 'Canada'),
  Country('MX', 'Mexico'),
  Country('BR', 'Brazil'),
  Country('AR', 'Argentina'),
  Country('ES', 'Spain'),
  Country('FR', 'France'),
  Country('DE', 'Germany'),
  Country('IT', 'Italy'),
  Country('UK', 'United Kingdom'),
];

class ExamplePage extends StatefulWidget {
  const ExamplePage({super.key});

  @override
  State<ExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<ExamplePage> {
  Country? selectedCountry;
  Country? autocompleteCountry;
  String autocompleteText = '';

  final form = FormGroup({
    'country': FormControl<String>(validators: [Validators.required]),
    'autocompleteCountry':
        FormControl<String>(validators: [Validators.required]),
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Searchable Selector Example'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Basic Usage',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SearchableSelector<Country>(
            value: selectedCountry,
            onChanged: (country) {
              setState(() => selectedCountry = country);
            },
            config: SearchableSelectorConfig(
              label: 'Country',
              displayText: (country) => '${country.name} (${country.code})',
              searchHint: 'Search country...',
              emptyMessage: 'No countries found',
              localItems: countries,
            ),
          ),
          const SizedBox(height: 16),
          if (selectedCountry != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Selected: ${selectedCountry!.name}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Autocomplete Usage',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SearchableAutocomplete<Country>(
            value: autocompleteCountry,
            onChanged: (country) {
              setState(() => autocompleteCountry = country);
            },
            onTextChanged: (text) {
              setState(() => autocompleteText = text);
            },
            config: SearchableSelectorConfig(
              label: 'Country (Autocomplete)',
              displayText: (country) => '${country.name} (${country.code})',
              searchHint: 'Type to search...',
              emptyMessage: 'No countries found',
              localItems: countries,
              minSearchLength: 2,
            ),
          ),
          const SizedBox(height: 16),
          if (autocompleteCountry != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selected: ${autocompleteCountry!.name}',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Current text: $autocompleteText',
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'ReactiveForm Integration',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ReactiveForm(
            formGroup: form,
            child: Column(
              children: [
                ReactiveSearchableSelector<String, Country>(
                  formControlName: 'country',
                  config: SearchableSelectorConfig(
                    label: 'Country',
                    displayText: (country) =>
                        '${country.name} (${country.code})',
                    searchHint: 'Search country...',
                    localItems: countries,
                  ),
                  validationMessages: {
                    'required': (error) => 'Country is required',
                  },
                  valueMapper: (country) => country.code,
                  itemFinder: (code) => countries.cast<Country?>().firstWhere(
                        (c) => c?.code == code,
                        orElse: () => null,
                      ),
                ),
                const SizedBox(height: 32),
                ReactiveSearchableAutocomplete<String, Country>(
                  formControlName: 'autocompleteCountry',
                  config: SearchableSelectorConfig(
                    label: 'Country (Reactive Autocomplete)',
                    displayText: (country) =>
                        '${country.name} (${country.code})',
                    searchHint: 'Type to search...',
                    localItems: countries,
                    minSearchLength: 2,
                  ),
                  validationMessages: {
                    'required': (error) => 'Country is required',
                  },
                  valueMapper: (country) => country.code,
                  itemFinder: (code) => countries.cast<Country?>().firstWhere(
                        (c) => c?.code == code,
                        orElse: () => null,
                      ),
                  onTextChanged: (text) {
                    debugPrint('User is typing: $text');
                  },
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    if (form.valid) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Form submitted:\n'
                              'Selector: ${form.control('country').value}\n'
                              'Autocomplete: ${form.control('autocompleteCountry').value}'),
                        ),
                      );
                    } else {
                      form.markAllAsTouched();
                    }
                  },
                  child: const Text('Submit'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
