/// Renders one question's input (or read-only review) for every type.
library;

import 'package:flutter/material.dart';

import 'models.dart';
import 'strings.dart';

class QuestionView extends StatelessWidget {
  final Question question;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final S s;
  final bool readOnly;
  final bool showWrittenRubric;
  const QuestionView({
    super.key,
    required this.question,
    required this.value,
    required this.onChanged,
    required this.s,
    this.readOnly = false,
    this.showWrittenRubric = false,
  });

  @override
  Widget build(BuildContext context) {
    final q = question;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (q.passage != null && q.passage!.isNotEmpty)
          Card(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(q.passage!),
            ),
          ),
        Text(q.prompt, style: theme.textTheme.titleMedium),
        if (q.promptMm != null && q.promptMm!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(q.promptMm!, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: 12),
        _input(context),
      ],
    );
  }

  Widget _input(BuildContext context) {
    final q = question;
    switch (q.type) {
      case 'mcq_single':
      case 'passage_set':
      case 'true_false':
        return RadioGroup<int>(
          groupValue: value is num ? (value as num).toInt() : null,
          onChanged: readOnly ? (_) {} : (v) => onChanged(v),
          child: Column(
            children: [
              for (var i = 0; i < q.options.length; i++)
                RadioListTile<int>(
                  value: i,
                  enabled: !readOnly,
                  title: Text(q.options[i]),
                  dense: true,
                ),
            ],
          ),
        );
      case 'mcq_multi':
        final selected = (value is List)
            ? (value as List).map((e) => (e as num).toInt()).toSet()
            : <int>{};
        return Column(
          children: [
            for (var i = 0; i < q.options.length; i++)
              CheckboxListTile(
                value: selected.contains(i),
                onChanged: readOnly
                    ? null
                    : (v) {
                        final next = {...selected};
                        v == true ? next.add(i) : next.remove(i);
                        onChanged(next.toList()..sort());
                      },
                title: Text(q.options[i]),
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
              ),
          ],
        );
      case 'fill_blank':
      case 'numeric':
        return TextFormField(
          key: ValueKey('text-${q.id}'),
          initialValue: value?.toString() ?? '',
          enabled: !readOnly,
          keyboardType:
              q.type == 'numeric' ? const TextInputType.numberWithOptions(decimal: true, signed: true) : TextInputType.text,
          decoration: InputDecoration(
            labelText: s.yourAnswer,
            border: const OutlineInputBorder(),
          ),
          onChanged: (v) => onChanged(q.type == 'numeric' ? (double.tryParse(v) ?? v) : v),
        );
      case 'matching':
        final chosen = (value is Map)
            ? Map<String, String>.from((value as Map).map((k, v) => MapEntry(k.toString(), v.toString())))
            : <String, String>{};
        final rights = q.pairs.map((p) => p[1]).toList();
        return Column(
          children: [
            for (final pair in q.pairs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(pair[0])),
                    const Icon(Icons.arrow_forward, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: chosen[pair[0]],
                        isExpanded: true,
                        decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
                        items: rights
                            .map((r) => DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: readOnly
                            ? null
                            : (v) {
                                if (v == null) return;
                                onChanged({...chosen, pair[0]: v});
                              },
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case 'ordering':
        final order = (value is List && (value as List).length == q.options.length)
            ? (value as List).map((e) => (e as num).toInt()).toList()
            : List.generate(q.options.length, (i) => i).reversed.toList();
        if (readOnly) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < order.length; i++)
                ListTile(leading: CircleAvatar(child: Text('${i + 1}')), title: Text(q.options[order[i]]), dense: true),
            ],
          );
        }
        return ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          onReorder: (oldIndex, newIndex) {
            final next = [...order];
            if (newIndex > oldIndex) newIndex--;
            next.insert(newIndex, next.removeAt(oldIndex));
            onChanged(next);
          },
          children: [
            for (var i = 0; i < order.length; i++)
              ListTile(
                key: ValueKey('ord-${q.id}-${order[i]}'),
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(q.options[order[i]]),
                trailing: const Icon(Icons.drag_handle),
                dense: true,
              ),
          ],
        );
      case 'written':
        final map = (value is Map) ? Map<String, dynamic>.from(value as Map) : <String, dynamic>{};
        final checked = ((map['rubricChecked'] as List?) ?? const []).map((e) => e == true).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: ValueKey('written-${q.id}'),
              initialValue: map['text']?.toString() ?? '',
              enabled: !readOnly,
              minLines: 5,
              maxLines: 12,
              decoration: InputDecoration(labelText: s.yourAnswer, border: const OutlineInputBorder()),
              onChanged: (v) => onChanged({...map, 'text': v, 'rubricChecked': checked}),
            ),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.info_outline, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(s.writtenSelfMark, style: Theme.of(context).textTheme.bodySmall)),
            ]),
            if (showWrittenRubric && q.modelAnswer != null) ...[
              const SizedBox(height: 12),
              Text(s.modelAnswer, style: Theme.of(context).textTheme.titleSmall),
              SelectableText(q.modelAnswer!),
            ],
            if (showWrittenRubric && q.rubric.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (var i = 0; i < q.rubric.length; i++)
                CheckboxListTile(
                  value: i < checked.length && checked[i],
                  onChanged: readOnly
                      ? null
                      : (v) {
                          final next = List<bool>.generate(q.rubric.length,
                              (j) => j < checked.length ? checked[j] : false);
                          next[i] = v == true;
                          onChanged({...map, 'text': map['text'] ?? '', 'rubricChecked': next});
                        },
                  title: Text(q.rubric[i]),
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
            ],
          ],
        );
      default:
        return Text('Unsupported question type: ${q.type}');
    }
  }
}

/// Human-readable correct answer for review screens.
String correctAnswerText(Question q) {
  switch (q.type) {
    case 'mcq_single':
    case 'passage_set':
    case 'true_false':
      var a = q.answer;
      if (a is bool) a = a ? 0 : 1;
      if (a is num && a.toInt() >= 0 && a.toInt() < q.options.length) {
        return q.options[a.toInt()];
      }
      return '$a';
    case 'mcq_multi':
      return ((q.answer as List?) ?? const [])
          .map((e) => q.options[(e as num).toInt()])
          .join('; ');
    case 'matching':
      return q.pairs.map((p) => '${p[0]} → ${p[1]}').join('\n');
    case 'ordering':
      return ((q.answer as List?) ?? const [])
          .map((e) => q.options[(e as num).toInt()])
          .join(' → ');
    case 'written':
      return q.modelAnswer ?? '';
    default:
      return q.answer?.toString() ?? '';
  }
}
