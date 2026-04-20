import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';
import '../services/expense_storage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ExpenseStorage _storage = ExpenseStorage();

  final List<String> _categories = const [
    'Food',
    'Travel',
    'Shopping',
    'Bills',
    'Other',
  ];

  final List<Expense> _expenses = [];
  bool _isLoading = true;

  int _selectedTab = 0;
  String _searchQuery = '';
  String _filterCategory = 'All';
  double _monthlyBudget = 20000;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final loadedExpenses = await _storage.loadExpenses();
    final loadedBudget = await _storage.loadBudget();

    setState(() {
      _expenses
        ..clear()
        ..addAll(loadedExpenses);
      _monthlyBudget = loadedBudget;
      _isLoading = false;
    });
  }

  Future<void> _saveExpenses() async {
    await _storage.saveExpenses(_expenses);
  }

  Future<void> _saveBudget(double value) async {
    await _storage.saveBudget(value);
  }

  Future<void> _deleteExpense(String id) async {
    setState(() {
      _expenses.removeWhere((e) => e.id == id);
    });
    await _saveExpenses();
  }

  Future<void> _showBudgetDialog() async {
    final controller =
        TextEditingController(text: _monthlyBudget.toStringAsFixed(0));

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set Monthly Budget'),
          content: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Budget Amount',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final value = double.tryParse(controller.text.trim());
                if (value == null || value <= 0) {
                  return;
                }

                setState(() {
                  _monthlyBudget = value;
                });
                await _saveBudget(value);

                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showExpenseSheet({Expense? editingExpense}) async {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: editingExpense == null
          ? ''
          : editingExpense.amount.toStringAsFixed(0),
    );
    final noteController =
        TextEditingController(text: editingExpense?.note ?? '');

    String selectedCategory = editingExpense?.category ?? _categories.first;
    DateTime selectedDate = editingExpense?.date ?? DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        editingExpense == null ? 'Add Expense' : 'Edit Expense',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final amount = double.tryParse(value ?? '');
                          if (amount == null || amount <= 0) {
                            return 'Enter a valid amount';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setSheetState(() {
                            selectedCategory = value;
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: noteController,
                        decoration: const InputDecoration(
                          labelText: 'Note',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) {
                            return 'Write a short note';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Date: ${DateFormat('dd MMM yyyy').format(selectedDate)}',
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                firstDate: DateTime(2020),
                                lastDate: DateTime.now(),
                                initialDate: selectedDate,
                              );
                              if (picked != null) {
                                setSheetState(() {
                                  selectedDate = picked;
                                });
                              }
                            },
                            child: const Text('Pick Date'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;

                            // Same form handles both add and edit.
                            final expense = Expense(
                              id: editingExpense?.id ??
                                  DateTime.now()
                                      .microsecondsSinceEpoch
                                      .toString(),
                              amount: double.parse(
                                amountController.text.trim(),
                              ),
                              category: selectedCategory,
                              note: noteController.text.trim(),
                              date: selectedDate,
                            );

                            setState(() {
                              if (editingExpense == null) {
                                _expenses.insert(0, expense);
                              } else {
                                final index = _expenses.indexWhere(
                                  (e) => e.id == editingExpense.id,
                                );
                                if (index != -1) {
                                  _expenses[index] = expense;
                                }
                              }
                              _expenses.sort(
                                (a, b) => b.date.compareTo(a.date),
                              );
                            });

                            await _saveExpenses();

                            if (!context.mounted) return;
                            Navigator.pop(context);
                          },
                          child: Text(
                            editingExpense == null
                                ? 'Save Expense'
                                : 'Update Expense',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  double get _weekTotal {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final end = DateTime(now.year, now.month, now.day, 23, 59, 59);

    // Weekly view = today + previous 6 days.
    return _expenses
        .where(
          (e) =>
              e.date.isAfter(start.subtract(const Duration(seconds: 1))) &&
              e.date.isBefore(end.add(const Duration(seconds: 1))),
        )
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  int get _noSpendStreak {
    final set = _expenses
        .map(
          (e) =>
              DateTime(e.date.year, e.date.month, e.date.day).toIso8601String(),
        )
        .toSet();

    int streak = 0;
    DateTime day = DateTime.now();

    // Count backward from today until we find a day with any expense.
    while (true) {
      final key = DateTime(day.year, day.month, day.day).toIso8601String();
      if (set.contains(key)) {
        break;
      }
      streak++;
      day = day.subtract(const Duration(days: 1));
      if (streak > 365) break;
    }

    return streak;
  }

  double get _monthTotal {
    final now = DateTime.now();
    // Used for budget tracking and analytics cards.
    return _expenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  double get _budgetProgress {
    if (_monthlyBudget <= 0) return 0;
    final ratio = _monthTotal / _monthlyBudget;
    // Clamp keeps progress bar safe between 0 and 1.
    return ratio.clamp(0.0, 1.0);
  }

  List<Expense> get _filteredExpenses {
    // Search by note text + optional category filter.
    return _expenses.where((e) {
      final noteMatches =
          e.note.toLowerCase().contains(_searchQuery.toLowerCase());
      final categoryMatches =
          _filterCategory == 'All' || e.category == _filterCategory;
      return noteMatches && categoryMatches;
    }).toList();
  }

  Map<String, double> get _categoryTotals {
    // Pre-fill all categories so analytics always shows every bar.
    final map = <String, double>{
      for (final category in _categories) category: 0.0,
    };

    for (final e in _expenses) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }

    return map;
  }

  Widget _buildSummaryCard() {
    final monthSpent = _monthTotal;
    // Show warning once spending crosses 80% of monthly budget.
    final warning = monthSpent >= (_monthlyBudget * 0.8);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This Week Total: Rs ${_weekTotal.toStringAsFixed(0)}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text('No-Spend Streak: $_noSpendStreak day(s)'),
          const SizedBox(height: 12),
          Text('Monthly Budget: Rs ${_monthlyBudget.toStringAsFixed(0)}'),
          Text('This Month Spent: Rs ${monthSpent.toStringAsFixed(0)}'),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: _budgetProgress),
          if (warning)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Alert: You crossed 80% of monthly budget.',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExpenseTab() {
    final shown = _filteredExpenses;

    return Column(
      children: [
        _buildSummaryCard(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search by note...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.trim();
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _filterCategory,
                items: ['All', ..._categories]
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  // Category dropdown works together with search text.
                  setState(() {
                    _filterCategory = value;
                  });
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text('No matching expenses found.'))
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, index) {
                    final item = shown[index];

                    return Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red.shade400,
                        padding: const EdgeInsets.only(right: 20),
                        alignment: Alignment.centerRight,
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) => _deleteExpense(item.id),
                      // Swipe left to delete quickly from the list.
                      child: Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: ListTile(
                          title: Text(item.note),
                          subtitle: Text(
                            '${item.category} - ${DateFormat('dd MMM yyyy').format(item.date)}',
                          ),
                          trailing: Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Rs ${item.amount.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                onPressed: () =>
                                    _showExpenseSheet(editingExpense: item),
                                icon: const Icon(Icons.edit),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab() {
    final totals = _categoryTotals;
    final maxValue =
        totals.values.fold<double>(0, (prev, e) => e > prev ? e : prev);
    final topCategory =
        totals.entries.reduce((a, b) => a.value >= b.value ? a : b);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Analytics Overview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Total Entries: ${_expenses.length}'),
                Text(
                  'Top Category: ${topCategory.key} '
                  '(Rs ${topCategory.value.toStringAsFixed(0)})',
                ),
                Text('This Month Spent: Rs ${_monthTotal.toStringAsFixed(0)}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Category Totals',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        ..._categories.map((category) {
          final value = totals[category] ?? 0;
          // Each bar is relative to highest category total.
          final ratio =
              maxValue == 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$category: Rs ${value.toStringAsFixed(0)}'),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: ratio, minHeight: 10),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: ListTile(
            title: const Text('Monthly Budget'),
            subtitle: Text('Current: Rs ${_monthlyBudget.toStringAsFixed(0)}'),
            trailing: FilledButton(
              onPressed: _showBudgetDialog,
              child: const Text('Set'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Card(
          child: ListTile(
            title: Text('App Notes'),
            subtitle: Text('This app was made By M.M'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Simple tab switch using one Scaffold and dynamic body.
    Widget body;
    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_selectedTab == 0) {
      body = _buildExpenseTab();
    } else if (_selectedTab == 1) {
      body = _buildAnalyticsTab();
    } else {
      body = _buildSettingsTab();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('SnapSpend Lite'),
        centerTitle: true,
      ),
      body: body,
      floatingActionButton: _selectedTab == 0
          ? FloatingActionButton(
              onPressed: () => _showExpenseSheet(),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() {
            _selectedTab = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: 'Analytics',
          ),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
