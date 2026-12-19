class DailyVerseStudy {
  const DailyVerseStudy({
    required this.reflection,
    required this.reflectionQuestions,
    required this.learning,
    required this.prayer,
  });

  final String reflection;
  final List<String> reflectionQuestions;
  final String learning;
  final String prayer;
}

class _StudyTheme {
  const _StudyTheme({
    required this.matches,
    required this.focus,
    required this.learning,
    required this.questions,
    required this.prayer,
  });

  final RegExp matches;
  final String focus;
  final String learning;
  final List<String> questions;
  final String prayer;
}

final _studyThemes = <_StudyTheme>[
  _StudyTheme(
    matches: RegExp(r'\b(peace|anxious|anxiety|worry|troubled|fear)\b'),
    focus: 'the verse speaks to fear, worry, or peace',
    learning:
        'Notice what the verse says in response to fear or unrest. Its wording gives the direction; read the surrounding lines to see the reason and the kind of peace or courage being described.',
    questions: [
      'What does the verse name as the source of fear or peace?',
      'What response does its context invite from you today?',
    ],
    prayer:
        'Meet me in the places where I feel unsettled. Help me receive the comfort or direction this verse offers, and show me one faithful step I can take today. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(love|beloved|neighbor|one another)\b'),
    focus: 'the verse centers on love and how it is lived',
    learning:
        'Pay attention to who is called to love and what that love looks like in this passage. The surrounding verses help show whether the emphasis is on God’s love, love for others, or both.',
    questions: [
      'Who is included in the call to love in this passage?',
      'What concrete action would express that love today?',
    ],
    prayer:
        'Teach me to receive love with gratitude and to give it with patience and honesty. Bring to mind one person I can treat with care today. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(forgive|forgiveness|mercy|merciful|grace)\b'),
    focus: 'the verse points toward mercy, forgiveness, or grace',
    learning:
        'Look at who gives or receives mercy in the verse, and why. The passage can distinguish God’s gift from the response people are asked to offer one another.',
    questions: [
      'Where do you see mercy given or needed in the text?',
      'What would a gracious response look like without ignoring what is true?',
    ],
    prayer:
        'Thank You for the mercy shown in Your Word. Give me humility to receive grace, wisdom about where repair is needed, and strength to treat others mercifully. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(pray|prayer|ask|petition|supplication)\b'),
    focus: 'the verse teaches or models prayer',
    learning:
        'Notice what the verse says people bring to God and how they are told to approach Him. Its context may reveal the need, promise, or community behind the prayer.',
    questions: [
      'What does this verse encourage someone to bring to God?',
      'What attitude or promise accompanies that invitation?',
    ],
    prayer:
        'Help me come to You honestly and attentively. Shape my requests by the truth of this passage, and teach me to listen as well as speak. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(wisdom|wise|understanding|discern)\b'),
    focus: 'the verse highlights wisdom or understanding',
    learning:
        'Identify what the passage calls wise and where that wisdom comes from. Read its context to distinguish biblical wisdom from simply getting the outcome we prefer.',
    questions: [
      'What source or practice is connected with wisdom here?',
      'Where do you need to apply that wisdom in a specific decision?',
    ],
    prayer:
        'Give me wisdom to understand this passage in context and to make a thoughtful choice. Keep me teachable and help my decisions serve what is good. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(trust|trusted|trusts|rely|faithful)\b'),
    focus: 'the verse calls attention to trust and faithfulness',
    learning:
        'Observe who is trusted, what the verse asks the reader to trust, and whether it also names an action or limit. The surrounding passage clarifies the grounds for that trust.',
    questions: [
      'What reason for trust does the verse actually give?',
      'What is one response that follows from that trust?',
    ],
    prayer:
        'Help me see the reason for trust in this passage. When I cannot see the whole way forward, guide me in the next faithful step and keep me honest about what I do not know. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(faith|believe|believes|believed)\b'),
    focus: 'the verse speaks about faith or belief',
    learning:
        'Notice what is believed and how the verse connects belief with the situation around it. Keep the verse’s claim distinct from assumptions that the passage does not make.',
    questions: [
      'What does the verse ask its first hearers to believe?',
      'How does the surrounding passage explain or demonstrate that faith?',
    ],
    prayer:
        'Strengthen my faith with a careful understanding of this passage. Help me bring my questions honestly and respond to what the text truly says. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(hope|wait|waiting|future|promise)\b'),
    focus: 'the verse points toward hope, waiting, or promise',
    learning:
        'Ask what the verse places hope in and whether it describes timing, endurance, or a promised outcome. Read the surrounding passage before treating it as a guarantee beyond its context.',
    questions: [
      'What is the hope grounded in according to this passage?',
      'What does faithful waiting or action look like here?',
    ],
    prayer:
        'Anchor my hope in what this passage says. Give me patience while I wait and help me take the good step that is available today. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(serve|service|servant|work|labor|neighbor)\b'),
    focus: 'the verse connects faith with service or work',
    learning:
        'Look at who serves, whom they serve, and what motive or manner the text describes. This helps turn the verse into a practical response without losing its original setting.',
    questions: [
      'Who is served and what does the verse say about the manner of service?',
      'What useful act can you do faithfully today?',
    ],
    prayer:
        'Show me how to serve with humility and care. Help me do today’s work faithfully and notice someone who could use practical kindness. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(word|scripture|law|command|teach|meditate)\b'),
    focus: 'the verse draws attention to God’s Word or instruction',
    learning:
        'Notice what the passage says the Word or instruction does, and what response it asks of its hearers. Read the larger section to understand the specific command or teaching in view.',
    questions: [
      'What instruction or truth is emphasized in this verse?',
      'How does the passage show that it should be understood or practiced?',
    ],
    prayer:
        'Give me attention to hear Your Word clearly. Help me understand its context, remember what is true, and practice its instruction with care. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(courage|strong|strength|bold|afraid)\b'),
    focus: 'the verse addresses courage or strength',
    learning:
        'Find what the passage says is the reason for courage and who is being addressed. This keeps encouragement connected to the verse rather than turning it into a promise the text does not make.',
    questions: [
      'What reason or help for courage does the verse name?',
      'Where could that encouragement shape your next action?',
    ],
    prayer:
        'Give me courage grounded in the truth of this passage. Help me face today with humility, seek support when needed, and take the next right step. Amen.',
  ),
  _StudyTheme(
    matches: RegExp(r'\b(thank|thanks|thanksgiving|rejoice|praise)\b'),
    focus: 'the verse invites gratitude, joy, or praise',
    learning:
        'Notice what the passage gives thanks for or why it calls for joy. Its setting can show whether this gratitude is rooted in a particular gift, God’s character, or a shared act of worship.',
    questions: [
      'What reason for gratitude or praise appears in the text?',
      'How can you remember or express that gratitude today?',
    ],
    prayer:
        'Thank You for the good this passage brings to mind. Help me practice honest gratitude and share encouragement with someone today. Amen.',
  ),
];

