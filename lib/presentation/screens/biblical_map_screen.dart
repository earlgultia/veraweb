import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerScrollEvent;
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
  final _random = math.Random();
  final ValueNotifier<double> _globeRotation = ValueNotifier(35.08);
  final ValueNotifier<double> _globeZoom = ValueNotifier(1.35);
  double _lastGestureScale = 1;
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
    _globeRotation.dispose();
    _globeZoom.dispose();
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
        title: const Text('Biblical World'),
        actions: [
          IconButton(
            tooltip: 'About this offline globe',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'Interactive Biblical World',
              children: const [
                Text(
                  'Explore biblical places on a locally rendered, rotatable '
                  '3D-style globe. Locations are approximate and '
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
              'Explore the biblical world',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontFamily: 'serif',
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'The Holy Land is centered to start. Drag to rotate, pinch or scroll to zoom, and tap a place to focus it.',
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
                      _MapRoute.holyLand => Icons.public_rounded,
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
            AspectRatio(
              aspectRatio: 1,
              child: ValueListenableBuilder<double>(
                valueListenable: _globeRotation,
                builder: (context, rotation, _) =>
                    ValueListenableBuilder<double>(
                      valueListenable: _globeZoom,
                      builder: (context, zoom, _) => LayoutBuilder(
                        builder: (context, constraints) {
                          final size = constraints.biggest;
                          final markerPositions = <int, Offset>{};
                          for (final entry in visiblePlaces) {
                            final point = _projectPlace(
                              entry.$2,
                              size,
                              rotation,
                              zoom,
                            );
                            if (point != null) {
                              markerPositions[entry.$1] = point;
                            }
                          }
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(26),
                            child: Listener(
                              onPointerSignal: (event) {
                                if (event is PointerScrollEvent) {
                                  _changeGlobeZoom(
                                    event.scrollDelta.dy < 0 ? 1.1 : .9,
                                  );
                                }
                              },
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onScaleStart: (_) => _lastGestureScale = 1,
                                    onScaleUpdate: (details) {
                                      _rotateGlobe(details.focalPointDelta.dx);
                                      if (details.scale != _lastGestureScale) {
                                        _changeGlobeZoom(
                                          details.scale / _lastGestureScale,
                                        );
                                        _lastGestureScale = details.scale;
                                      }
                                    },
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        CustomPaint(
                                          painter: _GlobePainter(
                                            rotation: rotation,
                                            zoom: zoom,
                                          ),
                                        ),
                                        for (final entry in visiblePlaces)
                                          if (markerPositions[entry.$1] != null)
                                            _placeMarker(
                                              context,
                                              entry.$2,
                                              entry.$1,
                                              markerPositions[entry.$1]!,
                                            ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    right: 10,
                                    top: 10,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton.filledTonal(
                                          tooltip: 'Zoom in',
                                          onPressed: () =>
                                              _changeGlobeZoom(1.2),
                                          icon: const Icon(Icons.add_rounded),
                                        ),
                                        IconButton.filledTonal(
                                          tooltip: 'Zoom out',
                                          onPressed: () =>
                                              _changeGlobeZoom(1 / 1.2),
                                          icon: const Icon(
                                            Icons.remove_rounded,
                                          ),
                                        ),
                                        IconButton.filledTonal(
                                          tooltip: 'Reset globe view',
                                          onPressed: _resetGlobeView,
                                          icon: const Icon(
                                            Icons.center_focus_strong_rounded,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    left: 10,
                                    bottom: 10,
                                    child: _mapLabel(
                                      'DRAG TO ROTATE · PINCH TO ZOOM',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Interactive offline globe · locations are approximate',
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
    final hitTarget = selected ? 42.0 : 24.0;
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
                    width: selected ? 30 : 8,
                    height: selected ? 30 : 8,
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
                    child: selected
                        ? Icon(
                            place.icon,
                            size: 16,
                            color: const Color(0xFF382714),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _selectRegion(String region) => setState(() {
    _selectedRegion = region;
    final matches = _visiblePlaces;
    if (matches.isNotEmpty && !matches.any((place) => place.$1 == _selected)) {
      _selected = matches.first.$1;
      _centerOnPlace(_selected);
    }
  });

  void _selectMap(_MapRoute map) {
    if (_selectedMap == map) return;
    final firstPlace = _places.indexWhere((place) => place.map == map);
    if (firstPlace < 0) return;
    _searchController.clear();
    setState(() {
      _selectedMap = map;
      _globeRotation.value = switch (map) {
        _MapRoute.holyLand => 35.08,
        _MapRoute.exodus => 34,
        _MapRoute.paul => 24,
      };
      _globeZoom.value = map == _MapRoute.holyLand ? 1.35 : 1;
      _selectedRegion = 'All';
      _query = '';
      _selected = firstPlace;
      _centerOnPlace(firstPlace);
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
      _centerOnPlace(_selected);
    }
  });

  void _surpriseMe() {
    final options = _visiblePlaces;
    if (options.isEmpty) return;
    final choice = options[_random.nextInt(options.length)];
    setState(() {
      _selected = choice.$1;
      _centerOnPlace(choice.$1);
    });
    _revealDetails();
  }

  void _rotateGlobe(double deltaX) {
    _globeRotation.value = (_globeRotation.value - deltaX * .45) % 360;
  }

  void _changeGlobeZoom(double factor) {
    _globeZoom.value = (_globeZoom.value * factor).clamp(.8, 2.3).toDouble();
  }

  void _resetGlobeView() {
    _globeRotation.value = switch (_selectedMap) {
      _MapRoute.holyLand => 35.08,
      _MapRoute.exodus => 34,
      _MapRoute.paul => 24,
    };
    _globeZoom.value = _selectedMap == _MapRoute.holyLand ? 1.35 : 1;
  }

  (double, double) _coordinatesForPlace(_BiblicalPlace place) => switch (place.map) {
    _MapRoute.holyLand => (25 + place.x * 18, 42 - place.y * 18),
    _MapRoute.exodus => (26 + place.x * 15, 35 - place.y * 17),
    _MapRoute.paul => (5 + place.x * 42, 52 - place.y * 25),
  };

  void _centerOnPlace(int index) {
    _globeRotation.value = _coordinatesForPlace(_places[index]).$1;
    _globeZoom.value = 1.7;
  }

  Offset? _projectPlace(
    _BiblicalPlace place,
    Size size,
    double rotation,
    double zoom,
  ) {
    final (longitude, latitude) = _coordinatesForPlace(place);
    final latitudeRadians = latitude * math.pi / 180;
    final longitudeRadians = (longitude - rotation) * math.pi / 180;
    final depth = math.cos(latitudeRadians) * math.cos(longitudeRadians);
    if (depth < -.035) return null;
    final radius = math.min(size.width, size.height) * .405 * zoom;
    return Offset(
      size.width / 2 + radius * math.cos(latitudeRadians) * math.sin(longitudeRadians),
      size.height / 2 - radius * math.sin(latitudeRadians),
    );
  }

  void _selectPlaceFromList(int index) {
    setState(() {
      _selected = index;
      _centerOnPlace(index);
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
    setState(() {
      _selected = places[next].$1;
      _centerOnPlace(_selected);
    });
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
                  'PLACE & BIBLICAL EVENT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppTheme.gold,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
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

class _GlobePainter extends CustomPainter {
  const _GlobePainter({required this.rotation, required this.zoom});

  final double rotation;
  final double zoom;

  static const _continents = <List<(double, double)>>[
    [
      (-12, 35), (-9, 44), (-4, 49), (5, 52), (8, 59), (20, 65),
      (31, 60), (42, 53), (39, 45), (30, 41), (23, 36), (13, 38), (4, 36),
    ],
    [
      (-17, 34), (-5, 37), (9, 36), (22, 32), (34, 25), (42, 12),
      (37, -5), (29, -17), (22, -34), (12, -35), (2, -25), (-4, -5),
      (-13, 10), (-17, 23),
    ],
    [
      (32, 68), (55, 72), (84, 66), (106, 58), (128, 50), (145, 39),
      (132, 27), (119, 17), (105, 8), (92, 17), (78, 10), (66, 23),
      (53, 29), (45, 41), (37, 52),
    ],
    [
      (-128, 52), (-115, 62), (-97, 58), (-82, 50), (-66, 46), (-80, 30),
      (-97, 18), (-110, 27), (-121, 39),
    ],
    [
      (-79, 12), (-68, 8), (-51, -2), (-44, -18), (-54, -34), (-68, -55),
      (-76, -35), (-81, -12),
    ],
    [(112, -12), (131, -11), (151, -22), (145, -38), (126, -43), (114, -29)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) * .43 * zoom;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center.translate(0, radius * .08),
      radius * 1.02,
      Paint()
        ..color = const Color(0xAA061525)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    final globe = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(
      globe,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.36, -.44),
          radius: 1.28,
          colors: [Color(0xFF3F9CAE), Color(0xFF17627A), Color(0xFF0B2945)],
          stops: [0, .58, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    canvas.save();
    canvas.clipPath(globe);
    _paintGrid(canvas, center, radius);
    _paintContinents(canvas, center, radius);
    final easternMed = _project(center, radius, 34, 31);
    if (easternMed != null) {
      canvas.drawCircle(
        easternMed,
        5,
        Paint()..color = AppTheme.gold.withValues(alpha: .72),
      );
      canvas.drawCircle(
        easternMed,
        15,
        Paint()
          ..color = AppTheme.gold.withValues(alpha: .2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    canvas.drawCircle(
      center.translate(-radius * .2, -radius * .29),
      radius * .55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: .10),
            Colors.white.withValues(alpha: .025),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.restore();
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: .54)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _paintGrid(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..color = const Color(0x5579D3D3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    for (var latitude = -60; latitude <= 60; latitude += 30) {
      final path = Path();
      var drawing = false;
      for (var longitude = -180; longitude <= 180; longitude += 3) {
        final point = _project(center, radius, longitude.toDouble(), latitude.toDouble());
        if (point == null) {
          drawing = false;
        } else {
          if (!drawing) path.moveTo(point.dx, point.dy);
          path.lineTo(point.dx, point.dy);
          drawing = true;
        }
      }
      canvas.drawPath(path, paint);
    }
    for (var longitude = -180; longitude < 180; longitude += 30) {
      final path = Path();
      var drawing = false;
      for (var latitude = -87; latitude <= 87; latitude += 3) {
        final point = _project(center, radius, longitude.toDouble(), latitude.toDouble());
        if (point == null) {
          drawing = false;
        } else {
          if (!drawing) path.moveTo(point.dx, point.dy);
          path.lineTo(point.dx, point.dy);
          drawing = true;
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  void _paintContinents(Canvas canvas, Offset center, double radius) {
    for (final points in _continents) {
      final visible = points
          .map((point) => _project(center, radius, point.$1, point.$2))
          .whereType<Offset>()
          .toList(growable: false);
      if (visible.length < 3) continue;
      final path = Path()..moveTo(visible.first.dx, visible.first.dy);
      for (final point in visible.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF9EA96D), Color(0xFF647A56), Color(0xFF3F644F)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0x887FD3AB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  Offset? _project(Offset center, double radius, double longitude, double latitude) {
    final lat = latitude * math.pi / 180;
    final lon = (longitude - rotation) * math.pi / 180;
    final depth = math.cos(lat) * math.cos(lon);
    if (depth < 0) return null;
    return Offset(
      center.dx + radius * math.cos(lat) * math.sin(lon),
      center.dy - radius * math.sin(lat),
    );
  }

  @override
  bool shouldRepaint(covariant _GlobePainter oldDelegate) =>
      oldDelegate.rotation != rotation || oldDelegate.zoom != zoom;
}

enum _Scene { city, hills, lake, walls, river }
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
