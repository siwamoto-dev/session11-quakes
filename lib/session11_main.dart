// Shiny-lab AI x Flutter Session 11. Learning tool, NOT an alert system.
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const feedUrl =
    'https://earthquake.usgs.gov/earthquakes/feed/v1.0/summary/4.5_week.geojson';
// Fictional values for learning when offline. Not real earthquake records.
const sampleJson = '''
{
  "type": "FeatureCollection",
  "metadata": {
    "generated": 1767229200000,
    "count": 6
  },
  "features": [
    {
      "type": "Feature",
      "id": "training-A",
      "properties": {
        "type": "earthquake",
        "mag": 4.5,
        "place": "練習地域 A (架空)",
        "time": 1767225000000
      }
    },
    {
      "type": "Feature",
      "id": "training-B",
      "properties": {
        "type": "earthquake",
        "mag": 4.8,
        "place": "練習地域 B (架空)",
        "time": 1767225600000
      }
    },
    {
      "type": "Feature",
      "id": "training-C",
      "properties": {
        "type": "earthquake",
        "mag": 5.0,
        "place": "練習地域 C (架空)",
        "time": 1767226200000
      }
    },
    {
      "type": "Feature",
      "id": "training-D",
      "properties": {
        "type": "earthquake",
        "mag": 5.2,
        "place": "練習地域 D (架空)",
        "time": 1767226800000
      }
    },
    {
      "type": "Feature",
      "id": "training-E",
      "properties": {
        "type": "earthquake",
        "mag": 6.1,
        "place": "練習地域 E (架空)",
        "time": 1767227400000
      }
    },
    {
      "type": "Feature",
      "id": "training-F",
      "properties": {
        "type": "earthquake",
        "mag": null,
        "place": "練習地域 F (架空)",
        "time": 1767228000000
      }
    }
  ]
}
''';

// Convert Unix milliseconds (UTC) to a fixed Japanese time display.
String jst(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
      .add(const Duration(hours: 9));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)} JST';
}

class Quake {
  final String id;
  final double? mag;
  final String place;
  final int time;
  final String excerpt;
