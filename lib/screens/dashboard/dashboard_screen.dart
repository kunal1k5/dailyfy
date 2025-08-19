import 'package:dailyfy/models/task_model.dart';
import 'package:dailyfy/widgets/custom_widgets.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TaskProvider>();
    final last7 = p.last7DaysCompletion();

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _tileWrapper(context, child: StatTile(title: 'Today', done: p.doneToday, total: p.totalToday, color: Colors.indigo)),
                _tileWrapper(context, child: StatTile(title: 'This Week', done: p.doneThisWeek, total: p.totalThisWeek, color: Colors.teal)),
                _tileWrapper(context, child: StatTile(title: 'This Month', done: p.doneThisMonth, total: p.totalThisMonth, color: Colors.pinkAccent)),
              ],
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Last 7 days'),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 200,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: last7.map((d) {
                      final done = d['done'] as int;
                      final total = d['total'] as int;
                      final label = d['label'] as String;
                      final percent = total == 0 ? 0.0 : (done / total);
                      return Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FittedBox(fit: BoxFit.scaleDown, child: Text('$done/$total', style: Theme.of(context).textTheme.labelSmall)),
                            const SizedBox(height: 4),
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor: 0.15 + (0.85 * percent),
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withOpacity(.2 + .6 * percent),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: Theme.of(context).textTheme.labelSmall)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tileWrapper(BuildContext context, {required Widget child}) {
    final w = MediaQuery.of(context).size.width;
    final isWide = w > 600;
    final tileWidth = isWide ? (w - 60) / 3 : double.infinity;
    return SizedBox(width: tileWidth, child: child);
  }
}