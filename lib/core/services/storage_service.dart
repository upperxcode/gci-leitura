import 'dart:io';
import 'package:jxlog/jx_log.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Abstract interface for file storage.
/// Allows switching between providers (Supabase, Drive, S3, etc.) easily.
abstract class StorageService {
  Future<String?> uploadFile(File file, String path);
  Future<void> deleteFile(String path);
}

/// Supabase Storage implementation
class SupabaseStorageService implements StorageService {
  final SupabaseClient _client = Supabase.instance.client;
  final String bucketId;

  SupabaseStorageService({this.bucketId = 'leituras'});

  @override
  Future<String?> uploadFile(File file, String path) async {
    try {
      final fileBytes = await file.readAsBytes();
      final fileExt = path.split('.').last;

      final storageResponse = await _client.storage
          .from(bucketId)
          .uploadBinary(
            path,
            fileBytes,
            fileOptions: FileOptions(
              cacheControl: '3600',
              upsert: true,
              contentType: 'image/$fileExt',
            ),
          );

      if (storageResponse.isNotEmpty) {
        final publicUrl = _client.storage.from(bucketId).getPublicUrl(path);
        JxLog.info('Upload sucesso: $publicUrl');
        return publicUrl;
      }
      return null;
    } catch (e) {
      final errorStr = e.toString().toLowerCase();
      final isNetworkError =
          errorStr.contains('socketexception') ||
          errorStr.contains('failed host lookup') ||
          errorStr.contains('network is unreachable') ||
          errorStr.contains('no address associated with hostname');

      if (isNetworkError) {
        JxLog.warn('Upload ignorado (Modo OFFLINE): $e');
      } else {
        JxLog.error('Erro ao fazer upload para Supabase: $e');
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteFile(String path) async {
    try {
      await _client.storage.from(bucketId).remove([path]);
    } catch (e) {
      JxLog.error('Erro ao deletar arquivo: $e');
    }
  }
}
