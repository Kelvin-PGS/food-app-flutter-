import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

class LocalStorageService {
  Future<String?> saveImageLocally(File file, String folder) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final folderPath = Directory('${directory.path}/$folder');
      
      if (!await folderPath.exists()) {
        await folderPath.create(recursive: true);
      }

      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${basename(file.path)}';
      final savedFile = await file.copy('${folderPath.path}/$fileName');
      
      return savedFile.path;
    } catch (e) {
      print("Error saving image locally: $e");
      return null;
    }
  }

  Future<void> deleteLocalImage(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      print("Error deleting local image: $e");
    }
  }
}
