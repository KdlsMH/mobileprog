import 'package:flutter/material.dart';
import 'dart:convert';
import '../sub/question_page.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:firebase_database/firebase_database.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<StatefulWidget> createState() {
    return _MainPage();
  }
}

class _MainPage extends State<MainPage> {
  // 🔹 Firebase Remote Config
  final FirebaseRemoteConfig remoteConfig = FirebaseRemoteConfig.instance;

  // 🔹 Firebase Database
  final FirebaseDatabase database = FirebaseDatabase.instance;
  late DatabaseReference _testRef;

  // 🔹 Remote Config values
  String welcomeTitle = '';
  bool bannerUse = false;
  int itemHeight = 50;

  // 🔹 DB에서 불러올 데이터 리스트
  late List<String> testList = List.empty(growable: true);

  @override
  void initState() {
    super.initState();
    remoteConfigInit();
    _testRef = database.ref('test'); // DB 경로 지정
  }

  // 🔹 Remote Config 초기화
  void remoteConfigInit() async {
    await remoteConfig.fetch();
    await remoteConfig.activate(); // 반드시 activate() 호출
    welcomeTitle = remoteConfig.getString('welcome');
    bannerUse = remoteConfig.getBool('banner');
    itemHeight = remoteConfig.getInt('item_height');

    setState(() {}); // UI 갱신
  }

  // 🔹 Firebase Database에서 데이터 읽기
  Future<List<String>> loadAsset() async {
    try {
      final snapshot = await _testRef.get();
      testList.clear(); // 기존 데이터 초기화

      // Firebase에서 가져온 각 데이터(Map)를 JSON 문자열로 변환해서 저장
      for (var element in snapshot.children) {
        final value = element.value;
        if (value != null) {
          testList.add(jsonEncode(value));
        }
      }

      return testList;
    } catch (e) {
      print('Failed to load data: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bannerUse
          ? AppBar(title: Text(remoteConfig.getString('welcome')))
          : null,

      body: FutureBuilder<List<String>>(
        future: loadAsset(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (snapshot.hasData && snapshot.data!.isNotEmpty) {
            return ListView.builder(
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                // 🔸 JSON 문자열 → Map으로 디코딩
                Map<String, dynamic> item = jsonDecode(snapshot.data![index]);

                return InkWell(
                  onTap: () async {
                    try {
                      await FirebaseAnalytics.instance.logEvent(
                        name: 'test_click',
                        parameters: {'test_name': item['title'].toString()},
                      );
                      // 페이지 이동
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (context) => QuestionPage(question: item),
                      ));
                    } catch (e) {
                      print('Analytics log failed: $e');
                    }
                  },
                  child: SizedBox(
                    height: itemHeight.toDouble(),
                    child: Card(
                      color: Colors.amber,
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Text(
                          item['title'].toString(),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          } else {
            return const Center(child: Text('No Data'));
          }
        },
      ),

      // 🔹 Floating 버튼 — 테스트 데이터 등록
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () {
          DatabaseReference _testRef = database.ref('test');

          _testRef.push().set({
            "title": "당신이 좋아하는 애완동물은?",
            "question": "무인도에 도착했는데, 상자를 열었을 때 보이는 것은?",
            "selects": ["생존 키트", "휴대폰", "텐트", "무인도에서 살아남기"],
            "answer": [
              "당신은 현실주의!",
              "당신은 동반자를 좋아하는 강아지형!",
              "당신은 공간을 공유하는 고양이형!",
              "당신은 자유로운 앵무새형!"
            ]
          });

          _testRef.push().set({
            "title": "5초 MBTI I/E 편",
            "question": "친구와 함께 간 미술관 당신이라면?",
            "selects": ["말이 많아짐", "생각이 많아짐"],
            "answer": ["당신의 성향은 E", "당신의 성향은 I"]
          });

          _testRef.push().set({
            "title": "당신은 어떤 사랑을 하고 싶나요?",
            "question": "목욕을 할 때 가장 먼저 비누칠하는 곳은?",
            "selects": ["머리", "상체", "하체"],
            "answer": [
              "당신은 자만추형이에요.",
              "당신은 소개팅형이에요.",
              "당신은 운명형이에요."
            ]
          });
        },
      ),
    );
  }
}
