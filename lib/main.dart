import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool isDark = false;

  void toggleTheme() {
    setState(() {
      isDark = !isDark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: isDark ? ThemeData.dark() : ThemeData.light(),
      home: TodoPage(toggleTheme: toggleTheme),
    );
  }
}

class TodoPage extends StatefulWidget {
  final VoidCallback toggleTheme;
  TodoPage({required this.toggleTheme});

  @override
  _TodoPageState createState() => _TodoPageState();
}

class _TodoPageState extends State<TodoPage> {
  Database? db;
  TextEditingController controller = TextEditingController();
  List<Map<String, dynamic>> tasks = [];

  @override
  void initState() {
    super.initState();
    initDB();
  }

  Future<void> initDB() async {
    db = await openDatabase(
      join(await getDatabasesPath(), 'todo.db'),
      onCreate: (database, version) {
        return database.execute(
          "CREATE TABLE tasks(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, completed INTEGER)",
        );
      },
      version: 1,
    );
    loadTasks();
  }

  Future<void> loadTasks() async {
    final data = await db!.query('tasks');
    setState(() {
      tasks = data;
    });
  }

  // ADD
  Future<void> addTask() async {
    if (controller.text.trim().isEmpty) return;

    await db!.insert('tasks', {
      'title': controller.text,
      'completed': 0,
    });

    controller.clear();
    loadTasks();
  }

  // TOGGLE
  Future<void> toggleTask(int id, int current) async {
    await db!.update(
      'tasks',
      {'completed': current == 1 ? 0 : 1},
      where: 'id=?',
      whereArgs: [id],
    );
    loadTasks();
  }

  // DELETE
  Future<void> deleteTask(int id) async {
    await db!.delete('tasks', where: 'id=?', whereArgs: [id]);
    loadTasks();
  }

  // EDIT
  void editTask(int id, String oldTitle) {
    TextEditingController editController =
    TextEditingController(text: oldTitle);

    showDialog(
      context: this.context,
      builder: (context) => AlertDialog(
        title: Text("Edit Task"),
        content: TextField(controller: editController),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              await db!.update(
                'tasks',
                {'title': editController.text},
                where: 'id=?',
                whereArgs: [id],
              );
              Navigator.pop(context);
              loadTasks();
            },
            child: Text("Save"),
          )
        ],
      ),
    );
  }

  // CLEAR COMPLETED
  Future<void> clearCompleted() async {
    await db!.delete('tasks', where: 'completed=1');
    loadTasks();
  }

  // DELETE ALL
  Future<void> deleteAll() async {
    await db!.delete('tasks');
    loadTasks();
  }

  @override
  Widget build(BuildContext context) {
    var pending = tasks.where((t) => t['completed'] == 0).toList();
    var completed = tasks.where((t) => t['completed'] == 1).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text("To-Do App"),
        actions: [
          IconButton(
            icon: Icon(Icons.dark_mode),
            onPressed: widget.toggleTheme,
          )
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: addTask,
        child: Icon(Icons.add),
      ),

      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(10),
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: "Enter task",
                border: OutlineInputBorder(),
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(
                  onPressed: clearCompleted,
                  child: Text("Clear Completed"),
                ),
                ElevatedButton(
                  onPressed: deleteAll,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red),
                  child: Text("Delete All"),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              children: [
                sectionTitle("Pending Tasks"),
                ...pending.map((t) => taskTile(t)),

                sectionTitle("Completed Tasks"),
                ...completed.map((t) => taskTile(t)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: EdgeInsets.all(10),
      child: Text(text,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  Widget taskTile(Map task) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: ListTile(
        leading: Checkbox(
          value: task['completed'] == 1,
          onChanged: (_) =>
              toggleTask(task['id'], task['completed']),
        ),
        title: Text(
          task['title'],
          style: TextStyle(
            decoration: task['completed'] == 1
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: Colors.blue),
              onPressed: () =>
                  editTask(task['id'], task['title']),
            ),
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red),
              onPressed: () => deleteTask(task['id']),
            ),
          ],
        ),
      ),
    );
  }
}