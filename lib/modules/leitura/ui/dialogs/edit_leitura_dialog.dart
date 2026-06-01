import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:jxlog/jx_log.dart';

class EditLeituraDialog extends StatefulWidget {
  final Map<String, dynamic> leitura;
  // Callback to save: returns the new value
  final Future<void> Function(int newValue) onSave;

  const EditLeituraDialog({
    super.key,
    required this.leitura,
    required this.onSave,
  });

  @override
  State<EditLeituraDialog> createState() => _EditLeituraDialogState();
}

class _EditLeituraDialogState extends State<EditLeituraDialog> {
  late TextEditingController _controller;
  bool _isLoading = false;
  Future<String?>? _imageFuture;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.leitura['atual']?.toString() ?? '',
    );
    _imageFuture = _resolvePhotoUrl(widget.leitura['foto'] as String?);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final value = int.tryParse(_controller.text);
    if (value == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Valor inválido')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.onSave(value);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Tries to resolve a working URL, handling Public vs Signed Access
  Future<String?> _resolvePhotoUrl(String? path) async {
    JxLog.debug("📸 Resolving Photo Path: $path");
    if (path == null || path.isEmpty) return null;

    final client = Supabase.instance.client;
    String cleanPath = path;

    // 1. If it's a full URL, we try to extract the relative path
    // Format: .../storage/v1/object/public/leituras/PATH
    if (path.startsWith('http')) {
      final uri = Uri.parse(path);
      // segments example: [storage, v1, object, public, leituras, 6, 2026...]
      if (uri.pathSegments.contains('leituras')) {
        final index = uri.pathSegments.indexOf('leituras');
        if (index + 1 < uri.pathSegments.length) {
          cleanPath = uri.pathSegments.sublist(index + 1).join('/');
          JxLog.debug("📸 Extracted relative path: $cleanPath");
        }
      }
    }

    // 2. Try to generate a Signed URL (works for Private and Public buckets)
    // We prefer Signed URL to avoid 400/403 errors if bucket is private
    try {
      JxLog.debug("📸 Attempting signed URL for: $cleanPath");
      final signedUrl = await client.storage
          .from('leituras')
          .createSignedUrl(cleanPath, 3600); // 1 hour validity

      JxLog.debug("📸 Signed URL generated: $signedUrl");
      return signedUrl;
    } catch (e) {
      JxLog.warn("⚠️ Failed to sign URL: $e");

      // 3. Last resort: Return original if it was a URL, or try Public URL
      if (path.startsWith('http')) return path;

      return client.storage.from('leituras').getPublicUrl(cleanPath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final responsavel =
        widget.leitura['nome_responsavel'] ??
        widget.leitura['responsavel_nome'] ??
        'Não identificado'; // Handle both standard and view keys
    final endereco =
        widget.leitura['endereco_resumo'] ??
        'Unidade ${widget.leitura['lote_id']}';

    return AlertDialog(
      title: const Text('Editar Leitura'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Photo Section (Async)
              FutureBuilder<String?>(
                future: _imageFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      height: 300,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(),
                    );
                  }

                  final fotoUrl = snapshot.data;
                  if (fotoUrl != null) {
                    return Stack(
                      children: [
                        Container(
                          height: 300,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.grey.shade100,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              fotoUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (ctx, error, stackTrace) {
                                JxLog.error("Image Load Error: $error");
                                return const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.broken_image,
                                        size: 40,
                                        color: Colors.grey,
                                      ),
                                      Text("Erro ao abrir imagem"),
                                      Text(
                                        "(400/404)",
                                        style: TextStyle(fontSize: 10),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        // [NEW] Download Button
                        Positioned(
                          top: 8,
                          right: 8,
                          child: CircleAvatar(
                            backgroundColor: Colors.white,
                            radius: 18,
                            child: IconButton(
                              icon: const Icon(
                                Icons.download,
                                color: Colors.blue,
                                size: 20,
                              ),
                              tooltip: 'Baixar Imagem',
                              onPressed: () async {
                                final uri = Uri.parse(fotoUrl);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(uri);
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  } else {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.no_photography,
                            size: 40,
                            color: Colors.grey,
                          ),
                          Text("Sem foto registrada"),
                        ],
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 16),

              // Info Section
              Text(
                "$endereco",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                "Responsável: $responsavel",
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 8),

              const Divider(),
              Text("Leitura Anterior: ${widget.leitura['anterior'] ?? 0}"),
              const SizedBox(height: 16),

              // Edit Section
              TextField(
                controller: _controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Leitura Atual',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.speed),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? _handleSave : null,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Salvar'),
        ),
      ],
    );
  }
}
