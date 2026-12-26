import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

class KJoyceUnlockQuiz extends StatefulWidget {
  const KJoyceUnlockQuiz({super.key});

  @override
  State<KJoyceUnlockQuiz> createState() => _KJoyceUnlockQuizState();
}

class _KJoyceUnlockQuizState extends State<KJoyceUnlockQuiz> {
  static const _answerTimeSeconds = 8;
  late final List<_KJoyceQuestion> _questions = _randomizedQuestions();
  Timer? _timer;
  int _index = 0;
  int _score = 0;
  int _secondsLeft = _answerTimeSeconds;
  bool _finished = false;
  final Set<int> _usedHelplines = {};
  final Set<int> _eliminatedOptionIndices = {};
  String? _visibleHint;

  bool get _passed => _score == _questions.length;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        _advance(false);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _answer(int optionIndex) {
    if (_finished) return;
    _advance(optionIndex == _questions[_index].answerIndex);
  }

  void _useHelpline(int index) {
    if (_usedHelplines.contains(index) || _finished) return;
    final question = _questions[_index];
    final answer = question.options[question.answerIndex];
    setState(() {
      _usedHelplines.add(index);
      if (index == 0) {
        _visibleHint = 'First-letter clue: the answer begins with “${answer[0]}”.';
      } else if (index == 1) {
        final pattern = answer.split(RegExp(r'\s+')).map((word) => word.length).join(' · ');
        _visibleHint = 'Word-shape clue: the answer has this word-length pattern: $pattern.';
      } else {
        final wrongChoices = [
          for (var i = 0; i < question.options.length; i++)
            if (i != question.answerIndex) i,
        ]..shuffle();
        _eliminatedOptionIndices.addAll(wrongChoices.take(2));
        _visibleHint = 'Narrow it down: two incorrect choices are crossed out.';
      }
    });
  }

  void _advance(bool correct) {
    _timer?.cancel();
    final nextScore = _score + (correct ? 1 : 0);
    if (_index == _questions.length - 1) {
      setState(() {
        _score = nextScore;
        _finished = true;
      });
      return;
    }
    setState(() {
      _score = nextScore;
      _index++;
      _secondsLeft = _answerTimeSeconds;
      _visibleHint = null;
      _eliminatedOptionIndices.clear();
    });
    _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final question = _questions[_index];
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: _finished ? _buildResult(context) : _buildQuestion(theme, question),
        ),
      ),
    );
  }

  Widget _buildQuestion(ThemeData theme, _KJoyceQuestion question) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(Icons.bolt_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'KJoyce’s Bible Challenge',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            '${_index + 1}/${_questions.length}',
            style: theme.textTheme.labelLarge,
          ),
        ],
      ),
      const SizedBox(height: 5),
      Text(
        'God Mode · $_answerTimeSeconds seconds per question',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 13),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: _secondsLeft / _answerTimeSeconds,
          minHeight: 7,
          backgroundColor: theme.colorScheme.primary.withValues(alpha: .12),
        ),
      ),
      const SizedBox(height: 5),
      Text(
        '$_secondsLeft',
        textAlign: TextAlign.right,
        style: theme.textTheme.labelMedium?.copyWith(
          color: _secondsLeft == 1
              ? theme.colorScheme.error
              : theme.colorScheme.primary,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        question.prompt,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      if (_visibleHint != null) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondaryContainer.withValues(alpha: .65),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(_visibleHint!, style: theme.textTheme.bodyMedium),
        ),
      ],
      const SizedBox(height: 10),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          _helplineButton(
            theme,
            0,
            'First-letter clue',
            Icons.menu_book_rounded,
          ),
          _helplineButton(
            theme,
            1,
            'Word-shape clue',
            Icons.psychology_alt_rounded,
          ),
          _helplineButton(
            theme,
            2,
            'Narrow it down',
            Icons.filter_alt_rounded,
          ),
        ],
      ),
      const SizedBox(height: 14),
      for (var optionIndex = 0;
          optionIndex < question.options.length;
          optionIndex++) ...[
        OutlinedButton(
          onPressed: _eliminatedOptionIndices.contains(optionIndex)
              ? null
              : () => _answer(optionIndex),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            question.options[optionIndex],
            style: TextStyle(
              decoration: _eliminatedOptionIndices.contains(optionIndex)
                  ? TextDecoration.lineThrough
                  : null,
            ),
          ),
        ),
        if (optionIndex != question.options.length - 1)
          const SizedBox(height: 5),
      ],
      const SizedBox(height: 8),
      Text(
        'Score: $_score / 5 · all five must be correct',
        textAlign: TextAlign.center,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );

  Widget _helplineButton(
    ThemeData theme,
    int index,
    String label,
    IconData icon,
  ) => OutlinedButton.icon(
    onPressed: _usedHelplines.contains(index)
        ? null
        : () => _useHelpline(index),
    icon: Icon(icon, size: 16),
    label: Text(label),
    style: OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      textStyle: theme.textTheme.labelSmall,
    ),
  );

  Widget _buildResult(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          _passed ? Icons.verified_rounded : Icons.hourglass_bottom_rounded,
          size: 48,
          color: _passed ? theme.colorScheme.primary : theme.colorScheme.error,
        ),
        const SizedBox(height: 10),
        Text(
          _passed ? 'Challenge passed!' : 'Challenge not passed',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _passed
              ? 'You answered all five questions correctly. KJoyce is ready to join you.'
              : 'You got $_score out of 5. You can enter the code and take a new randomized quiz next time.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(_passed),
            child: Text(_passed ? 'Unlock KJoyce' : 'Close'),
          ),
        ),
      ],
    );
  }
}

