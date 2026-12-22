import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image/image.dart' as image;

Uri coverUri(String name) => Uri.parse(
  'https://res.cloudinary.com/test/image/upload/v1/safra/trip_image/$name.png',
);

Uint8List coverPng(int red, int green, int blue) {
  final pixels = image.Image(width: 12, height: 8);
  image.fill(pixels, color: image.ColorRgb8(red, green, blue));
  return image.encodePng(pixels);
}

ResponseBody coverResponse(Uint8List bytes, {String mime = 'image/png'}) =>
    ResponseBody.fromBytes(
      bytes,
      200,
      headers: {
        Headers.contentTypeHeader: [mime],
        Headers.contentLengthHeader: [bytes.length.toString()],
      },
    );

class CoverAdapter implements HttpClientAdapter {
  CoverAdapter(this.reply);

  final FutureOr<ResponseBody> Function(RequestOptions) reply;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}
