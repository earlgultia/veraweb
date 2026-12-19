enum SamSamExpression { happy, excited, thinking, sad, surprised }

enum SamSamGesture { wave, point, read, walk, jump }

class SamSamFact {
  const SamSamFact({
    required this.message,
    required this.reference,
    required this.expression,
  });

  final String message;
  final String reference;
  final SamSamExpression expression;

  String get question => 'Tell me more about $reference';
}

class SamSamStoryMoment {
  const SamSamStoryMoment({
    required this.title,
    required this.message,
    required this.reference,
    required this.expression,
  });

  final String title;
  final String message;
  final String reference;
  final SamSamExpression expression;

  String get question => 'Tell me the story of $title';
}

abstract final class SamSamFacts {
  static const facts = <SamSamFact>[
    SamSamFact(
      message: 'The book of Psalms is a collection of 150 songs and prayers.',
      reference: 'Psalm 150',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message: 'Psalm 23 describes God as a caring shepherd.',
      reference: 'Psalm 23:1-4',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message: 'Psalm 119 has 176 verses, more than any other Bible chapter.',
      reference: 'Psalm 119:1-8',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Psalm 117 is the shortest chapter in the Bible, with two verses.',
      reference: 'Psalm 117:1-2',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message: 'Psalm 51 is a prayer asking God for mercy and a clean heart.',
      reference: 'Psalm 51:10-12',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message: 'Psalm 150 invites everything that breathes to praise God.',
      reference: 'Psalm 150:6',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Psalm 121 says our help comes from the Lord, maker of heaven and earth.',
      reference: 'Psalm 121:1-2',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'The Bible opens with the account of God creating the heavens and the earth.',
      reference: 'Genesis 1:1',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'After creating the world, God rested on the seventh day and blessed it.',
      reference: 'Genesis 2:2-3',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'God called Moses from a burning bush that was not consumed by the fire.',
      reference: 'Exodus 3:1-6',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'The Ten Commandments are recorded in Exodus 20.',
      reference: 'Exodus 20:1-17',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Ruth chose to stay with Naomi and make Naomi\'s people her own.',
      reference: 'Ruth 1:16-17',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'When Samuel was a boy, he heard God calling him during the night.',
      reference: '1 Samuel 3:1-10',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'David chose not to harm Saul when he had the opportunity in the cave.',
      reference: '1 Samuel 24:1-7',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Esther asked the Jewish people to fast before she approached the king.',
      reference: 'Esther 4:15-16',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Micah says to do justice, love mercy, and walk humbly with God.',
      reference: 'Micah 6:8',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message: 'Jonah prayed to God from inside the great fish.',
      reference: 'Jonah 2:1-10',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Jesus fasted in the wilderness for forty days before beginning his public ministry.',
      reference: 'Matthew 4:1-2',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Jesus chose twelve apostles to be with him and to be sent out to preach.',
      reference: 'Mark 3:13-19',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message: 'Jesus was born in Bethlehem and laid in a manger.',
      reference: 'Luke 2:4-7',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Jesus turned water into wine at a wedding in Cana; John calls it his first sign.',
      reference: 'John 2:1-11',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'Jesus wept when he came to the tomb of Lazarus.',
      reference: 'John 11:32-36',
      expression: SamSamExpression.sad,
    ),
    SamSamFact(
      message:
          'The believers in Berea examined the Scriptures to see whether Paul\'s teaching was true.',
      reference: 'Acts 17:10-12',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Paul and Silas prayed and sang hymns while they were in prison.',
      reference: 'Acts 16:22-26',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Paul describes faith, hope, and love, and says the greatest of these is love.',
      reference: '1 Corinthians 13:13',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message: 'Revelation begins with messages for seven churches in Asia.',
      reference: 'Revelation 1:10-11',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Deborah served Israel as a prophet and judge before Barak led the army against Sisera.',
      reference: 'Judges 4:4-10',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Solomon asked God for wisdom to govern the people rather than asking for long life or riches.',
      reference: '1 Kings 3:5-12',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Elijah prayed on Mount Carmel, and fire from the Lord consumed the offering and the altar.',
      reference: '1 Kings 18:30-39',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Naaman washed in the Jordan seven times as Elisha instructed, and his skin was restored.',
      reference: '2 Kings 5:9-14',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Nehemiah records that Jerusalem’s wall was rebuilt in fifty-two days.',
      reference: 'Nehemiah 6:15-16',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'In Jesus’ parable, a mustard seed grows into a plant large enough for birds to nest in its branches.',
      reference: 'Matthew 13:31-32',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Jesus stopped for Bartimaeus when he called out for mercy near Jericho.',
      reference: 'Mark 10:46-52',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'John explains that his Gospel records signs so readers may believe Jesus is the Christ and have life in his name.',
      reference: 'John 20:30-31',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Jacob dreamed of a stairway reaching from earth to heaven while he was traveling away from home.',
      reference: 'Genesis 28:10-17',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Moses’ mother hid him for three months before placing him in a basket among the reeds.',
      reference: 'Exodus 2:1-4',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'God provided manna for the Israelites to gather in the wilderness, with a double portion before the Sabbath.',
      reference: 'Exodus 16:14-30',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'After Israel crossed the Jordan, twelve stones were set up as a memorial for future generations.',
      reference: 'Joshua 4:1-9',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Hannah prayed for a child, and she later brought Samuel to serve at the house of the Lord.',
      reference: '1 Samuel 1:9-28',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'David danced with joy as the ark of the covenant was brought into Jerusalem.',
      reference: '2 Samuel 6:12-15',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Solomon’s temple took seven years to build, according to the account in 1 Kings.',
      reference: '1 Kings 6:37-38',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'King Hezekiah spread a threatening letter before the Lord and prayed for deliverance.',
      reference: '2 Kings 19:14-19',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Job grieved after losing what he had, yet the story says he worshiped and did not accuse God of wrongdoing.',
      reference: 'Job 1:20-22',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Isaiah saw a vision of the Lord and responded to God’s call by saying, “Here am I; send me.”',
      reference: 'Isaiah 6:1-8',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Mary visited Elizabeth, and Elizabeth’s baby leaped when Mary greeted her.',
      reference: 'Luke 1:39-45',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Jesus read from the prophet Isaiah in the synagogue at Nazareth and spoke about the passage being fulfilled.',
      reference: 'Luke 4:16-21',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Jesus’ friend Lazarus had been in the tomb four days when Jesus arrived at Bethany.',
      reference: 'John 11:17-27',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'After his resurrection, Jesus prepared breakfast for some disciples beside the Sea of Tiberias.',
      reference: 'John 21:1-14',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Lydia sold purple cloth, listened to Paul, and welcomed him and his companions into her home.',
      reference: 'Acts 16:11-15',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Paul worked as a tentmaker while staying and working with Aquila and Priscilla.',
      reference: 'Acts 18:1-3',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Paul names Timothy’s sincere faith as a faith that had first lived in his grandmother Lois and his mother Eunice.',
      reference: '2 Timothy 1:5',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'The early believers devoted themselves to the apostles’ teaching, fellowship, shared meals, and prayer.',
      reference: 'Acts 2:42-47',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Abraham welcomed three visitors and received news that Sarah would have a son.',
      reference: 'Genesis 18:1-15',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Hagar named the Lord as the God who sees her in the wilderness.',
      reference: 'Genesis 16:7-14',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Rebekah offered water to Abraham’s servant and his camels at the well.',
      reference: 'Genesis 24:15-27',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Jacob wrestled through the night and was given the name Israel.',
      reference: 'Genesis 32:22-32',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Joseph interpreted Pharaoh’s dreams and was appointed to prepare Egypt for famine.',
      reference: 'Genesis 41:14-40',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'The Passover meal reminded Israel of God bringing them out of Egypt.',
      reference: 'Exodus 12:1-14',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Bezalel was given skill to make the tabernacle furnishings and sacred objects.',
      reference: 'Exodus 31:1-11',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message: 'Joshua was commissioned to lead Israel after Moses.',
      reference: 'Deuteronomy 31:7-8',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Rahab hid Israel’s messengers and helped them escape from Jericho.',
      reference: 'Joshua 2:1-21',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Gideon asked for signs involving a fleece before leading Israel.',
      reference: 'Judges 6:36-40',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message: 'Jonathan and David made a covenant of friendship.',
      reference: '1 Samuel 18:1-4',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Solomon prayed for God’s presence at the dedication of the temple.',
      reference: '1 Kings 8:22-30',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'The queen of Sheba visited Solomon after hearing of his wisdom.',
      reference: '1 Kings 10:1-10',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'Elijah prayed for a widow’s son, and the boy’s life returned.',
      reference: '1 Kings 17:17-24',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'Elisha made an iron axe head float in the Jordan River.',
      reference: '2 Kings 6:1-7',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Job’s friends sat with him in silence for seven days before speaking.',
      reference: 'Job 2:11-13',
      expression: SamSamExpression.sad,
    ),
    SamSamFact(
      message:
          'Jeremiah watched a potter reshape a vessel, an image used in his message to Israel.',
      reference: 'Jeremiah 18:1-6',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Daniel interpreted the king’s dream after asking his friends to pray with him.',
      reference: 'Daniel 2:14-23',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message: 'The book of Obadiah has one chapter and focuses on Edom.',
      reference: 'Obadiah 1:1',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Zechariah and Elizabeth were promised a son who would be named John.',
      reference: 'Luke 1:5-17',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Zechariah praised God after his speech returned following John’s birth.',
      reference: 'Luke 1:57-66',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'At twelve years old, Jesus stayed behind in the temple discussing Scripture.',
      reference: 'Luke 2:41-52',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Jesus told a parable about a farmer scattering seed on different kinds of soil.',
      reference: 'Mark 4:1-20',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message: 'Jesus called Matthew, a tax collector, to follow him.',
      reference: 'Matthew 9:9-13',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Four friends lowered a paralyzed man through a roof so Jesus could reach him.',
      reference: 'Mark 2:1-12',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message: 'Jairus asked Jesus to help his daughter, and Jesus raised her.',
      reference: 'Mark 5:21-43',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'A woman touched Jesus’ garment in faith and was healed.',
      reference: 'Mark 5:25-34',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Jesus healed a man who had been blind from birth, and the man testified about it.',
      reference: 'John 9:1-11',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'Jesus welcomed children when others tried to keep them away.',
      reference: 'Mark 10:13-16',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Jesus washed his disciples’ feet and told them to serve one another.',
      reference: 'John 13:1-17',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message: 'Jesus prayed in Gethsemane before he was arrested.',
      reference: 'Matthew 26:36-46',
      expression: SamSamExpression.sad,
    ),
    SamSamFact(
      message:
          'Peter denied knowing Jesus three times before the rooster crowed.',
      reference: 'Luke 22:54-62',
      expression: SamSamExpression.sad,
    ),
    SamSamFact(
      message:
          'Mary Magdalene went to Jesus’ tomb early on the first day of the week.',
      reference: 'John 20:1-18',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Jesus appeared to Thomas and invited him to see the wounds in his hands and side.',
      reference: 'John 20:24-29',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Philip explained Isaiah’s Scripture to an Ethiopian official, who then asked to be baptized.',
      reference: 'Acts 8:26-39',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Peter visited Cornelius after a vision prepared him to go to a Gentile’s home.',
      reference: 'Acts 10:1-35',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Priscilla and Aquila helped Apollos understand the way of God more accurately.',
      reference: 'Acts 18:24-28',
      expression: SamSamExpression.happy,
    ),
    SamSamFact(
      message:
          'Paul wrote a personal letter asking Philemon to welcome Onesimus as a brother.',
      reference: 'Philemon 1:8-21',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message: 'Paul appealed to Caesar and was sent by ship toward Rome.',
      reference: 'Acts 25:10-12',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'The New Testament book of Jude is a single chapter long.',
      reference: 'Jude 1:1',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Revelation describes a new heaven and a new earth in its closing visions.',
      reference: 'Revelation 21:1-4',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'Jesus told a parable about a woman searching carefully for a lost coin.',
      reference: 'Luke 15:8-10',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Jesus told a story about a persistent widow seeking justice from a judge.',
      reference: 'Luke 18:1-8',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'The believers prayed together when Peter and John were threatened.',
      reference: 'Acts 4:23-31',
      expression: SamSamExpression.excited,
    ),
    SamSamFact(
      message:
          'The Jerusalem church chose seven men to help care for daily needs in the community.',
      reference: 'Acts 6:1-6',
      expression: SamSamExpression.thinking,
    ),
    SamSamFact(
      message:
          'Jesus healed a centurion’s servant after the centurion showed trust in Jesus’ authority.',
      reference: 'Matthew 8:5-13',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message:
          'Jesus raised a widow’s only son as the funeral procession left the town of Nain.',
      reference: 'Luke 7:11-17',
      expression: SamSamExpression.surprised,
    ),
    SamSamFact(
      message: 'Jesus healed a blind man at Bethsaida in two stages.',
      reference: 'Mark 8:22-26',
      expression: SamSamExpression.thinking,
    ),
  ];