DailyVerseStudy studyForDailyVerse(String verseText) {
  final text = verseText.trim();
  final quote = text.length <= 220
      ? text
      : '${text.substring(0, 217).trimRight()}…';
  _StudyTheme? theme;
  for (final candidate in _studyThemes) {
    if (candidate.matches.hasMatch(text)) {
      theme = candidate;
      break;
    }
  }

  if (theme == null) {
    return DailyVerseStudy(
      reflection:
          'Read “$quote” slowly in its paragraph. Notice the main action, promise, instruction, or description in the verse. Then read the lines around it and let that context shape what you take from it.',
      reflectionQuestions: const [
        'What does this verse say explicitly about God, people, or their response?',
        'Which word carries the emphasis, and how does the surrounding passage clarify it?',
      ],
      learning:
          'This verse should first be understood in the setting of its chapter. Identify its speaker, audience, and main point; then describe what it teaches without adding a meaning that the wider passage does not support.',
      prayer:
          'God, help me understand “$quote” in its context. Show me what is true in these words and guide me toward a response that follows from the passage. Amen.',
    );
  }

  return DailyVerseStudy(
    reflection:
        'Read “$quote” in its paragraph. Notice that ${theme.focus}. Read the surrounding verses to see exactly how this idea is used, then consider how the passage invites you to respond today.',
    reflectionQuestions: theme.questions,
    learning: theme.learning,
    prayer: 'God, as I reflect on “$quote,” ${theme.prayer}',
  );
}
