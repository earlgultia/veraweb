import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

enum _MapRoute { holyLand, exodus, paul }

extension on _MapRoute {
  String get label => switch (this) {
    _MapRoute.holyLand => 'Holy Land',
    _MapRoute.exodus => 'Exodus Route',
    _MapRoute.paul => "Paul's Journeys",
  };

  String get description => switch (this) {
    _MapRoute.holyLand => 'Galilee, Samaria, and Judea',
    _MapRoute.exodus => 'From Egypt through the wilderness',
    _MapRoute.paul => 'Across the eastern Mediterranean',
  };

  String get waterLabel => switch (this) {
    _MapRoute.holyLand => 'MEDITERRANEAN SEA',
    _MapRoute.exodus => 'RED SEA',
    _MapRoute.paul => 'MEDITERRANEAN SEA',
  };

  String get landLabel => switch (this) {
    _MapRoute.holyLand => 'BIBLICAL LANDS',
    _MapRoute.exodus => 'WILDERNESS JOURNEY',
    _MapRoute.paul => 'MISSION ROUTES',
  };
}

class BiblicalMapScreen extends StatefulWidget {
  const BiblicalMapScreen({super.key});

  @override
  State<BiblicalMapScreen> createState() => _BiblicalMapScreenState();
}

class _BiblicalMapScreenState extends State<BiblicalMapScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  final _detailsKey = GlobalKey();
  final _mapTransform = TransformationController();
  final _random = math.Random();
  int _selected = 0;
  _MapRoute _selectedMap = _MapRoute.holyLand;
  String _selectedRegion = 'All';
  String _query = '';

  List<String> get _regions => [
    'All',
    ..._places
        .where((place) => place.map == _selectedMap)
        .map((place) => place.group)
        .toSet(),
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _mapTransform.dispose();
    super.dispose();
  }

  List<(int, _BiblicalPlace)> get _visiblePlaces {
    final query = _query.trim().toLowerCase();
    return _places.indexed
        .where((entry) {
          final place = entry.$2;
          final matchesMap = place.map == _selectedMap;
          final matchesRegion =
              _selectedRegion == 'All' || place.group == _selectedRegion;
          final matchesQuery =
              query.isEmpty ||
              place.name.toLowerCase().contains(query) ||
              place.region.toLowerCase().contains(query) ||
              place.summary.toLowerCase().contains(query);
          return matchesMap && matchesRegion && matchesQuery;
        })
        .toList(growable: false);
  }

  static const _places = <_BiblicalPlace>[
    _BiblicalPlace(
      name: 'Jerusalem',
      region: 'Judea',
      group: 'Judea',
      x: .56,
      y: .64,
      icon: Icons.temple_hindu_rounded,
      summary:
          'A central city in the biblical story, remembered for the temple, the ministries of the prophets, and the final days of Jesus.',
      references: '2 Samuel 5:6–9 · Psalm 122 · Luke 19:28–44',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Bethlehem',
      region: 'Judea',
      group: 'Judea',
      x: .48,
      y: .72,
      icon: Icons.star_rounded,
      summary:
          'The hometown of David and the birthplace of Jesus, connected with the story of Ruth and the promise of a shepherd king.',
      references: 'Ruth 1:19 · 1 Samuel 16:1 · Luke 2:1–20',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Jericho',
      region: 'Jordan Valley',
      group: 'Jordan Valley',
      x: .67,
      y: .54,
      icon: Icons.fort_rounded,
      summary:
          'An ancient oasis near the Jordan River, known for Israel’s entry into the land and Jesus’ meeting with Zacchaeus.',
      references: 'Joshua 6:1–20 · Luke 19:1–10',
      scene: _Scene.walls,
    ),
    _BiblicalPlace(
      name: 'Nazareth',
      region: 'Galilee',
      group: 'Galilee',
      x: .50,
      y: .28,
      icon: Icons.home_work_rounded,
      summary:
          'The Galilean town where Jesus grew up and where he announced his ministry in the synagogue.',
      references: 'Matthew 2:19–23 · Luke 4:16–21',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Capernaum',
      region: 'Sea of Galilee',
      group: 'Galilee',
      x: .66,
      y: .25,
      icon: Icons.sailing_rounded,
      summary:
          'A lakeside home base for much of Jesus’ ministry, where he taught, healed, and called disciples.',
      references: 'Matthew 4:13 · Mark 2:1–12',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Sea of Galilee',
      region: 'Galilee',
      group: 'Galilee',
      x: .72,
      y: .34,
      icon: Icons.water_rounded,
      summary:
          'The freshwater lake where Jesus called fishermen, taught crowds, and calmed a storm.',
      references: 'Matthew 4:18–22 · Mark 4:35–41',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Mount Carmel',
      region: 'Northern Israel',
      group: 'Galilee',
      x: .35,
      y: .43,
      icon: Icons.landscape_rounded,
      summary:
          'A coastal mountain range remembered for Elijah’s encounter with the prophets of Baal.',
      references: '1 Kings 18:19–39',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Jordan River',
      region: 'Jordan Valley',
      group: 'Jordan Valley',
      x: .79,
      y: .50,
      icon: Icons.waves_rounded,
      summary:
          'A landmark river in the journeys of Israel and the place where John baptized Jesus.',
      references: 'Joshua 3:14–17 · Matthew 3:13–17',
      scene: _Scene.river,
    ),
    _BiblicalPlace(
      name: 'Cana',
      region: 'Galilee',
      group: 'Galilee',
      x: .60,
      y: .37,
      icon: Icons.local_bar_rounded,
      summary:
          'The Galilean village where Jesus performed his first sign at a wedding, turning water into wine.',
      references: 'John 2:1-11',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Bethsaida',
      region: 'Galilee',
      group: 'Galilee',
      x: .78,
      y: .23,
      icon: Icons.sailing_rounded,
      summary:
          'A town near the Sea of Galilee associated with several of Jesus’ disciples and the healing of a blind man.',
      references: 'Mark 8:22-26 · John 1:44',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Mount Tabor',
      region: 'Lower Galilee',
      group: 'Galilee',
      x: .38,
      y: .32,
      icon: Icons.landscape_rounded,
      summary:
          'A prominent hill in Lower Galilee, named in the account of Deborah and Barak’s battle against Sisera.',
      references: 'Judges 4:6-14',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Caesarea Philippi',
      region: 'Northern Galilee',
      group: 'Galilee',
      x: .68,
      y: .13,
      icon: Icons.account_balance_rounded,
      summary:
          'Near this northern region, Peter confessed that Jesus is the Messiah, the Son of the living God.',
      references: 'Matthew 16:13-20 · Mark 8:27-30',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Samaria',
      region: 'Samaria',
      group: 'Samaria',
      x: .46,
      y: .53,
      icon: Icons.location_city_rounded,
      summary:
          'Philip preached about the Messiah in a Samaritan city, and many people received the good news.',
      references: 'John 4:4-26 · Acts 8:5-8',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Shiloh',
      region: 'Hill Country of Ephraim',
      group: 'Samaria',
      x: .57,
      y: .47,
      icon: Icons.church_rounded,
      summary:
          'The tabernacle stood at Shiloh for a time. Hannah prayed there, and the young Samuel served the Lord.',
      references: 'Joshua 18:1 · 1 Samuel 1:3-20',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Joppa',
      region: 'Mediterranean Coast',
      group: 'Nearby lands',
      x: .37,
      y: .59,
      icon: Icons.directions_boat_rounded,
      summary:
          'A coastal port where Jonah boarded a ship, and where Peter stayed before visiting Cornelius.',
      references: 'Jonah 1:3 · Acts 10:5-23',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Hebron',
      region: 'Judea',
      group: 'Judea',
      x: .39,
      y: .78,
      icon: Icons.landscape_rounded,
      summary:
          'Abraham lived near Hebron, and David was first anointed king over Judah there.',
      references: 'Genesis 13:18 · 2 Samuel 2:1-4',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Bethany',
      region: 'Near Jerusalem',
      group: 'Judea',
      x: .69,
      y: .72,
      icon: Icons.home_rounded,
      summary:
          'Jesus visited his friends Mary, Martha, and Lazarus in Bethany, near Jerusalem.',
      references: 'Luke 10:38-42 · John 11:1-44',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Beersheba',
      region: 'Southern Judah',
      group: 'Judea',
      x: .42,
      y: .89,
      icon: Icons.water_drop_rounded,
      summary:
          'A southern landmark in the stories of the patriarchs and a frequent boundary marker for the land.',
      references: 'Genesis 21:31-33 · 1 Kings 19:3',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Damascus',
      region: 'Aram',
      group: 'Nearby lands',
      x: .84,
      y: .10,
      icon: Icons.route_rounded,
      summary:
          'Saul was traveling toward Damascus when he encountered the risen Jesus and became a witness to him.',
      references: 'Acts 9:1-19',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Mount Nebo',
      region: 'Moab',
      group: 'Moab',
      map: _MapRoute.exodus,
      x: .88,
      y: .28,
      icon: Icons.terrain_rounded,
      summary:
          'From Mount Nebo, Moses viewed the promised land before his death.',
      references: 'Deuteronomy 34:1-5',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Tyre',
      region: 'Phoenicia',
      group: 'Nearby lands',
      x: .22,
      y: .28,
      icon: Icons.sailing_rounded,
      summary:
          'A major Phoenician port whose king Hiram traded with David and Solomon. Jesus later visited the region of Tyre.',
      references: '1 Kings 5:1-12 · Mark 7:24-30',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Sidon',
      region: 'Phoenicia',
      group: 'Nearby lands',
      x: .22,
      y: .12,
      icon: Icons.anchor_rounded,
      summary:
          'An ancient coastal city north of Israel. Jesus traveled through the region, and the prophets also spoke about Sidon.',
      references: 'Isaiah 23:1-4 · Mark 7:31',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Caesarea Maritima',
      region: 'Mediterranean Coast',
      group: 'Nearby lands',
      x: .29,
      y: .47,
      icon: Icons.account_balance_rounded,
      summary:
          'A Roman coastal city where Peter met Cornelius and where Paul was held before traveling to Rome.',
      references: 'Acts 10:1-48 · Acts 23:23-35',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Megiddo',
      region: 'Jezreel Valley',
      group: 'Galilee',
      x: .28,
      y: .60,
      icon: Icons.fort_rounded,
      summary:
          'A fortified city overlooking an important valley route, appearing in accounts of Israel’s kings and battles.',
      references: 'Judges 5:19 · 2 Kings 23:29-30',
      scene: _Scene.walls,
    ),
    _BiblicalPlace(
      name: 'Mount Gerizim',
      region: 'Samaria',
      group: 'Samaria',
      x: .32,
      y: .70,
      icon: Icons.landscape_rounded,
      summary:
          'The mountain associated with the blessings spoken to Israel and with the Samaritan woman’s question about worship.',
      references: 'Deuteronomy 11:29 · John 4:19-21',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Emmaus',
      region: 'Judean Hill Country',
      group: 'Judea',
      x: .29,
      y: .79,
      icon: Icons.directions_walk_rounded,
      summary:
          'The village on the road where the risen Jesus walked with two disciples and opened the Scriptures to them.',
      references: 'Luke 24:13-35',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Mount of Olives',
      region: 'Near Jerusalem',
      group: 'Judea',
      x: .85,
      y: .64,
      icon: Icons.park_rounded,
      summary:
          'A ridge east of Jerusalem where Jesus taught his disciples and prayed before his arrest.',
      references: 'Matthew 24:3 · Luke 22:39-46',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Gibeon',
      region: 'Benjamin',
      group: 'Judea',
      x: .51,
      y: .57,
      icon: Icons.water_drop_rounded,
      summary:
          'At Gibeon, Solomon asked God for wisdom, and Joshua’s campaign included a remarkable battle there.',
      references: 'Joshua 10:6-14 · 1 Kings 3:4-15',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Penuel',
      region: 'Jordan Valley',
      group: 'Jordan Valley',
      x: .91,
      y: .48,
      icon: Icons.nightlight_round,
      summary:
          'Jacob named this place Penuel after wrestling through the night and saying he had seen God face to face.',
      references: 'Genesis 32:24-32',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Mount Sinai',
      region: 'Sinai Wilderness',
      group: 'Sinai',
      map: _MapRoute.exodus,
      x: .68,
      y: .77,
      icon: Icons.terrain_rounded,
      summary:
          'In the wilderness story, Moses met God at Sinai and received the covenant instruction for Israel.',
      references: 'Exodus 19:1-20 · Exodus 20:1-17',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Mount Hermon',
      region: 'Far North',
      group: 'Galilee',
      x: .57,
      y: .07,
      icon: Icons.ac_unit_rounded,
      summary:
          'A high mountain on Israel’s northern edge, named in Scripture and descriptions of the land.',
      references: 'Deuteronomy 3:8-9 · Psalm 133:3',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Dan',
      region: 'Northern Israel',
      group: 'Galilee',
      x: .45,
      y: .13,
      icon: Icons.location_city_rounded,
      summary:
          'The northern city of Dan often marked the far end of Israel, from Dan to Beersheba.',
      references: 'Judges 18:27-29 · 1 Kings 12:28-30',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Hazor',
      region: 'Upper Galilee',
      group: 'Galilee',
      x: .62,
      y: .17,
      icon: Icons.fort_rounded,
      summary:
          'A major Canaanite city conquered during Joshua’s campaign in the north.',
      references: 'Joshua 11:1-11',
      scene: _Scene.walls,
    ),
    _BiblicalPlace(
      name: 'Chorazin',
      region: 'Sea of Galilee',
      group: 'Galilee',
      x: .82,
      y: .29,
      icon: Icons.home_work_rounded,
      summary:
          'A Galilean town named alongside Bethsaida and Capernaum in Jesus’ ministry.',
      references: 'Matthew 11:20-24 · Luke 10:13-15',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Magdala',
      region: 'Western shore of Galilee',
      group: 'Galilee',
      x: .65,
      y: .36,
      icon: Icons.sailing_rounded,
      summary:
          'A lakeside town associated with Mary Magdalene and Jesus’ ministry around the lake.',
      references: 'Matthew 15:39 · Luke 8:1-2',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Nain',
      region: 'Lower Galilee',
      group: 'Galilee',
      x: .39,
      y: .24,
      icon: Icons.home_rounded,
      summary:
          'Near Nain, Jesus met a funeral procession and restored a widow’s son to life.',
      references: 'Luke 7:11-17',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Bethel',
      region: 'Hill Country of Ephraim',
      group: 'Samaria',
      x: .52,
      y: .56,
      icon: Icons.church_rounded,
      summary:
          'Jacob dreamed of a stairway reaching to heaven and named the place Bethel.',
      references: 'Genesis 28:10-19 · 1 Samuel 7:16',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'En Gedi',
      region: 'Dead Sea Wilderness',
      group: 'Judea',
      x: .78,
      y: .77,
      icon: Icons.waterfall_chart_rounded,
      summary:
          'A desert oasis near the Dead Sea where David hid from Saul in a cave.',
      references: '1 Samuel 23:29 · 1 Samuel 24:1-7',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Rameses',
      region: 'Egypt',
      group: 'Egypt',
      map: _MapRoute.exodus,
      x: .18,
      y: .22,
      icon: Icons.location_city_rounded,
      summary:
          'The Israelites set out from Rameses at the beginning of their journey out of Egypt.',
      references: 'Exodus 12:37 · Numbers 33:3-5',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Succoth',
      region: 'Eastern Egypt',
      group: 'Egypt',
      map: _MapRoute.exodus,
      x: .28,
      y: .31,
      icon: Icons.route_rounded,
      summary:
          'Succoth was an early stopping place as Israel left Egypt with their families and possessions.',
      references: 'Exodus 12:37 · Numbers 33:5-6',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Etham',
      region: 'Edge of the wilderness',
      group: 'Egypt',
      map: _MapRoute.exodus,
      x: .34,
      y: .41,
      icon: Icons.explore_rounded,
      summary:
          'Israel camped at Etham on the edge of the wilderness before turning toward the sea.',
      references: 'Exodus 13:20-22 · Numbers 33:6-8',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Pi-hahiroth',
      region: 'Red Sea shore',
      group: 'Red Sea',
      map: _MapRoute.exodus,
      x: .34,
      y: .54,
      icon: Icons.waves_rounded,
      summary:
          'Israel camped near Pi-hahiroth before Pharaoh’s army approached and the sea crossing began.',
      references: 'Exodus 14:1-9 · Numbers 33:7-8',
      scene: _Scene.river,
    ),
    _BiblicalPlace(
      name: 'Marah',
      region: 'Sinai Wilderness',
      group: 'Sinai',
      map: _MapRoute.exodus,
      x: .46,
      y: .62,
      icon: Icons.water_drop_rounded,
      summary:
          'At Marah, the water was bitter. God showed Moses how it could be made drinkable.',
      references: 'Exodus 15:22-26 · Numbers 33:8-9',
      scene: _Scene.river,
    ),
    _BiblicalPlace(
      name: 'Elim',
      region: 'Sinai Wilderness',
      group: 'Sinai',
      map: _MapRoute.exodus,
      x: .51,
      y: .70,
      icon: Icons.park_rounded,
      summary:
          'Israel camped at Elim, where there were twelve springs of water and seventy palm trees.',
      references: 'Exodus 15:27 · Numbers 33:9-10',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Rephidim',
      region: 'Sinai Wilderness',
      group: 'Sinai',
      map: _MapRoute.exodus,
      x: .57,
      y: .53,
      icon: Icons.water_rounded,
      summary:
          'At Rephidim, water came from the rock, and Joshua led Israel against Amalek.',
      references: 'Exodus 17:1-16 · Numbers 33:14-15',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Kadesh-barnea',
      region: 'Southern Wilderness',
      group: 'Wilderness',
      map: _MapRoute.exodus,
      x: .80,
      y: .46,
      icon: Icons.explore_rounded,
      summary:
          'The spies returned to Israel’s camp at Kadesh-barnea, where the people faced a choice about entering Canaan.',
      references: 'Numbers 13:26-33 · Deuteronomy 1:19-25',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Plains of Moab',
      region: 'Moab',
      group: 'Moab',
      map: _MapRoute.exodus,
      x: .86,
      y: .34,
      icon: Icons.landscape_rounded,
      summary:
          'Israel camped east of the Jordan across from Jericho before entering the promised land.',
      references: 'Numbers 22:1 · Deuteronomy 34:1-5',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Tarsus',
      region: 'Cilicia',
      group: 'Asia Minor',
      map: _MapRoute.paul,
      x: .83,
      y: .42,
      icon: Icons.home_work_rounded,
      summary:
          'Paul’s hometown in Cilicia, where he was sent after opposition arose in Jerusalem.',
      references: 'Acts 9:11 · Acts 9:30 · Acts 22:3',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Antioch of Syria',
      region: 'Syria',
      group: 'Syria',
      map: _MapRoute.paul,
      x: .91,
      y: .31,
      icon: Icons.location_city_rounded,
      summary:
          'The church at Antioch sent Paul and Barnabas on their first missionary journey.',
      references: 'Acts 11:19-26 · Acts 13:1-3',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Salamis',
      region: 'Cyprus',
      group: 'Aegean Islands',
      map: _MapRoute.paul,
      x: .76,
      y: .70,
      icon: Icons.sailing_rounded,
      summary:
          'On Cyprus, Paul and Barnabas preached in the synagogues at Salamis.',
      references: 'Acts 13:4-5',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Paphos',
      region: 'Cyprus',
      group: 'Aegean Islands',
      map: _MapRoute.paul,
      x: .72,
      y: .76,
      icon: Icons.account_balance_rounded,
      summary:
          'At Paphos, the proconsul Sergius Paulus heard the message and believed.',
      references: 'Acts 13:6-12',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Perga',
      region: 'Pamphylia',
      group: 'Asia Minor',
      map: _MapRoute.paul,
      x: .75,
      y: .51,
      icon: Icons.route_rounded,
      summary:
          'Paul and his companions reached Perga after leaving Cyprus and later returned there.',
      references: 'Acts 13:13-14 · Acts 14:24-25',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Pisidian Antioch',
      region: 'Central Asia Minor',
      group: 'Asia Minor',
      map: _MapRoute.paul,
      x: .66,
      y: .43,
      icon: Icons.church_rounded,
      summary:
          'Paul preached in the synagogue here, and many listeners asked to hear more.',
      references: 'Acts 13:14-52',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Iconium',
      region: 'Central Asia Minor',
      group: 'Asia Minor',
      map: _MapRoute.paul,
      x: .69,
      y: .50,
      icon: Icons.location_city_rounded,
      summary:
          'Paul and Barnabas preached in Iconium, where many people believed despite opposition.',
      references: 'Acts 14:1-7',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Lystra',
      region: 'Lycaonia',
      group: 'Asia Minor',
      map: _MapRoute.paul,
      x: .63,
      y: .56,
      icon: Icons.location_city_rounded,
      summary:
          'Paul healed a man who could not walk in Lystra and later returned to encourage the disciples.',
      references: 'Acts 14:8-23 · Acts 16:1-2',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Derbe',
      region: 'Lycaonia',
      group: 'Asia Minor',
      map: _MapRoute.paul,
      x: .70,
      y: .60,
      icon: Icons.route_rounded,
      summary:
          'Paul and Barnabas preached in Derbe and made many disciples before retracing their route.',
      references: 'Acts 14:20-23',
      scene: _Scene.hills,
    ),
    _BiblicalPlace(
      name: 'Troas',
      region: 'Aegean Coast',
      group: 'Aegean',
      map: _MapRoute.paul,
      x: .54,
      y: .39,
      icon: Icons.sailing_rounded,
      summary:
          'At Troas, Paul received a vision calling him to bring the message to Macedonia.',
      references: 'Acts 16:6-11 · Acts 20:5-12',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Philippi',
      region: 'Macedonia',
      group: 'Aegean',
      map: _MapRoute.paul,
      x: .44,
      y: .32,
      icon: Icons.location_city_rounded,
      summary:
          'Lydia believed in Philippi, and Paul and Silas later prayed and sang while imprisoned there.',
      references: 'Acts 16:11-40 · Philippians 1:1',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Thessalonica',
      region: 'Macedonia',
      group: 'Aegean',
      map: _MapRoute.paul,
      x: .40,
      y: .39,
      icon: Icons.location_city_rounded,
      summary:
          'Paul taught in the synagogue at Thessalonica, and a church grew there amid opposition.',
      references: 'Acts 17:1-9 · 1 Thessalonians 1:1',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Berea',
      region: 'Macedonia',
      group: 'Aegean',
      map: _MapRoute.paul,
      x: .38,
      y: .45,
      icon: Icons.menu_book_rounded,
      summary:
          'The Bereans examined the Scriptures carefully to see whether Paul’s message was true.',
      references: 'Acts 17:10-15',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Athens',
      region: 'Achaia',
      group: 'Aegean',
      map: _MapRoute.paul,
      x: .34,
      y: .58,
      icon: Icons.account_balance_rounded,
      summary:
          'Paul spoke about the living God in Athens to people gathered at the Areopagus.',
      references: 'Acts 17:16-34',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Corinth',
      region: 'Achaia',
      group: 'Aegean',
      map: _MapRoute.paul,
      x: .31,
      y: .63,
      icon: Icons.church_rounded,
      summary:
          'Paul stayed in Corinth, worked with Aquila and Priscilla, and helped establish a church.',
      references: 'Acts 18:1-18 · 1 Corinthians 1:1-3',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Ephesus',
      region: 'Ionia',
      group: 'Asia Minor',
      map: _MapRoute.paul,
      x: .52,
      y: .49,
      icon: Icons.account_balance_rounded,
      summary:
          'Paul taught for an extended time in Ephesus, and the good news spread through the region.',
      references: 'Acts 19:1-20 · Acts 20:17-38',
      scene: _Scene.city,
    ),
    _BiblicalPlace(
      name: 'Malta',
      region: 'Central Mediterranean',
      group: 'Western route',
      map: _MapRoute.paul,
      x: .19,
      y: .77,
      icon: Icons.sailing_rounded,
      summary:
          'Paul was shipwrecked near Malta on the journey to Rome and helped people on the island.',
      references: 'Acts 27:39-44 · Acts 28:1-10',
      scene: _Scene.lake,
    ),
    _BiblicalPlace(
      name: 'Rome',
      region: 'Italy',
      group: 'Western route',
      map: _MapRoute.paul,
      x: .16,
      y: .40,
      icon: Icons.account_balance_rounded,
      summary:
          'Paul eventually arrived in Rome, where he continued teaching under guard.',
      references: 'Acts 28:14-31 · Romans 1:7',
      scene: _Scene.city,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final place = _places[_selected];
    final visiblePlaces = _visiblePlaces;
    final placeCountOnMap = _places
        .where((item) => item.map == _selectedMap)
        .length;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biblical Map'),
        actions: [
          IconButton(
            tooltip: 'About this illustrated map',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'Interactive Biblical Map',
              children: const [
                Text(
                  'Explore selected places from the Bible on an offline, '
                  'illustrated regional map. Locations are approximate and '
                  'the artwork is interpretive, not a surveyed map.',
                ),
              ],
            ),
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Text(
              'Walk through the lands of Scripture',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontFamily: 'serif',
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Explore ${_places.length} places across ${_MapRoute.values.length} maps, all available offline.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _setQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Find a biblical place',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.close_rounded),
                            ),
                      isDense: true,
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Surprise me with a place',
                  onPressed: visiblePlaces.isEmpty ? null : _surpriseMe,
                  icon: const Icon(Icons.shuffle_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 43,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _MapRoute.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final map = _MapRoute.values[index];
                  final selected = map == _selectedMap;
                  return ChoiceChip(
                    avatar: Icon(switch (map) {
                      _MapRoute.holyLand => Icons.map_rounded,
                      _MapRoute.exodus => Icons.route_rounded,
                      _MapRoute.paul => Icons.sailing_rounded,
                    }, size: 17),
                    label: Text(map.label),
                    selected: selected,
                    onSelected: (_) => _selectMap(map),
                  );
                },
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _selectedMap.description,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _mapLabel(_selectedMap.waterLabel),
                _mapLabel(_selectedMap.landLabel),
              ],
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: .88,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = constraints.biggest;
                  final markerPositions = _layoutMarkers(visiblePlaces, size);
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        InteractiveViewer(
                          transformationController: _mapTransform,
                          minScale: 1,
                          maxScale: 2.6,
                          boundaryMargin: const EdgeInsets.all(56),
                          child: SizedBox(
                            width: size.width,
                            height: size.height,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CustomPaint(
                                  painter: _RegionalMapPainter(_selectedMap),
                                ),
                                CustomPaint(
                                  painter: _MarkerConnectorPainter(
                                    places: visiblePlaces,
                                    positions: markerPositions,
                                    size: size,
                                    selectedIndex: _selected,
                                  ),
                                ),
                                for (final entry in visiblePlaces)
                                  _placeMarker(
                                    context,
                                    entry.$2,
                                    entry.$1,
                                    markerPositions[entry.$1]!,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: _MapZoomControls(
                            scale: _mapTransform.value.getMaxScaleOnAxis(),
                            onZoom: _zoomMap,
                            onReset: _resetMap,
                          ),
                        ),
                        Positioned(
                          left: 10,
                          bottom: 10,
                          child: _mapLabel('PINCH TO ZOOM · TAP A PIN'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Illustrated map · locations are approximate',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            _placeNavigator(visiblePlaces),
            const SizedBox(height: 10),
            SizedBox(
              key: _detailsKey,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                child: _PlaceDetails(key: ValueKey(place.name), place: place),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Browse by region',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 7,
              runSpacing: 5,
              children: [
                for (final region in _regions)
                  ChoiceChip(
                    label: Text(region),
                    selected: region == _selectedRegion,
                    onSelected: (_) => _selectRegion(region),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${visiblePlaces.length} of $placeCountOnMap places on ${_selectedMap.label}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (visiblePlaces.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No places match that search. Try another name or region.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - 8) / 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in visiblePlaces)
                        SizedBox(
                          width: tileWidth,
                          child: _PlaceTile(
                            place: entry.$2,
                            selected: entry.$1 == _selected,
                            onTap: () => _selectPlaceFromList(entry.$1),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _placeMarker(
    BuildContext context,
    _BiblicalPlace place,
    int index,
    Offset center,
  ) {
    final selected = index == _selected;
    const hitTarget = 38.0;
    return Positioned(
      left: center.dx - hitTarget / 2,
      top: center.dy - hitTarget / 2,
      child: Semantics(
        button: true,
        selected: selected,
        label: '${place.name}, ${place.region}',
        child: Tooltip(
          message: place.name,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() {
                _selected = index;
              }),
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: hitTarget,
                height: hitTarget,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selected ? 32 : 26,
                    height: selected ? 32 : 26,
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFFFE4A2) : AppTheme.gold,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF382714),
                        width: selected ? 2.5 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gold.withValues(
                            alpha: selected ? .48 : .24,
                          ),
                          blurRadius: selected ? 13 : 6,
                          spreadRadius: selected ? 1 : 0,
                        ),
                      ],
                    ),
                    child: Icon(
                      place.icon,
                      size: selected ? 16 : 13,
                      color: const Color(0xFF382714),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Map<int, Offset> _layoutMarkers(
    List<(int, _BiblicalPlace)> places,
    Size size,
  ) {
    const edge = 22.0;
    const minimumGap = 43.0;
    final positions = <int, Offset>{};
    final occupied = <Offset>[];

    for (final entry in places) {
      final origin = Offset(entry.$2.x * size.width, entry.$2.y * size.height);
      final clampedOrigin = Offset(
        origin.dx.clamp(edge, size.width - edge).toDouble(),
        origin.dy.clamp(edge, size.height - edge).toDouble(),
      );
      var best = clampedOrigin;
      var bestGap = -1.0;
      var found = occupied.isEmpty;

      for (var radius = 0.0; radius <= 150 && !found; radius += 14) {
        final samples = radius == 0 ? 1 : 24;
        for (var sample = 0; sample < samples; sample++) {
          final angle = 2 * math.pi * sample / samples;
          final candidate = Offset(
            (clampedOrigin.dx + math.cos(angle) * radius)
                .clamp(edge, size.width - edge)
                .toDouble(),
            (clampedOrigin.dy + math.sin(angle) * radius)
                .clamp(edge, size.height - edge)
                .toDouble(),
          );
          var nearest = double.infinity;
          for (final point in occupied) {
            nearest = math
                .min(nearest, (point - candidate).distance)
                .toDouble();
          }
          if (nearest > bestGap) {
            bestGap = nearest;
            best = candidate;
          }
          if (nearest >= minimumGap) {
            best = candidate;
            found = true;
            break;
          }
        }
      }

      positions[entry.$1] = best;
      occupied.add(best);
    }
    return positions;
  }

  void _selectRegion(String region) => setState(() {
    _selectedRegion = region;
    final matches = _visiblePlaces;
    if (matches.isNotEmpty && !matches.any((place) => place.$1 == _selected)) {
      _selected = matches.first.$1;
    }
  });

  void _selectMap(_MapRoute map) {
    if (_selectedMap == map) return;
    final firstPlace = _places.indexWhere((place) => place.map == map);
    if (firstPlace < 0) return;
    _mapTransform.value = Matrix4.identity();
    _searchController.clear();
    setState(() {
      _selectedMap = map;
      _selectedRegion = 'All';
      _query = '';
      _selected = firstPlace;
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _setQuery('');
  }

  void _setQuery(String query) => setState(() {
    _query = query;
    final matches = _visiblePlaces;
    if (matches.isNotEmpty && !matches.any((place) => place.$1 == _selected)) {
      _selected = matches.first.$1;
    }
  });

  void _surpriseMe() {
    final options = _visiblePlaces;
    if (options.isEmpty) return;
    final choice = options[_random.nextInt(options.length)];
    setState(() {
      _selected = choice.$1;
    });
    _revealDetails();
  }

  void _zoomMap(double amount) {
    final scale = _mapTransform.value.getMaxScaleOnAxis();
    final nextScale = (scale * amount).clamp(1.0, 2.6);
    _mapTransform.value = Matrix4.identity()
      ..scaleByDouble(nextScale, nextScale, 1, 1);
    setState(() {});
  }

  void _resetMap() {
    _mapTransform.value = Matrix4.identity();
    setState(() {});
  }

  void _selectPlaceFromList(int index) {
    setState(() {
      _selected = index;
    });
    _revealDetails();
  }

  Widget _placeNavigator(List<(int, _BiblicalPlace)> places) {
    final position = places.indexWhere((entry) => entry.$1 == _selected);
    final placeNumber = position < 0 ? 0 : position + 1;
    final place = _places[_selected];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          colors: [
            AppTheme.gold.withValues(alpha: .15),
            Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: .6),
          ],
        ),
        border: Border.all(color: AppTheme.gold.withValues(alpha: .2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.explore_rounded, color: AppTheme.gold, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  places.isEmpty
                      ? 'Change the search or region filter'
                      : 'Place $placeNumber of ${places.length} - ${place.region}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Previous place',
            visualDensity: VisualDensity.compact,
            onPressed: places.isEmpty ? null : () => _stepPlace(-1, places),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          IconButton.filledTonal(
            tooltip: 'Next place',
            visualDensity: VisualDensity.compact,
            onPressed: places.isEmpty ? null : () => _stepPlace(1, places),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  void _stepPlace(int direction, List<(int, _BiblicalPlace)> places) {
    if (places.isEmpty) return;
    final current = places.indexWhere((entry) => entry.$1 == _selected);
    final start = current < 0 ? 0 : current;
    final next = (start + direction + places.length) % places.length;
    setState(() => _selected = places[next].$1);
  }

  void _revealDetails() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final detailsContext = _detailsKey.currentContext;
      if (detailsContext == null || !mounted) return;
      Scrollable.ensureVisible(
        detailsContext,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: .04,
      );
    });
  }

  Widget _mapLabel(String label) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xAA102841),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFB9C9CB),
          fontSize: 9,
          letterSpacing: 1.15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _PlaceDetails extends StatelessWidget {
  const _PlaceDetails({super.key, required this.place});
  final _BiblicalPlace place;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 142,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _LocationScenePainter(place.scene)),
                Positioned(
                  left: 14,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xCC111C2C),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Text(
                        '${place.name.toUpperCase()} · ${place.region.toUpperCase()}',
                        style: const TextStyle(
                          color: Color(0xFFFFE4A2),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  place.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(place.summary, style: const TextStyle(height: 1.45)),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.menu_book_rounded,
                      color: AppTheme.gold,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        place.references,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.gold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.place,
    required this.selected,
    required this.onTap,
  });

  final _BiblicalPlace place;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = selected ? AppTheme.gold : theme.colorScheme.primary;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: selected ? .13 : .055),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: accent.withValues(alpha: selected ? .6 : .18),
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(place.icon, color: accent, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    place.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.check_circle_rounded, color: accent, size: 17),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BiblicalPlace {
  const _BiblicalPlace({
    required this.name,
    required this.region,
    required this.group,
    this.map = _MapRoute.holyLand,
    required this.x,
    required this.y,
    required this.icon,
    required this.summary,
    required this.references,
    required this.scene,
  });
  final String name, region, group, summary, references;
  final _MapRoute map;
  final double x, y;
  final IconData icon;
  final _Scene scene;
}

class _MapZoomControls extends StatelessWidget {
  const _MapZoomControls({
    required this.scale,
    required this.onZoom,
    required this.onReset,
  });

  final double scale;
  final ValueChanged<double> onZoom;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface.withValues(alpha: .94),
    elevation: 4,
    borderRadius: BorderRadius.circular(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Zoom in',
          visualDensity: VisualDensity.compact,
          onPressed: scale >= 2.55 ? null : () => onZoom(1.35),
          icon: const Icon(Icons.add_rounded),
        ),
        IconButton(
          tooltip: 'Reset map zoom',
          visualDensity: VisualDensity.compact,
          onPressed: scale <= 1.02 ? null : onReset,
          icon: const Icon(Icons.center_focus_strong_rounded, size: 19),
        ),
        IconButton(
          tooltip: 'Zoom out',
          visualDensity: VisualDensity.compact,
          onPressed: scale <= 1.02 ? null : () => onZoom(.75),
          icon: const Icon(Icons.remove_rounded),
        ),
      ],
    ),
  );
}

class _MarkerConnectorPainter extends CustomPainter {
  const _MarkerConnectorPainter({
    required this.places,
    required this.positions,
    required this.size,
    required this.selectedIndex,
  });

  final List<(int, _BiblicalPlace)> places;
  final Map<int, Offset> positions;
  final Size size;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    for (final entry in places) {
      final origin = Offset(entry.$2.x * size.width, entry.$2.y * size.height);
      final marker = positions[entry.$1];
      if (marker == null || (marker - origin).distance < 18) continue;
      final selected = entry.$1 == selectedIndex;
      canvas.drawLine(
        origin,
        marker,
        Paint()
          ..color = AppTheme.gold.withValues(alpha: selected ? .9 : .46)
          ..strokeWidth = selected ? 1.8 : 1.2,
      );
      canvas.drawCircle(
        origin,
        selected ? 3 : 2,
        Paint()..color = AppTheme.gold.withValues(alpha: .72),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MarkerConnectorPainter oldDelegate) =>
      oldDelegate.positions != positions ||
      oldDelegate.places.length != places.length ||
      oldDelegate.selectedIndex != selectedIndex;
}

enum _Scene { city, hills, lake, walls, river }

class _RegionalMapPainter extends CustomPainter {
  const _RegionalMapPainter(this.map);

  final _MapRoute map;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF173C53), Color(0xFF102B43), Color(0xFF102235)],
        ).createShader(rect),
    );

    if (map == _MapRoute.exodus) {
      _paintExodus(canvas, size);
      return;
    }
    if (map == _MapRoute.paul) {
      _paintPaulJourneys(canvas, size);
      return;
    }

    final land = Path()
      ..moveTo(size.width * .36, size.height * -.02)
      ..cubicTo(
        size.width * .31,
        size.height * .12,
        size.width * .42,
        size.height * .19,
        size.width * .34,
        size.height * .29,
      )
      ..cubicTo(
        size.width * .39,
        size.height * .39,
        size.width * .32,
        size.height * .48,
        size.width * .43,
        size.height * .57,
      )
      ..cubicTo(
        size.width * .40,
        size.height * .68,
        size.width * .50,
        size.height * .76,
        size.width * .47,
        size.height * .87,
      )
      ..cubicTo(
        size.width * .53,
        size.height * .96,
        size.width * .61,
        size.height * 1.02,
        size.width * .67,
        size.height * 1.03,
      )
      ..lineTo(size.width * 1.04, size.height * 1.03)
      ..lineTo(size.width * 1.04, size.height * -.02)
      ..close();
    canvas.drawPath(
      land,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD6C79E), Color(0xFFAFAC7A), Color(0xFF777D5F)],
        ).createShader(rect),
    );

    final coast = Paint()
      ..color = const Color(0xFFE3D4AA).withValues(alpha: .65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(land, coast);

    final contours = Paint()
      ..color = const Color(0xFF645F49).withValues(alpha: .2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 7; i++) {
      final y = size.height * (.12 + i * .115);
      final contour = Path()
        ..moveTo(size.width * .43, y)
        ..cubicTo(
          size.width * .56,
          y - 20,
          size.width * .62,
          y + 30,
          size.width * 1.02,
          y - 6,
        );
      canvas.drawPath(contour, contours);
    }

    final sea = Paint()
      ..color = const Color(0xFF609197).withValues(alpha: .72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .035
      ..strokeCap = StrokeCap.round;
    final galilee = Path()
      ..moveTo(size.width * .72, size.height * .28)
      ..cubicTo(
        size.width * .67,
        size.height * .26,
        size.width * .68,
        size.height * .36,
        size.width * .74,
        size.height * .37,
      )
      ..cubicTo(
        size.width * .80,
        size.height * .38,
        size.width * .79,
        size.height * .29,
        size.width * .72,
        size.height * .28,
      );
    canvas.drawPath(galilee, sea..style = PaintingStyle.fill);

    final deadSea = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * .72, size.height * .68),
        width: size.width * .055,
        height: size.height * .13,
      ),
      const Radius.circular(14),
    );
    canvas.drawRRect(deadSea, Paint()..color = const Color(0xFF609197));

    final river = Path()
      ..moveTo(size.width * .73, size.height * .38)
      ..cubicTo(
        size.width * .67,
        size.height * .48,
        size.width * .79,
        size.height * .50,
        size.width * .72,
        size.height * .61,
      );
    canvas.drawPath(
      river,
      Paint()
        ..color = const Color(0xFF5C9294)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    final route = Path()
      ..moveTo(size.width * .50, size.height * .70)
      ..quadraticBezierTo(
        size.width * .57,
        size.height * .66,
        size.width * .56,
        size.height * .64,
      )
      ..quadraticBezierTo(
        size.width * .53,
        size.height * .42,
        size.width * .50,
        size.height * .28,
      );
    canvas.drawPath(
      route,
      Paint()
        ..color = const Color(0xFF9C6B2E).withValues(alpha: .68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final typography = TextPainter(textDirection: TextDirection.ltr);
    void label(String value, double x, double y, {bool italic = false}) {
      typography.text = TextSpan(
        text: value,
        style: TextStyle(
          color: italic ? const Color(0xFFD5D9CB) : const Color(0xFF4E4C3E),
          fontSize: italic ? 10 : 9,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          letterSpacing: italic ? .6 : 1.2,
          fontWeight: FontWeight.w700,
        ),
      );
      typography.layout();
      typography.paint(canvas, Offset(x, y));
    }

    label('GALILEE', size.width * .47, size.height * .15);
    label('SAMARIA', size.width * .40, size.height * .43);
    label('JUDEA', size.width * .47, size.height * .79);
    label('Dead Sea', size.width * .75, size.height * .70, italic: true);
  }

  void _paintExodus(Canvas canvas, Size size) {
    final landPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD8C495), Color(0xFFB99A64), Color(0xFF8E805D)],
      ).createShader(Offset.zero & size);
    final egypt = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * .42, 0)
      ..cubicTo(
        size.width * .40,
        size.height * .24,
        size.width * .48,
        size.height * .36,
        size.width * .38,
        size.height * .53,
      )
      ..cubicTo(
        size.width * .32,
        size.height * .68,
        size.width * .43,
        size.height * .86,
        size.width * .40,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(egypt, landPaint);

    final sinai = Path()
      ..moveTo(size.width * .37, size.height * .39)
      ..cubicTo(
        size.width * .53,
        size.height * .39,
        size.width * .69,
        size.height * .45,
        size.width * .74,
        size.height * .59,
      )
      ..lineTo(size.width * .64, size.height * 1.03)
      ..cubicTo(
        size.width * .55,
        size.height * .88,
        size.width * .46,
        size.height * .72,
        size.width * .37,
        size.height * .39,
      )
      ..close();
    canvas.drawPath(
      sinai,
      Paint()..color = const Color(0xFFC1A36F).withValues(alpha: .94),
    );

    final canaan = Path()
      ..moveTo(size.width * .71, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * .65, size.height)
      ..cubicTo(
        size.width * .73,
        size.height * .75,
        size.width * .76,
        size.height * .58,
        size.width * .69,
        size.height * .42,
      )
      ..close();
    canvas.drawPath(canaan, landPaint);

    final coast = Paint()
      ..color = const Color(0xFFE6D8B5).withValues(alpha: .68)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(egypt, coast);
    canvas.drawPath(sinai, coast);
    canvas.drawPath(canaan, coast);

    final gulf = Paint()
      ..color = const Color(0xFF73A9A6).withValues(alpha: .72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .07
      ..strokeCap = StrokeCap.round;
    final gulfOfSuez = Path()
      ..moveTo(size.width * .39, size.height * .43)
      ..cubicTo(
        size.width * .35,
        size.height * .58,
        size.width * .43,
        size.height * .73,
        size.width * .48,
        size.height * .93,
      );
    final gulfOfAqaba = Path()
      ..moveTo(size.width * .64, size.height * .55)
      ..cubicTo(
        size.width * .68,
        size.height * .66,
        size.width * .67,
        size.height * .82,
        size.width * .70,
        size.height * .98,
      );
    canvas.drawPath(gulfOfSuez, gulf);
    canvas.drawPath(gulfOfAqaba, gulf);

    final route = Path()
      ..moveTo(size.width * .18, size.height * .22)
      ..lineTo(size.width * .28, size.height * .31)
      ..lineTo(size.width * .34, size.height * .41)
      ..lineTo(size.width * .34, size.height * .54)
      ..quadraticBezierTo(
        size.width * .40,
        size.height * .61,
        size.width * .46,
        size.height * .62,
      )
      ..lineTo(size.width * .51, size.height * .70)
      ..lineTo(size.width * .68, size.height * .77)
      ..lineTo(size.width * .80, size.height * .46)
      ..lineTo(size.width * .88, size.height * .34)
      ..lineTo(size.width * .88, size.height * .28);
    canvas.drawPath(
      route,
      Paint()
        ..color = const Color(0xFF9B6030).withValues(alpha: .82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    _label(canvas, 'EGYPT', size.width * .10, size.height * .10);
    _label(canvas, 'SINAI', size.width * .49, size.height * .84);
    _label(canvas, 'MOAB', size.width * .79, size.height * .17);
    _label(
      canvas,
      'RED SEA',
      size.width * .06,
      size.height * .65,
      italic: true,
    );
  }

  void _paintPaulJourneys(Canvas canvas, Size size) {
    final landPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD5C69C), Color(0xFFB2AC82), Color(0xFF81866E)],
      ).createShader(Offset.zero & size);
    final italy = Path()
      ..moveTo(size.width * .04, size.height * .13)
      ..lineTo(size.width * .25, size.height * .10)
      ..cubicTo(
        size.width * .31,
        size.height * .29,
        size.width * .21,
        size.height * .42,
        size.width * .28,
        size.height * .54,
      )
      ..lineTo(size.width * .20, size.height * .83)
      ..lineTo(size.width * .08, size.height * .72)
      ..close();
    final greece = Path()
      ..moveTo(size.width * .25, size.height * .17)
      ..cubicTo(
        size.width * .42,
        size.height * .18,
        size.width * .52,
        size.height * .32,
        size.width * .49,
        size.height * .45,
      )
      ..lineTo(size.width * .43, size.height * .55)
      ..lineTo(size.width * .37, size.height * .71)
      ..lineTo(size.width * .29, size.height * .62)
      ..lineTo(size.width * .34, size.height * .48)
      ..lineTo(size.width * .25, size.height * .39)
      ..close();
    final asiaMinor = Path()
      ..moveTo(size.width * .43, size.height * .09)
      ..cubicTo(
        size.width * .61,
        size.height * .05,
        size.width * .88,
        size.height * .11,
        size.width * 1.03,
        size.height * .23,
      )
      ..lineTo(size.width * 1.03, size.height * .50)
      ..cubicTo(
        size.width * .84,
        size.height * .57,
        size.width * .68,
        size.height * .52,
        size.width * .48,
        size.height * .46,
      )
      ..close();
    for (final land in [italy, greece, asiaMinor]) {
      canvas.drawPath(land, landPaint);
      canvas.drawPath(
        land,
        Paint()
          ..color = const Color(0xFFE6D8B5).withValues(alpha: .68)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .73, size.height * .72),
        width: size.width * .18,
        height: size.height * .08,
      ),
      Paint()..color = const Color(0xFFC4AF7C),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .52, size.height * .79),
        width: size.width * .20,
        height: size.height * .045,
      ),
      Paint()..color = const Color(0xFFC4AF7C),
    );

    final route = Path()
      ..moveTo(size.width * .91, size.height * .31)
      ..lineTo(size.width * .76, size.height * .70)
      ..lineTo(size.width * .72, size.height * .76)
      ..lineTo(size.width * .75, size.height * .51)
      ..lineTo(size.width * .66, size.height * .43)
      ..lineTo(size.width * .69, size.height * .50)
      ..lineTo(size.width * .63, size.height * .56)
      ..lineTo(size.width * .70, size.height * .60)
      ..lineTo(size.width * .54, size.height * .39)
      ..lineTo(size.width * .44, size.height * .32)
      ..lineTo(size.width * .40, size.height * .39)
      ..lineTo(size.width * .38, size.height * .45)
      ..lineTo(size.width * .34, size.height * .58)
      ..lineTo(size.width * .31, size.height * .63)
      ..lineTo(size.width * .52, size.height * .49)
      ..lineTo(size.width * .19, size.height * .77)
      ..lineTo(size.width * .16, size.height * .40);
    canvas.drawPath(
      route,
      Paint()
        ..color = const Color(0xFF9B6030).withValues(alpha: .82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    _label(canvas, 'ITALY', size.width * .08, size.height * .26);
    _label(canvas, 'GREECE', size.width * .28, size.height * .27);
    _label(canvas, 'ASIA MINOR', size.width * .59, size.height * .17);
    _label(canvas, 'CYPRUS', size.width * .69, size.height * .73, italic: true);
  }

  void _label(
    Canvas canvas,
    String value,
    double x,
    double y, {
    bool italic = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: italic ? const Color(0xFFD5D9CB) : const Color(0xFF4E4C3E),
          fontSize: italic ? 10 : 9,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          letterSpacing: italic ? .6 : 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant _RegionalMapPainter oldDelegate) =>
      oldDelegate.map != map;
}

class _LocationScenePainter extends CustomPainter {
  const _LocationScenePainter(this.scene);
  final _Scene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF344D61), Color(0xFFB68C56)],
        ).createShader(bounds),
    );
    final sun = Offset(size.width * .78, size.height * .26);
    canvas.drawCircle(
      sun,
      21,
      Paint()..color = const Color(0xFFFFD990).withValues(alpha: .78),
    );
    final distant = Path()
      ..moveTo(0, size.height * .70)
      ..quadraticBezierTo(
        size.width * .25,
        size.height * .37,
        size.width * .46,
        size.height * .68,
      )
      ..quadraticBezierTo(
        size.width * .70,
        size.height * .35,
        size.width,
        size.height * .63,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(distant, Paint()..color = const Color(0xFF68765D));

    final foreground = Path()
      ..moveTo(0, size.height * .82)
      ..quadraticBezierTo(
        size.width * .38,
        size.height * .59,
        size.width * .65,
        size.height * .81,
      )
      ..quadraticBezierTo(
        size.width * .83,
        size.height * .91,
        size.width,
        size.height * .72,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(foreground, Paint()..color = const Color(0xFF3C5947));

    final ink = Paint()..color = const Color(0xFF4D3928);
    switch (scene) {
      case _Scene.city:
        for (var i = 0; i < 6; i++) {
          final x = size.width * (.17 + i * .105);
          final h = size.height * (.19 + (i % 3) * .045);
          canvas.drawRect(Rect.fromLTWH(x, size.height * .77 - h, 17, h), ink);
          canvas.drawRect(
            Rect.fromLTWH(x + 6, size.height * .77 - h - 8, 5, 9),
            ink,
          );
        }
        canvas.drawRect(
          Rect.fromLTWH(size.width * .40, size.height * .48, 40, 11),
          Paint()..color = const Color(0xFFCCAD72),
        );
      case _Scene.lake:
        final water = Paint()..color = const Color(0xFF568A92);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(size.width * .51, size.height * .78),
            width: size.width * .9,
            height: size.height * .36,
          ),
          water,
        );
        final boat = Path()
          ..moveTo(size.width * .4, size.height * .72)
          ..lineTo(size.width * .63, size.height * .72)
          ..lineTo(size.width * .58, size.height * .79)
          ..lineTo(size.width * .45, size.height * .79)
          ..close();
        canvas.drawPath(boat, Paint()..color = const Color(0xFFE2C894));
      case _Scene.walls:
        final wall = Paint()..color = const Color(0xFFC3A77B);
        canvas.drawRect(
          Rect.fromLTWH(
            size.width * .2,
            size.height * .57,
            size.width * .6,
            size.height * .22,
          ),
          wall,
        );
        for (var i = 0; i < 7; i++) {
          canvas.drawRect(
            Rect.fromLTWH(
              size.width * (.19 + i * .1),
              size.height * .52,
              13,
              13,
            ),
            wall,
          );
        }
      case _Scene.river:
        final stream = Path()
          ..moveTo(size.width * .49, size.height * .47)
          ..cubicTo(
            size.width * .7,
            size.height * .61,
            size.width * .3,
            size.height * .76,
            size.width * .54,
            size.height,
          );
        canvas.drawPath(
          stream,
          Paint()
            ..color = const Color(0xFF67A7A7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 25,
        );
      case _Scene.hills:
        for (var i = 0; i < 5; i++) {
          canvas.drawCircle(
            Offset(size.width * (.2 + i * .15), size.height * .68),
            9 + (i % 2) * 4,
            Paint()..color = const Color(0xFF344B3E),
          );
        }
    }

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE8AF).withValues(alpha: .17),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: sun, radius: 74));
    canvas.drawCircle(sun, 74, glow);
  }

  @override
  bool shouldRepaint(covariant _LocationScenePainter oldDelegate) =>
      oldDelegate.scene != scene;
}