List<_KJoyceQuestion> _randomizedQuestions() {
  final random = Random();
  final pool =
      <({
        String prompt,
        String answer,
        List<String> options,
        String contextHint,
        String recallHint,
        String eliminationHint,
      })>[
    (prompt: 'Who was the father of Bezalel, the craftsman appointed for the tabernacle?', answer: 'Uri', options: ['Uri', 'Huram', 'Oholiab', 'Aholibamah'], contextHint: 'The answer appears in the genealogy of the craftspeople in Exodus.', recallHint: 'His name is a short three-letter name.', eliminationHint: 'It is not the name of Bezalel’s grandfather.'),
    (prompt: 'What was the name of Jeremiah’s cousin who sold him the field at Anathoth?', answer: 'Hanamel', options: ['Hanamel', 'Baruch', 'Gedaliah', 'Pashhur'], contextHint: 'Look to Jeremiah’s account of buying family land during the siege.', recallHint: 'The seller was a relative from the prophet’s hometown.', eliminationHint: 'Baruch recorded the deed; he was not the seller.'),
    (prompt: 'Which Ethiopian official rescued Jeremiah from the cistern?', answer: 'Ebed-Melech', options: ['Ebed-Melech', 'Baruch', 'Nergal-Sharezer', 'Gedaliah'], contextHint: 'This rescue happens in the royal court narrative in Jeremiah 38.', recallHint: 'His name is hyphenated in many English translations.', eliminationHint: 'He was a court official, not Jeremiah’s scribe.'),
    (prompt: 'Who served as Paul’s amanuensis while writing the letter to the Romans?', answer: 'Tertius', options: ['Tertius', 'Sosthenes', 'Tychicus', 'Silas'], contextHint: 'The clue is in the brief greeting near the end of Romans.', recallHint: 'His name means “third” in Latin.', eliminationHint: 'He is not one of Paul’s better-known traveling companions.'),
    (prompt: 'From which city did Apollos come before teaching in Ephesus?', answer: 'Alexandria', options: ['Alexandria', 'Tarsus', 'Antioch', 'Caesarea'], contextHint: 'Acts 18 describes his birthplace and his arrival in Ephesus.', recallHint: 'It was a major Egyptian center of learning.', eliminationHint: 'It is not in Asia Minor.'),
    (prompt: 'Lydia, the seller of purple cloth, was originally from which city?', answer: 'Thyatira', options: ['Thyatira', 'Philippi', 'Iconium', 'Pergamum'], contextHint: 'Acts 16 gives her home city while she is in Philippi.', recallHint: 'The city was in the region of Lydia.', eliminationHint: 'She met Paul in Philippi, but that was not her hometown.'),
    (prompt: 'What was the name of the servant girl who recognized Peter’s voice at the gate?', answer: 'Rhoda', options: ['Rhoda', 'Damaris', 'Syntyche', 'Drusilla'], contextHint: 'The scene follows Peter’s escape from prison in Acts 12.', recallHint: 'She was so surprised she left him outside.', eliminationHint: 'Her name is not one of Paul’s coworkers in Philippians.'),
    (prompt: 'Which proconsul governed Achaia during Paul’s appearance before the tribunal in Corinth?', answer: 'Gallio', options: ['Gallio', 'Sergius Paulus', 'Festus', 'Felix'], contextHint: 'Read the Corinth episode in Acts 18.', recallHint: 'His brother was the philosopher Seneca.', eliminationHint: 'He was not the governor in Judea.'),
    (prompt: 'Who was the father of Othniel, Israel’s first judge named in Judges?', answer: 'Kenaz', options: ['Kenaz', 'Caleb', 'Shamgar', 'Abner'], contextHint: 'The family relationship is given in Judges 3.', recallHint: 'The name begins with K.', eliminationHint: 'Caleb was Othniel’s relative by marriage, not his father.'),
    (prompt: 'Which judge killed six hundred Philistines with an oxgoad?', answer: 'Shamgar', options: ['Shamgar', 'Ehud', 'Tola', 'Jair'], contextHint: 'This one-verse account is in Judges 3.', recallHint: 'His name is associated with a farm tool.', eliminationHint: 'Ehud is the left-handed judge in the same chapter.'),
    (prompt: 'What was the name of the high priest’s servant whose ear Peter cut off?', answer: 'Malchus', options: ['Malchus', 'Barabbas', 'Alexander', 'Annas'], contextHint: 'The name appears in John’s account of Jesus’ arrest.', recallHint: 'Peter’s action is described in all four Gospels, but John names the servant.', eliminationHint: 'Annas was a high priest, not the servant.'),
    (prompt: 'Which synagogue leader in Corinth believed in the Lord with his household?', answer: 'Crispus', options: ['Crispus', 'Sosthenes', 'Titius Justus', 'Erastus'], contextHint: 'Paul mentions this conversion while describing his ministry in Corinth.', recallHint: 'His name begins with C.', eliminationHint: 'Sosthenes is another synagogue leader mentioned later.'),
    (prompt: 'What was the name of Timothy’s grandmother, mentioned alongside Eunice?', answer: 'Lois', options: ['Lois', 'Priscilla', 'Claudia', 'Phoebe'], contextHint: 'Paul recalls Timothy’s sincere faith in 2 Timothy 1.', recallHint: 'Her name has four letters.', eliminationHint: 'Eunice was Timothy’s mother.'),
    (prompt: 'Who was the mother of Moses, Aaron, and Miriam?', answer: 'Jochebed', options: ['Jochebed', 'Zipporah', 'Miriam', 'Elisheba'], contextHint: 'The family genealogy is listed in Exodus 6.', recallHint: 'Her name begins with J.', eliminationHint: 'Zipporah was Moses’ wife.'),
    (prompt: 'Which prophetess did Josiah’s officials consult after finding the Book of the Law?', answer: 'Huldah', options: ['Huldah', 'Deborah', 'Noadiah', 'Anna'], contextHint: 'The consultation is recorded in 2 Kings 22.', recallHint: 'Her name is only five letters.', eliminationHint: 'Deborah lived during the time of the judges.'),
    (prompt: 'What was the name of Esther’s cousin who raised her?', answer: 'Mordecai', options: ['Mordecai', 'Haman', 'Hegai', 'Memucan'], contextHint: 'He became her guardian after her parents died.', recallHint: 'He later refused to bow to Haman.', eliminationHint: 'Haman was her enemy, not her guardian.'),
    (prompt: 'Who brought Paul news of the plot against him in Jerusalem?', answer: 'His sister’s son', options: ['His sister’s son', 'Tertius', 'Tychicus', 'Agabus'], contextHint: 'The account is in Acts 23.', recallHint: 'The young informant was Paul’s close family member.', eliminationHint: 'Agabus was a prophet, not the person who exposed this plot.'),
    (prompt: 'At which city did Eutychus fall from a third-story window during Paul’s teaching?', answer: 'Troas', options: ['Troas', 'Miletus', 'Ephesus', 'Philippi'], contextHint: 'The incident happened during Paul’s final travels through Macedonia and Asia.', recallHint: 'Paul later sailed from this port after the incident.', eliminationHint: 'It was not the city where Lydia was baptized.'),
    (prompt: 'What was the name of the magician also called Elymas who opposed Paul in Cyprus?', answer: 'Bar-Jesus', options: ['Bar-Jesus', 'Simon Magus', 'Alexander', 'Hymenaeus'], contextHint: 'Read the encounter with Sergius Paulus in Acts 13.', recallHint: 'The name has a “son of” form.', eliminationHint: 'Simon Magus appears in a different episode in Acts.'),
    (prompt: 'Who was the proconsul of Cyprus converted after hearing Paul and Barnabas?', answer: 'Sergius Paulus', options: ['Sergius Paulus', 'Gallio', 'Felix', 'Festus'], contextHint: 'He summoned Barnabas and Saul in Acts 13.', recallHint: 'His second name is also a common Roman family name.', eliminationHint: 'Gallio governed Achaia, not Cyprus.'),
    (prompt: 'Which member of the seven in Acts 6 was a proselyte from Antioch?', answer: 'Nicolas', options: ['Nicolas', 'Parmenas', 'Prochorus', 'Nicanor'], contextHint: 'Acts 6 lists the seven chosen to serve.', recallHint: 'His name is spelled with an “s” at the end in many translations.', eliminationHint: 'Parmenas is another of the seven, but the text gives no origin for him.'),
    (prompt: 'Which prophet predicted a famine during the reign of Claudius?', answer: 'Agabus', options: ['Agabus', 'Silas', 'Manaen', 'Lucius'], contextHint: 'The prediction is reported in Acts 11.', recallHint: 'He later foretold Paul’s arrest using Paul’s belt.', eliminationHint: 'Silas traveled with Paul but was not the prophet in this account.'),
    (prompt: 'Which of the seven in Acts 6 later became known as Philip the evangelist?', answer: 'Philip', options: ['Philip', 'Stephen', 'Timothy', 'Titus'], contextHint: 'He preached in Samaria and met an Ethiopian official.', recallHint: 'The same name belongs to one of the Twelve, but this is another man.', eliminationHint: 'Stephen was also one of the seven, but he was martyred first.'),
    (prompt: 'What was the name of the priest whose wife Elizabeth gave birth to John the Baptist?', answer: 'Zechariah', options: ['Zechariah', 'Simeon', 'Cleopas', 'Zacharias son of Baruch'], contextHint: 'Luke 1 tells this story in the temple.', recallHint: 'He was temporarily unable to speak.', eliminationHint: 'Simeon met the infant Jesus in the temple.'),
    (prompt: 'Who was the father of Baruch, Jeremiah’s scribe?', answer: 'Neriah', options: ['Neriah', 'Shaphan', 'Gemariah', 'Ahikam'], contextHint: 'Baruch’s family name appears when he is introduced in Jeremiah 32.', recallHint: 'His name ends with “-iah”.', eliminationHint: 'Shaphan was a royal scribe in Josiah’s time.'),
    (prompt: 'Which king of Judah died after being wounded by archers at Megiddo?', answer: 'Josiah', options: ['Josiah', 'Amaziah', 'Ahaziah', 'Jehoiakim'], contextHint: 'The account is in 2 Chronicles 35.', recallHint: 'He was known for a major reform after the Book of the Law was found.', eliminationHint: 'He died at Megiddo, not in a palace assassination.'),
    (prompt: 'What was the name of the man who carried Jesus’ cross according to Mark?', answer: 'Simon of Cyrene', options: ['Simon of Cyrene', 'Joseph of Arimathea', 'Simon Peter', 'Cleopas'], contextHint: 'Mark identifies him as the father of Alexander and Rufus.', recallHint: 'He was compelled by Roman soldiers while coming in from the country.', eliminationHint: 'Simon Peter was not the man named in this scene.'),
    (prompt: 'Which woman hid the Israelite spies in Jericho?', answer: 'Rahab', options: ['Rahab', 'Jael', 'Deborah', 'Achsa'], contextHint: 'The story begins in Joshua 2.', recallHint: 'Her household was spared when Jericho fell.', eliminationHint: 'Jael appears in the story of Sisera.'),
    (prompt: 'Who was the father of Heman, the singer listed among David’s worship leaders?', answer: 'Joel', options: ['Joel', 'Asaph', 'Jeduthun', 'Korah'], contextHint: 'His genealogy is included in 1 Chronicles 6.', recallHint: 'His father shares a name with a minor prophet.', eliminationHint: 'Asaph and Jeduthun were fellow musical leaders.'),
    (prompt: 'What was the name of the brother of Quartus mentioned in Romans 16?', answer: 'He is not identified', options: ['He is not identified', 'Tertius', 'Erastus', 'Sosipater'], contextHint: 'Read the final greetings in Romans 16:23 carefully.', recallHint: 'The verse calls Quartus “the brother” without naming a sibling.', eliminationHint: 'Do not infer a family member from the nearby greetings.'),
    (prompt: 'Which disciple was known as “the Zealot” in Luke’s list of the Twelve?', answer: 'Simon', options: ['Simon', 'Judas son of James', 'James son of Alphaeus', 'Bartholomew'], contextHint: 'The title appears in Luke 6:15.', recallHint: 'He shares his first name with Peter.', eliminationHint: 'The text does not call Judas or James the Zealot.'),
    (prompt: 'Which king was struck down by an angel and eaten by worms in Acts 12?', answer: 'Herod Agrippa I', options: ['Herod Agrippa I', 'Herod Antipas', 'Herod the Great', 'Herod Archelaus'], contextHint: 'This happens after Peter’s escape from prison.', recallHint: 'He was the grandson of Herod the Great.', eliminationHint: 'Herod Antipas appears in the Gospel trial narratives.'),
  ]..shuffle(random);

  return pool.take(5).map((item) {
    final options = [...item.options]..shuffle(random);
    final hints = [
      item.contextHint,
      item.recallHint,
      item.eliminationHint,
    ];
    hints.shuffle(random);
    return _KJoyceQuestion(
      prompt: item.prompt,
      options: options,
      answerIndex: options.indexOf(item.answer),
      contextHint: hints[0],
      recallHint: hints[1],
      eliminationHint: hints[2],
    );
  }).toList();
}

class _KJoyceQuestion {
  const _KJoyceQuestion({
    required this.prompt,
    required this.options,
    required this.answerIndex,
    required this.contextHint,
    required this.recallHint,
    required this.eliminationHint,
  });

  final String prompt;
  final List<String> options;
  final int answerIndex;
  final String contextHint;
  final String recallHint;
  final String eliminationHint;
}
