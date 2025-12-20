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

  @override
  void initState() {
    super.initState();
    _refreshWorkTimes();
  }

  @override
  void dispose() {
    _countController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _refreshWorkTimes() {
    setState(() {
      _workTimes = _dbHelper.queryAllWorkTimes();
    });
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

  Future<void> _showAddDialog() async {
    _countController.clear();
    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Work Time (Today)'),
          content: TextField(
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
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final int? count = int.tryParse(_countController.text);
                if (count != null && count > 0) {
                  final date = DateTime.now().toString().split(' ')[0];
                  if (await _confirmOverwrite(date)) {
                    await _dbHelper.insertWorkTime({
                      'date': date,
                      'count': count,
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
  }

  Future<void> _showCustomAddDialog() async {
    _countController.clear();
    DateTime selectedDate = DateTime.now();
    _dateController.text = selectedDate.toString().split(' ')[0];

    return showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Custom Work Entry'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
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
                    autofocus: true,
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    final int? count = int.tryParse(_countController.text);
                    if (count != null && count > 0) {
                      if (await _confirmOverwrite(_dateController.text)) {
                        await _dbHelper.insertWorkTime({
                          'date': _dateController.text,
                          'count': count,
                        });
                        Navigator.pop(context);
                        _refreshWorkTimes();
                      }
                    }
                  },
                  child: const Text('Save'),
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
    DateTime selectedDate = DateTime.parse(item['date']);

    return showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Edit Work Entry'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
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
                    autofocus: true,
                  ),
                ],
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
            icon: const Icon(Icons.more_time),
            tooltip: 'Custom Entry',
            onPressed: _showCustomAddDialog,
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
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = data[index];
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.calendar_today)),
                title: Text('Date: ${item['date']}'),
                subtitle: Text.rich(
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
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: Colors.blueAccent),
                      onPressed: () => _showEditDialog(item),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () async {
                        bool? confirm = await showDialog<bool>(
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

                        if (confirm == true) {
                          await _dbHelper.deleteWorkTime(item['id']);
                          _refreshWorkTimes();
                        }
                      },
                    ),
                  ],
                ),
              );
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
