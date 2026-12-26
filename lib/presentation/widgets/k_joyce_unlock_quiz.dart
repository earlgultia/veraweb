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
      const SizedBox(height: 14),
      for (var optionIndex = 0;
          optionIndex < question.options.length;
          optionIndex++) ...[
        OutlinedButton(
          onPressed: () => _answer(optionIndex),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(question.options[optionIndex]),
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
  final pool = <({String prompt, String answer, List<String> options})>[
    (prompt: 'Who was the father of Bezalel, the craftsman appointed for the tabernacle?', answer: 'Uri', options: ['Uri', 'Huram', 'Oholiab', 'Aholibamah']),
    (prompt: 'What was the name of Jeremiah’s cousin who sold him the field at Anathoth?', answer: 'Hanamel', options: ['Hanamel', 'Baruch', 'Gedaliah', 'Pashhur']),
    (prompt: 'Which Ethiopian official rescued Jeremiah from the cistern?', answer: 'Ebed-Melech', options: ['Ebed-Melech', 'Baruch', 'Nergal-Sharezer', 'Gedaliah']),
    (prompt: 'Who served as Paul’s amanuensis while writing the letter to the Romans?', answer: 'Tertius', options: ['Tertius', 'Sosthenes', 'Tychicus', 'Silas']),
    (prompt: 'From which city did Apollos come before teaching in Ephesus?', answer: 'Alexandria', options: ['Alexandria', 'Tarsus', 'Antioch', 'Caesarea']),
    (prompt: 'Lydia, the seller of purple cloth, was originally from which city?', answer: 'Thyatira', options: ['Thyatira', 'Philippi', 'Iconium', 'Pergamum']),
    (prompt: 'What was the name of the servant girl who recognized Peter’s voice at the gate?', answer: 'Rhoda', options: ['Rhoda', 'Damaris', 'Syntyche', 'Drusilla']),
    (prompt: 'Which proconsul governed Achaia during Paul’s appearance before the tribunal in Corinth?', answer: 'Gallio', options: ['Gallio', 'Sergius Paulus', 'Festus', 'Felix']),
    (prompt: 'Who was the father of Othniel, Israel’s first judge named in Judges?', answer: 'Kenaz', options: ['Kenaz', 'Caleb', 'Shamgar', 'Abner']),
    (prompt: 'Which judge killed six hundred Philistines with an oxgoad?', answer: 'Shamgar', options: ['Shamgar', 'Ehud', 'Tola', 'Jair']),
    (prompt: 'What was the name of the high priest’s servant whose ear Peter cut off?', answer: 'Malchus', options: ['Malchus', 'Barabbas', 'Alexander', 'Annas']),
    (prompt: 'Which synagogue leader in Corinth believed in the Lord with his household?', answer: 'Crispus', options: ['Crispus', 'Sosthenes', 'Titius Justus', 'Erastus']),
    (prompt: 'What was the name of Timothy’s grandmother, mentioned alongside Eunice?', answer: 'Lois', options: ['Lois', 'Priscilla', 'Claudia', 'Phoebe']),
    (prompt: 'Who was the mother of Moses, Aaron, and Miriam?', answer: 'Jochebed', options: ['Jochebed', 'Zipporah', 'Miriam', 'Elisheba']),
    (prompt: 'Which prophetess did Josiah’s officials consult after finding the Book of the Law?', answer: 'Huldah', options: ['Huldah', 'Deborah', 'Noadiah', 'Anna']),
    (prompt: 'What was the name of Esther’s cousin who raised her?', answer: 'Mordecai', options: ['Mordecai', 'Haman', 'Hegai', 'Memucan']),
    (prompt: 'Who brought Paul news of the plot against him in Jerusalem?', answer: 'His sister’s son', options: ['His sister’s son', 'Tertius', 'Tychicus', 'Agabus']),
    (prompt: 'At which city did Eutychus fall from a third-story window during Paul’s teaching?', answer: 'Troas', options: ['Troas', 'Miletus', 'Ephesus', 'Philippi']),
    (prompt: 'What was the name of the magician also called Elymas who opposed Paul in Cyprus?', answer: 'Bar-Jesus', options: ['Bar-Jesus', 'Simon Magus', 'Alexander', 'Hymenaeus']),
    (prompt: 'Who was the proconsul of Cyprus converted after hearing Paul and Barnabas?', answer: 'Sergius Paulus', options: ['Sergius Paulus', 'Gallio', 'Felix', 'Festus']),
    (prompt: 'Which member of the seven in Acts 6 was a proselyte from Antioch?', answer: 'Nicolas', options: ['Nicolas', 'Parmenas', 'Prochorus', 'Nicanor']),
    (prompt: 'Which prophet predicted a famine during the reign of Claudius?', answer: 'Agabus', options: ['Agabus', 'Silas', 'Manaen', 'Lucius']),
    (prompt: 'Which of the seven in Acts 6 later became known as Philip the evangelist?', answer: 'Philip', options: ['Philip', 'Stephen', 'Timothy', 'Titus']),
    (prompt: 'What was the name of the priest whose wife Elizabeth gave birth to John the Baptist?', answer: 'Zechariah', options: ['Zechariah', 'Simeon', 'Cleopas', 'Zacharias son of Baruch']),
    (prompt: 'Who was the father of Baruch, Jeremiah’s scribe?', answer: 'Neriah', options: ['Neriah', 'Shaphan', 'Gemariah', 'Ahikam']),
    (prompt: 'Which king of Judah died after being wounded by archers at Megiddo?', answer: 'Josiah', options: ['Josiah', 'Amaziah', 'Ahaziah', 'Jehoiakim']),
    (prompt: 'What was the name of the man who carried Jesus’ cross according to Mark?', answer: 'Simon of Cyrene', options: ['Simon of Cyrene', 'Joseph of Arimathea', 'Simon Peter', 'Cleopas']),
    (prompt: 'Which woman hid the Israelite spies in Jericho?', answer: 'Rahab', options: ['Rahab', 'Jael', 'Deborah', 'Achsa']),
    (prompt: 'Who was the father of Heman, the singer listed among David’s worship leaders?', answer: 'Joel', options: ['Joel', 'Asaph', 'Jeduthun', 'Korah']),
    (prompt: 'What was the name of the brother of Quartus mentioned in Romans 16?', answer: 'He is not identified', options: ['He is not identified', 'Tertius', 'Erastus', 'Sosipater']),
    (prompt: 'Which disciple was known as “the Zealot” in Luke’s list of the Twelve?', answer: 'Simon', options: ['Simon', 'Judas son of James', 'James son of Alphaeus', 'Bartholomew']),
    (prompt: 'Which king was struck down by an angel and eaten by worms in Acts 12?', answer: 'Herod Agrippa I', options: ['Herod Agrippa I', 'Herod Antipas', 'Herod the Great', 'Herod Archelaus']),
  ]..shuffle(random);

  return pool.take(5).map((item) {
    final options = [...item.options]..shuffle(random);
    return _KJoyceQuestion(
      prompt: item.prompt,
      options: options,
      answerIndex: options.indexOf(item.answer),
    );
  }).toList();
}

class _KJoyceQuestion {
  const _KJoyceQuestion({
    required this.prompt,
    required this.options,
    required this.answerIndex,
  });

  final String prompt;
  final List<String> options;
  final int answerIndex;
}
