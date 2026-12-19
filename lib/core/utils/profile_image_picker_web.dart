import 'dart:async';
import 'dart:html' as html;

Future<String?> pickProfileImageOnWeb() async {
  final picker = html.FileUploadInputElement()..accept = 'image/*';
  final result = Completer<String?>();
  picker.onChange.listen((_) {
    final files = picker.files;
    final file = files == null || files.isEmpty ? null : files.first;
    if (file == null) {
      if (!result.isCompleted) result.complete(null);
      return;
    }
    if (file.size > 10 * 1024 * 1024) {
      if (!result.isCompleted) {
        result.completeError(StateError('Choose an image smaller than 10 MB.'));
      }
      return;
    }
    final reader = html.FileReader();
    reader.onLoadEnd.listen((_) {
      final source = reader.result as String?;
      if (source == null) {
        if (!result.isCompleted) {
          result.completeError(StateError('Could not read that image.'));
        }
        return;
      }
      final image = html.ImageElement();
      image.onLoad.listen((_) {
        final longestSide = image.width! > image.height!
            ? image.width!
            : image.height!;
        final scale = longestSide > 512 ? 512 / longestSide : 1.0;
        final width = (image.width! * scale).round();
        final height = (image.height! * scale).round();
        final canvas = html.CanvasElement(width: width, height: height);
        canvas.context2D.drawImageScaled(image, 0, 0, width, height);
        final compressed = canvas.toDataUrl('image/jpeg', .78);
        if (!result.isCompleted) result.complete(compressed);
      });
      image.onError.listen((_) {
        if (!result.isCompleted) {
          result.completeError(StateError('Could not decode that image.'));
        }
      });
      image.src = source;
    });
    reader.onError.listen((_) {
      if (!result.isCompleted) {
        result.completeError(StateError('Could not read that image.'));
      }
    });
    reader.readAsDataUrl(file);
  });
  picker.click();
  return result.future;
}
