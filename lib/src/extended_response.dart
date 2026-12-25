/// GED RLA Extended Response practice (Smith 2026-12-25 uploads).
///
/// COPYRIGHT: Smith supplied ER collections; only their general
/// structure was inspected (paired opposing passages + 45-minute
/// argument analysis). No passage, prompt or model essay is copied —
/// every set below is own-written for Mm Exam.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'design.dart';
import 'store.dart';

const erFreeLimit = 2;
const erMinutes = 45;

class ErSet {
  final String id, title, topicMm, aTitle, aBody, bTitle, bBody, thesis;
  final List<String> outline;
  const ErSet(this.id, this.title, this.topicMm, this.aTitle, this.aBody,
      this.bTitle, this.bBody, this.thesis, this.outline);
}

const erPrompt =
    'In your response, analyse both passages and determine which position '
    'is better supported. Use relevant and specific evidence from both '
    'passages to support your response.';

ErSet _s(String id, String title, String mm, String at, String ab, String bt,
        String bb, String thesis, List<String> outline) =>
    ErSet(id, title, mm, at, ab, bt, bb, thesis, outline);

final erSets = <ErSet>[
  _s('er-robots', 'Robots in the Workplace', 'အလုပ်ခွင်တွင် စက်ရုပ်များ',
      'Passage A — Machines Free People',
      'Robots now lift, sort and assemble with a consistency no tired worker can match. In warehouses that adopted them, injuries from heavy lifting fell sharply, and staff moved to checking quality and solving problems — work that uses judgement rather than muscle. History suggests each wave of automation creates new roles around the machines: maintaining, programming and supervising them. The danger is not the robot; it is failing to train people for the jobs robots create.',
      'Passage B — Speed Has a Cost',
      'A robot never sleeps, never asks for a raise and never joins a union, which is exactly why companies love them. When a factory replaces fifty packers with five technicians, forty-five families lose income so shareholders can gain a little. Retraining promises sound kind, but a fifty-year-old packer rarely becomes a programmer. Efficiency measured only in profit ignores the towns left with empty shops and broken routines.',
      'Passage A is better supported because it cites concrete safety gains and a historical pattern of new roles, while Passage B relies mainly on a worst-case picture.',
      ['Intro: state which side is stronger and why', 'Body 1: A\'s evidence — injuries, new roles', 'Body 2: B\'s concern — job loss, retraining doubt; weigh its support', 'Conclusion: judgement restated with the strongest evidence']),
  _s('er-remote', 'Working from Home', 'အိမ်မှ အလုပ်လုပ်ခြင်း',
      'Passage A — The Office Is Optional',
      'A laptop and a connection now carry most office work anywhere. Commuters reclaim an hour a day, companies rent smaller offices, and parents can be present for their children. Studies of remote teams repeatedly find output holds steady or rises when people control their own schedules. Judging workers by results instead of chair time is simply fairer.',
      'Passage B — Presence Builds Teams',
      'Work is more than tasks. New staff learn by overhearing, ideas spark at the coffee machine, and trust grows face to face. Remote workers report loneliness and slower promotion because managers reward people they see. A company of isolated screens may finish today\'s tasks while quietly losing tomorrow\'s culture.',
      'Passage B is better supported because it explains mechanisms — mentoring, visibility, trust — that output statistics alone do not capture.',
      ['Intro: verdict + reason', 'Body 1: A\'s evidence — time, cost, output', 'Body 2: B\'s mechanisms — learning, promotion, culture', 'Conclusion: which evidence answers the real question']),
  _s('er-uniforms', 'School Uniforms', 'ကျောင်းဝတ်စုံ',
      'Passage A — Equal Start Each Morning',
      'A uniform removes the daily fashion contest. Rich and poor students look alike, mornings get simpler, and teachers spot outsiders instantly. Schools that adopted uniforms often report calmer corridors because clothing stops being a status weapon. Learning, not labels, becomes the point of the day.',
      'Passage B — Clothes Are Expression',
      'Teenagers are forming identities, and dress is one safe way to explore them. Uniforms cost families money, fit growing bodies poorly and teach obedience rather than judgement. Discipline comes from good teaching and fair rules, not identical shirts. A school confident in its culture does not fear a coloured jacket.',
      'Passage A is better supported because it gives specific, observable effects, whereas Passage B argues mostly from principle.',
      ['Intro: verdict', 'Body 1: A — equality, safety, calm', 'Body 2: B — identity, cost, discipline claim', 'Conclusion: evidence vs principle']),
  _s('er-plastic', 'Banning Single-Use Plastic', 'တစ်ခါသုံး ပလတ်စတစ် ပိတ်ပင်ခြင်း',
      'Passage A — Small Bags, Huge Harm',
      'A plastic bag is used for minutes and lasts for centuries. Rivers carry them to the sea, where turtles mistake them for food. Cities that banned thin bags saw litter drop within a year, and shoppers adapted quickly with cloth bags. When a cheap habit causes lasting damage, a clear rule is the fastest teacher.',
      'Passage B — Bans Hit the Poor',
      'For a market seller, a free plastic bag is packaging, rain cover and rubbish bag in one. Bans raise costs for the smallest shops while big brands switch to paper and pass the price on. Better waste collection and recycling would solve the litter without punishing people who can least afford alternatives.',
      'Passage A is better supported because it connects the harm, the timescale and measured results of bans, while B offers an alternative without showing it works.',
      ['Intro: verdict', 'Body 1: A — harm + ban results', 'Body 2: B — cost to poor + recycling claim', 'Conclusion: which side proves its solution']),
  _s('er-ai-homework', 'AI Help with Homework', 'အိမ်စာအတွက် AI အကူအညီ',
      'Passage A — A Tutor in Every Pocket',
      'A student stuck at midnight can now ask an AI to explain fractions step by step, in her own language, without embarrassment. Used as a tutor, the tool gives hints, examples and instant feedback that busy teachers cannot give thirty students at once. Banning it only protects the advantage of families who already afford private tutoring.',
      'Passage B — Answers Without Learning',
      'Homework exists to build struggle and memory. When a machine writes the essay, the student practises copying, not thinking, and arrives at the exam unable to perform alone. AI answers also contain confident errors that beginners cannot detect. A tool that removes effort removes the learning itself.',
      'Passage B is better supported because it identifies what homework is for and shows how instant answers defeat that purpose.',
      ['Intro: verdict', 'Body 1: A — access, feedback, fairness', 'Body 2: B — effort, exam readiness, errors', 'Conclusion: tutor use vs answer use']),
  _s('er-fourday', 'The Four-Day Week', 'တစ်ပတ် လေးရက် အလုပ်လုပ်ခြင်း',
      'Passage A — Rest Makes People Productive',
      'Trials of four-day weeks keep finding the same pattern: meetings shrink, focus sharpens and sick days fall. People return on Monday actually rested, and companies keep staff they would otherwise lose to burnout. We already accept the weekend; extending it is the next honest step.',
      'Passage B — Someone Still Pays',
      'Hospitals, buses and shops cannot simply close on Fridays. A four-day week for office staff means longer shifts or more hires elsewhere, raising prices for everyone. Trials also involve volunteers eager to prove the idea, so results flatter it. Rest is good; pretending it is free is not.',
      'Passage B is better supported because it tests the idea against services that cannot stop and questions the trial evidence itself.',
      ['Intro: verdict', 'Body 1: A — trial results', 'Body 2: B — essential services, volunteer bias', 'Conclusion: where the claim holds and where it breaks']),
  _s('er-space', 'Space Tourism', 'အာကာသ ခရီးသွားလုပ်ငန်း',
      'Passage A — Wonder Opens Wallets for Science',
      'Every space tourist ticket helps pay for rockets that also launch weather satellites and research. Early aviation was a rich person\'s toy too, yet it grew into transport for everyone. Seeing Earth from above changes people; astronauts return as environmental advocates. Wonder is a renewable resource.',
      'Passage B — A Joyride Above a Burning Planet',
      'A single tourist flight emits more carbon than many families produce in years, all for minutes of floating and photographs. The same money could fund clean water or classrooms. Calling it progress because the passengers feel inspired is marketing, not evidence.',
      'Passage B is better supported because it quantifies the cost and demands proof for the claimed benefits.',
      ['Intro: verdict', 'Body 1: A — funding, aviation analogy, inspiration', 'Body 2: B — emissions, opportunity cost', 'Conclusion: analogy vs measurement']),
  _s('er-social-age', 'Minimum Age for Social Media', 'လူမှုကွန်ရက် အသက်ကန့်သတ်',
      'Passage A — Protect Developing Minds',
      'Platforms are engineered to capture attention, and young teenagers are the easiest to capture. Anxiety, lost sleep and bullying follow heavy use. We set age limits for driving and drinking because judgement develops slowly; a clear minimum age for social media applies the same common sense.',
      'Passage B — Bans Drive It Underground',
      'Teenagers already lie about their age, and a ban teaches them to hide accounts from parents instead of asking for help. Social media is also where isolated young people find friends and support. Teaching digital judgement and forcing safer design protects children better than a rule nobody can enforce.',
      'Passage B is better supported because it addresses enforcement and offers workable alternatives rather than assuming a ban works.',
      ['Intro: verdict', 'Body 1: A — attention design, harms, age-limit analogy', 'Body 2: B — evasion, support, alternatives', 'Conclusion: intention vs enforceability']),
  _s('er-transport', 'Free Public Transport', 'အခမဲ့ အများပြည်သူ သယ်ယူပို့ဆောင်ရေး',
      'Passage A — Buses Should Be Like Libraries',
      'Roads, streetlights and libraries are free because everyone benefits. Free buses would cut traffic, clean the air and let poor workers reach jobs across the city. Fare collection itself costs money and slows boarding. A city that moves together grows together.',
      'Passage B — Free Means Underfunded',
      'Buses need drivers, fuel and repairs. Removing fares removes the income that pays for frequent, clean service, so quality falls and riders return to cars. Targeted discounts for students and low-income riders help those who need it without bankrupting the system.',
      'Passage A is better supported because it counts system-wide benefits and collection costs that a fare-only view misses.',
      ['Intro: verdict', 'Body 1: A — public-good analogy, traffic, access', 'Body 2: B — funding, quality, targeted discounts', 'Conclusion: which accounting is more complete']),
  _s('er-zoos', 'Should Zoos Exist?', 'တိရစ္ဆာန်ရုံများ ရှိသင့်သလား',
      'Passage A — Arks for Vanishing Species',
      'Some species survive today only because zoos bred them when their forests vanished. Modern zoos fund field research, treat injured wildlife and teach city children that animals are real, not cartoons. Closing them would punish the very institutions keeping rare species alive.',
      'Passage B — Cages Are Not Conservation',
      'Most zoo animals are common species kept for ticket sales, pacing enclosures a fraction of their natural range. Money spent on concrete habitats could protect wild land where whole ecosystems survive. A child can learn respect for animals from a documentary without watching a bored tiger behind glass.',
      'Passage B is better supported because it separates the few breeding successes from the everyday reality of most zoo animals.',
      ['Intro: verdict', 'Body 1: A — breeding, research, education', 'Body 2: B — typical animals, land protection', 'Conclusion: exception vs rule']),
  _s('er-games', 'Video Games and Learning', 'ဗီဒီယိုဂိမ်းနှင့် သင်ယူမှု',
      'Passage A — Play Is Practice',
      'Games teach systems thinking: manage resources, read maps, cooperate under pressure and learn from failure without real-world cost. Players persist through hard levels longer than they persist with worksheets. The problem is not games; it is adults refusing to use a powerful teaching tool.',
      'Passage B — Designed to Hook, Not Teach',
      'Commercial games are engineered to maximise hours, not understanding. Rewards, streaks and loot boxes train compulsion, and hours in a game are hours not reading, sleeping or moving. Calling entertainment education because it feels engaging confuses attention with learning.',
      'Passage A is better supported when it names specific skills, but a strong response must answer B\'s design-for-addiction evidence.',
      ['Intro: verdict', 'Body 1: A — skills and persistence', 'Body 2: B — hook design, displaced time', 'Conclusion: which games, used how']),
  _s('er-service', 'Community Service for Graduation', 'ဘွဲ့အတွက် ရပ်ရွာဝန်ဆောင်မှု',
      'Passage A — Citizens Are Made by Doing',
      'Requiring service hours connects students to neighbours they would never meet: tutoring younger children, cleaning rivers, visiting the elderly. Graduates leave knowing their town and their own usefulness. A diploma should certify character as well as knowledge.',
      'Passage B — Forced Kindness Is Not Kindness',
      'Students with jobs or caring duties have no spare hours, so the requirement punishes the poorest. Schools end up counting signatures instead of impact, and charities receive reluctant helpers. Volunteering inspires when chosen; compelled, it teaches box-ticking.',
      'Passage B is better supported because it shows unequal burden and weak measurement, which A\'s ideals do not answer.',
      ['Intro: verdict', 'Body 1: A — connection, character', 'Body 2: B — burden, box-ticking', 'Conclusion: goal vs implementation']),
];

