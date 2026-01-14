import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'database_helper.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Work Time Tracker',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'How Long Today'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  late Future<List<Map<String, dynamic>>> _workTimes;
  final TextEditingController _countController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _remarkController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _refreshWorkTimes();
  }

  @override
  void dispose() {
    _countController.dispose();
    _dateController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  void _refreshWorkTimes() {
    setState(() {
      _workTimes = _dbHelper.queryAllWorkTimes();
    });
  }

  String _getMonthKey(String date) {
    return date.substring(0, 7); // Extracts "YYYY-MM" from "YYYY-MM-DD"
  }

  String _formatMonth(String monthKey) {
    try {
      final parts = monthKey.split('-');
      final year = parts[0];
      final monthIndex = int.parse(parts[1]) - 1;
      const months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return '${months[monthIndex]} $year';
    } catch (e) {
      return monthKey;
    }
  }

  Future<bool> _confirmOverwrite(String date) async {
    final existing = await _dbHelper.getWorkTimeByDate(date);
    if (existing == null) return true;

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm Overwrite'),
            content: Text('A record already exists for $date. Do you want to overwrite it?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Overwrite')),
            ],
          ),
        ) ??
        false;
  }

  Widget _buildRemarkSuggestions(List<String> suggestions, StateSetter dialogSetState) {
    if (suggestions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Wrap(
        spacing: 8.0,
        children: suggestions.map((remark) {
          return ActionChip(
            label: Text(remark, style: const TextStyle(fontSize: 12)),
            onPressed: () {
              dialogSetState(() {
                _remarkController.text = remark;
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Future<void> _showAddDialog() async {
    _countController.clear();
    _remarkController.clear();
    DateTime now = DateTime.now();
    DateTime selectedDate = now.hour < 6 
        ? now.subtract(const Duration(days: 1)) 
        : now;
    _dateController.text = selectedDate.toString().split(' ')[0];
    
    final suggestions = await _dbHelper.getUniqueRemarks();

    if (!mounted) return;

    return showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: InkWell(
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2101),
                  );
                  if (picked != null) {
                    setState(() {
                      selectedDate = picked;
                      _dateController.text = picked.toString().split(' ')[0];
                    });
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_dateController.text),
                    const SizedBox(width: 8),
                    const Icon(Icons.calendar_today, size: 18),
                  ],
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _countController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      decoration: const InputDecoration(
                        labelText: 'Count',
                        suffixText: 'hours',
                      ),
                      autofocus: true,
                    ),
                    TextField(
                      controller: _remarkController,
                      decoration: const InputDecoration(
                        labelText: 'Remark (Optional)',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    _buildRemarkSuggestions(suggestions, setState),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    final int? count = int.tryParse(_countController.text);
                    if (count != null && count >= 0) {
                      final date = _dateController.text;
                      if (await _confirmOverwrite(date)) {
                        await _dbHelper.insertWorkTime({
                          'date': date,
                          'count': count,
                          'remark': _remarkController.text,
                        });
                        Navigator.pop(context);
                        _refreshWorkTimes();
                      }
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showEditDialog(Map<String, dynamic> item) async {
    _countController.text = item['count'].toString();
    _dateController.text = item['date'];
    _remarkController.text = item['remark'] ?? '';
    DateTime selectedDate = DateTime.parse(item['date']);
    
    final suggestions = await _dbHelper.getUniqueRemarks();

    if (!mounted) return;

    return showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Edit Work Entry'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _dateController,
                      readOnly: true,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2101),
                        );
                        if (picked != null) {
                          setState(() {
                            selectedDate = picked;
                            _dateController.text = picked.toString().split(' ')[0];
                          });
                        }
                      },
                    ),
                    TextField(
                      controller: _countController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      decoration: const InputDecoration(
                        labelText: 'Count',
                        suffixText: 'hours',
                      ),
                    ),
                    TextField(
                      controller: _remarkController,
                      decoration: const InputDecoration(
                        labelText: 'Remark (Optional)',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    _buildRemarkSuggestions(suggestions, setState),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    final int? count = int.tryParse(_countController.text);
                    if (count != null && count > 0) {
                      await _dbHelper.updateWorkTime({
                        'id': item['id'],
                        'date': _dateController.text,
                        'count': count,
                        'remark': _remarkController.text,
                      });
                      Navigator.pop(context);
                      _refreshWorkTimes();
                    }
                  },
                  child: const Text('Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool?> _showDeleteConfirmDialog() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record'),
        content: const Text('Are you sure you want to delete this record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAllWorkTimes() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete All Records'),
        content: const Text('Are you sure you want to delete all work time records? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.deleteAllWorkTimes();
      _refreshWorkTimes();
    }
  }

  int _calculateMonthlyTotal(List<Map<String, dynamic>> data, String monthKey) {
    return data
        .where((item) => _getMonthKey(item['date']) == monthKey)
        .fold(0, (sum, item) => sum + (item['count'] as int));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _refreshWorkTimes,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            tooltip: 'Remove All',
            onPressed: _deleteAllWorkTimes,
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _workTimes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No work time recorded yet.'));
          }

          final data = snapshot.data!;
          return ListView.separated(
            itemCount: data.length,
            separatorBuilder: (context, index) {
              final currentMonth = _getMonthKey(data[index]['date']);
              final nextMonth = (index + 1 < data.length) ? _getMonthKey(data[index + 1]['date']) : null;
              if (currentMonth != nextMonth && nextMonth != null) {
                return const SizedBox.shrink();
              }
              return const Divider(height: 1);
            },
            itemBuilder: (context, index) {
              final item = data[index];
              final monthKey = _getMonthKey(item['date']);
              final bool showHeader = index == 0 || _getMonthKey(data[index - 1]['date']) != monthKey;

              Widget listItem = Dismissible(
                key: Key(item['id'].toString()),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direction) => _showDeleteConfirmDialog(),
                onDismissed: (direction) async {
                  await _dbHelper.deleteWorkTime(item['id']);
                  _refreshWorkTimes();
                },
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.calendar_today)),
                  title: Text('${item['date']}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: 'Work: ',
                          children: [
                            TextSpan(
                              text: '${item['count']}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                            const TextSpan(text: ' hours'),
                          ],
                        ),
                      ),
                      if (item['remark'] != null && item['remark'].toString().isNotEmpty)
                        Text(
                          'Remark: ${item['remark']}',
                          style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
                        ),
                    ],
                  ),
                  onLongPress: () => _showEditDialog(item),
                ),
              );

              if (showHeader) {
                final total = _calculateMonthlyTotal(data, monthKey);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      color: Colors.grey[200],
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatMonth(monthKey),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          Text(
                            'Total: $total h',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple),
                          ),
                        ],
                      ),
                    ),
                    listItem,
                  ],
                );
              }

              return listItem;
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        tooltip: 'Add Today',
        child: const Icon(Icons.add),
      ),
    );
  }
}
