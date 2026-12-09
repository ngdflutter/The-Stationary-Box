// To parse this JSON data, do
//
//     final MyStateResponse = myStateResponseFromJson(jsonString);

import 'dart:convert';

MyStateResponse myStateResponseFromJson(String str) =>
    MyStateResponse.fromJson(json.decode(str));

String myStateResponseToJson(MyStateResponse data) =>
    json.encode(data.toJson());

class MyStateResponse {
  MyStateResponse({
    this.states,
    this.success,
    this.status,
  });

  List<MyState>? states;
  bool? success;
  int? status;

  factory MyStateResponse.fromJson(Map<String, dynamic> json) =>
      MyStateResponse(
        states: (json["data"] is List)
            ? List<MyState>.from((json["data"] as List).map((item) =>
                MyState.fromJson(Map<String, dynamic>.from(item as Map))))
            : <MyState>[],
        success: json["success"] == true || json["success"] == 1,
        status: int.tryParse(json["status"]?.toString() ?? ""),
      );

  Map<String, dynamic> toJson() => {
        "data": List<dynamic>.from(states!.map((x) => x.toJson())),
        "success": success,
        "status": status,
      };
}

class MyState {
  MyState({
    this.id,
    this.country_id,
    this.name,
  });

  @override
  toString() => '$name';

  int? id;
  int? country_id;
  String? name;

  factory MyState.fromJson(Map<String, dynamic> json) => MyState(
        id: int.tryParse(json["id"]?.toString() ?? ""),
        country_id: int.tryParse(json["country_id"]?.toString() ?? ""),
        name: json["name"]?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "country_id": country_id,
        "name": name,
      };
}