  static const stories = <SamSamStoryMoment>[
    SamSamStoryMoment(
      title: 'Noah and the ark',
      message:
          'Noah trusted God and built an ark. His family and the animals were kept safe through the flood.',
      reference: 'Genesis 6–9',
      expression: SamSamExpression.thinking,
    ),
    SamSamStoryMoment(
      title: 'Joseph forgives his brothers',
      message:
          'After many hard years in Egypt, Joseph forgave the brothers who had sold him and helped save their family from famine.',
      reference: 'Genesis 45:1–15',
      expression: SamSamExpression.happy,
    ),
    SamSamStoryMoment(
      title: 'Moses leads Israel through the sea',
      message:
          'When Israel was trapped between the sea and Pharaoh’s army, God made a way through the water.',
      reference: 'Exodus 14',
      expression: SamSamExpression.surprised,
    ),
    SamSamStoryMoment(
      title: 'David faces Goliath',
      message:
          'David faced the giant Goliath, trusting that the battle belonged to the Lord rather than relying on armor.',
      reference: '1 Samuel 17',
      expression: SamSamExpression.excited,
    ),
    SamSamStoryMoment(
      title: 'Daniel in the lions’ den',
      message:
          'Daniel kept praying to God even when it was forbidden. God shut the lions’ mouths and protected him.',
      reference: 'Daniel 6',
      expression: SamSamExpression.surprised,
    ),
    SamSamStoryMoment(
      title: 'The good Samaritan',
      message:
          'Jesus told of a Samaritan who stopped to care for an injured stranger, showing what it means to love our neighbor.',
      reference: 'Luke 10:25–37',
      expression: SamSamExpression.happy,
    ),
    SamSamStoryMoment(
      title: 'The lost son comes home',
      message:
          'A father welcomed his returning son with compassion. Jesus used this story to show the joy of forgiveness.',
      reference: 'Luke 15:11–32',
      expression: SamSamExpression.happy,
    ),
    SamSamStoryMoment(
      title: 'Jesus calms the storm',
      message:
          'When a storm frightened the disciples, Jesus calmed the wind and waves and asked them to trust him.',
      reference: 'Mark 4:35–41',
      expression: SamSamExpression.surprised,
    ),
    SamSamStoryMoment(
      title: 'Jesus feeds the crowd',
      message:
          'Jesus gave thanks for five loaves and two fish, and the food was shared with thousands of people.',
      reference: 'John 6:1–14',
      expression: SamSamExpression.excited,
    ),
    SamSamStoryMoment(
      title: 'Jesus is alive',
      message:
          'On the third day, Jesus rose from the dead. The women at the tomb were the first to hear the good news.',
      reference: 'Luke 24:1–12',
      expression: SamSamExpression.excited,
    ),
    SamSamStoryMoment(
      title: 'Jacob dreams at Bethel',
      message:
          'While traveling, Jacob dreamed of a stairway reaching to heaven. God repeated his promises and told Jacob he would be with him.',
      reference: 'Genesis 28:10-22',
      expression: SamSamExpression.surprised,
    ),
    SamSamStoryMoment(
      title: 'Elijah helps a widow',
      message:
          'During a famine, a widow shared her last meal with Elijah. Her flour and oil lasted through the famine, just as God had promised.',
      reference: '1 Kings 17:8-16',
      expression: SamSamExpression.happy,
    ),
    SamSamStoryMoment(
      title: 'Josiah hears the Book of the Law',
      message:
          'When the Book of the Law was found in the temple, it was read to King Josiah. He humbled himself and called the people back to God’s instruction.',
      reference: '2 Kings 22:8-20',
      expression: SamSamExpression.thinking,
    ),
    SamSamStoryMoment(
      title: 'The valley of dry bones',
      message:
          'Ezekiel saw dry bones come together and receive breath in a vision that spoke hope to a people who felt lost.',
      reference: 'Ezekiel 37:1-14',
      expression: SamSamExpression.surprised,
    ),
    SamSamStoryMoment(
      title: 'Jesus meets Nicodemus',
      message:
          'Nicodemus visited Jesus at night with questions. Jesus spoke with him about new life and God’s love for the world.',
      reference: 'John 3:1-21',
      expression: SamSamExpression.thinking,
    ),
    SamSamStoryMoment(
      title: 'Jesus speaks with a Samaritan woman',
      message:
          'Jesus spoke with a woman at a well about living water. She went back to her town and invited people to come meet him.',
      reference: 'John 4:4-30',
      expression: SamSamExpression.happy,
    ),
    SamSamStoryMoment(
      title: 'The road to Emmaus',
      message:
          'The risen Jesus walked with two grieving disciples and explained the Scriptures to them. They recognized him when he broke bread.',
      reference: 'Luke 24:13-35',
      expression: SamSamExpression.surprised,
    ),
    SamSamStoryMoment(
      title: 'Lydia welcomes Paul',
      message:
          'Lydia listened to Paul near Philippi, was baptized with her household, and welcomed the travelers into her home.',
      reference: 'Acts 16:11-15',
      expression: SamSamExpression.happy,
    ),
    SamSamStoryMoment(
      title: 'Tabitha is restored',
      message:
          'Tabitha was known for helping people in need. Peter prayed, and she was restored to life, bringing great joy to her community.',
      reference: 'Acts 9:36-42',
      expression: SamSamExpression.excited,
    ),
    SamSamStoryMoment(
      title: 'Paul survives a shipwreck',
      message:
          'During a dangerous storm at sea, Paul encouraged everyone aboard. The ship broke apart, but everyone reached shore safely.',
      reference: 'Acts 27:13-44',
      expression: SamSamExpression.surprised,
    ),
  ];
}