int erWordCount(String text) =>
    text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;

/// Entry card for the GED RLA subject screen.
class ErEntryCard extends StatelessWidget {
  final AppState state;
  final VoidCallback onLocked;
  const ErEntryCard({super.key, required this.state, required this.onLocked});
  @override
  Widget build(BuildContext context) {
    final s = state.s;
    return Card(
      child: ListTile(
        leading: Medallion(
            icon: Icons.edit_note_rounded,
            color: subjectColor('ged-rla'),
            size: 46),
        title: Text(s.erTitle),
        subtitle: Text('${s.erDesc}\n${s.erHonestNote}'),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => ErListScreen(state: state, onLocked: onLocked)),
        ),
      ),
    );
  }
}

class ErListScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onLocked;
  const ErListScreen({super.key, required this.state, required this.onLocked});
  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final unlocked = state.unlocked('ged');
    return Scaffold(
      appBar: AppBar(title: Text(s.erTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(s.erGuide),
              const SizedBox(height: 8),
              Text(s.erHonestNote,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              for (var i = 0; i < erSets.length; i++)
                Card(
                  child: ListTile(
                    leading: Medallion(
                      icon: i < erFreeLimit || unlocked
                          ? Icons.article_rounded
                          : Icons.lock_rounded,
                      color: subjectColor('ged-rla'),
                      size: 46,
                    ),
                    title: Text(erSets[i].title),
                    subtitle: Text(
                        '${state.langMm ? erSets[i].topicMm : erSets[i].title} · $erMinutes ${s.minutes}'
                        '${i >= erFreeLimit && !unlocked ? '\n${s.locked}' : ''}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      if (i >= erFreeLimit && !unlocked) {
                        onLocked();
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  ErWritingScreen(state: state, set: erSets[i])),
                        );
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ErWritingScreen extends StatefulWidget {
  final AppState state;
  final ErSet set;
  const ErWritingScreen({super.key, required this.state, required this.set});
  @override
  State<ErWritingScreen> createState() => _ErWritingScreenState();
}

class _ErWritingScreenState extends State<ErWritingScreen> {
  final _controller = TextEditingController();
  Timer? _timer;
  int _secondsLeft = erMinutes * 60;
  bool _running = false, _submitted = false, _showModel = false;
  final _rubric = List<bool>.filled(9, false);

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    setState(() => _running = !_running);
    _timer?.cancel();
    if (_running) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_secondsLeft <= 0) {
          _timer?.cancel();
          setState(() {
            _running = false;
            _submitted = true;
          });
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
  }

  String get _clock =>
      '${(_secondsLeft ~/ 60).toString().padLeft(2, '0')}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final set = widget.set;
    final words = erWordCount(_controller.text);
    final traits = <(String, List<String>)>[
      (s.erTrait1, s.erTrait1Items),
      (s.erTrait2, s.erTrait2Items),
      (s.erTrait3, s.erTrait3Items),
    ];
    var idx = 0;
    return Scaffold(
      appBar: AppBar(title: Text(set.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                const Icon(Icons.timer_rounded),
                const SizedBox(width: 8),
                Text(_clock,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(width: 12),
                FilledButton.tonal(
                  onPressed: _submitted ? null : _toggleTimer,
                  child: Text(_running ? s.erPause : s.erStartTimer),
                ),
                const Spacer(),
                Text('$words ${s.erWords}'),
              ]),
              const SizedBox(height: 8),
              Text(s.erGuide),
              const SizedBox(height: 16),
              _passage(context, set.aTitle, set.aBody),
              _passage(context, set.bTitle, set.bBody),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(erPrompt,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('er-writing'),
                controller: _controller,
                enabled: !_submitted,
                minLines: 10,
                maxLines: 20,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: s.erWriteHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (!_submitted)
                FilledButton(
                  onPressed: () => setState(() {
                    _submitted = true;
                    _running = false;
                    _timer?.cancel();
                  }),
                  child: Text(s.submit),
                ),
              if (_submitted) ...[
                Text(s.writtenSelfMark),
                const SizedBox(height: 12),
                SectionHeader(title: s.erRubric),
                for (final (trait, items) in traits) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Text(trait,
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  for (final item in items)
                    Builder(builder: (context) {
                      final i = idx++;
                      return CheckboxListTile(
                        key: ValueKey('er-rubric-$i'),
                        value: _rubric[i],
                        onChanged: (v) =>
                            setState(() => _rubric[i] = v ?? false),
                        title: Text(item),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                      );
                    }),
                ],
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => setState(() => _showModel = !_showModel),
                  child: Text(s.erModelOutline),
                ),
                if (_showModel)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${s.erSampleThesis}: ${set.thesis}'),
                          const SizedBox(height: 8),
                          for (final line in set.outline) Text('• $line'),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _passage(BuildContext context, String title, String body) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(body),
            ],
          ),
        ),
      );
}
