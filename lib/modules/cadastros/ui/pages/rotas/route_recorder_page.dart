import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:gci/core/controllers/generic_controller.dart';
import 'package:gci/modules/cadastros/data/rotas/rota_model.dart';
import 'package:jxlog/jx_log.dart';
import 'package:gci/core/ui/pages/base_page.dart';
import 'package:jxwidgets/jxwidgets.dart'; // import JxElevatedButton

class RouteRecorderPage extends StatefulWidget {
  const RouteRecorderPage({super.key});

  @override
  State<RouteRecorderPage> createState() => _RouteRecorderPageState();
}

class _RouteRecorderPageState extends State<RouteRecorderPage> {
  final MapController _mapController = MapController();

  // Estado da Gravação
  bool _isRecording = false;
  final List<LatLng> _routePoints = [];
  StreamSubscription<Position>? _positionStream;
  double _totalDistance = 0;
  LatLng? _currentPosition;

  // Controller para salvar
  final GenericController<RotaModel> _rotaController =
      GenericController<RotaModel>(RotaModel(), (f) => RotaModel());

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          _showError('Serviço de localização desativado. Ative o GPS.');
        }
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            _showError(
              'Permissão de localização negada. O app precisa de acesso ao GPS.',
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          _showError(
            'Acesso ao local negado permanentemente. Habilite nas configurações do navegador/celular.',
          );
        }
        return;
      }

      // Pega posição inicial
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(pos.latitude, pos.longitude);
        });
        _mapController.move(_currentPosition!, 16.0);
      }
    } catch (e) {
      JxLog.error('Erro ao verificar permissões GPS: $e');
      if (mounted) _showError('Erro ao acessar GPS: $e');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _toggleRecording() {
    if (_isRecording) {
      _stopRecording();
    } else {
      _startRecording();
    }
  }

  void _startRecording() {
    setState(() {
      _isRecording = true;
      _routePoints.clear();
      _totalDistance = 0;
    });

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // Metros mínimos para update
    );

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) {
            final newPoint = LatLng(position.latitude, position.longitude);

            if (_routePoints.isNotEmpty) {
              final lastPoint = _routePoints.last;
              final dist = Geolocator.distanceBetween(
                lastPoint.latitude,
                lastPoint.longitude,
                newPoint.latitude,
                newPoint.longitude,
              );
              _totalDistance += dist;
            }

            setState(() {
              _currentPosition = newPoint;
              _routePoints.add(newPoint);
            });

            _mapController.move(newPoint, _mapController.camera.zoom);
          },
        );

    JxLog.info("Gravação de rota INICIADA.");
  }

  void _stopRecording() {
    _positionStream?.cancel();
    setState(() {
      _isRecording = false;
    });
    JxLog.info("Gravação de rota PAUSADA.");
  }

  Future<void> _finishAndSave() async {
    if (_isRecording) _stopRecording();

    if (_routePoints.length < 2) {
      _showError('Rota muito curta para salvar.');
      return;
    }

    final nomeController = TextEditingController();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Salvar Rota'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Distância total: ${_totalDistance.toStringAsFixed(1)} m'),
            const SizedBox(height: 16),
            TextField(
              controller: nomeController,
              decoration: const InputDecoration(
                labelText: 'Nome da Rota',
                hintText: 'Ex: Setor A - Manhã',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );

    if (confirm == true && nomeController.text.isNotEmpty) {
      _saveToDatabase(nomeController.text);
    }
  }

  Future<void> _saveToDatabase(String nome) async {
    try {
      // Converte pontos para List<Map>
      final List<Map<String, double>> pointsJson = _routePoints.map((p) {
        return {'lat': p.latitude, 'lng': p.longitude};
      }).toList();

      _rotaController['nome'] = nome;
      _rotaController['distancia_metros'] = _totalDistance;
      // Salva JSON (Supabase converterá se for jsonb, ou string se texto)
      _rotaController['caminho'] =
          pointsJson; // JxrData deve tratar isso via FtList ou Generic

      // Endereço inicio (Lat/Lng inicial simplificado)
      if (_routePoints.isNotEmpty) {
        _rotaController['lat'] = _routePoints.first.latitude;
        _rotaController['long'] = _routePoints.first.longitude;
      }

      final success = await _rotaController.saveRecord();

      if (success == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Rota salva com sucesso!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(true); // Retorna sucesso
        }
      } else {
        _showError('Erro ao salvar no banco.');
      }
    } catch (e) {
      JxLog.error('Erro ao salvar rota: $e');
      _showError('Erro interno: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      title: 'Gravar Nova Rota',
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(-23.5505, -46.6333), // SP Default
              initialZoom: 16.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.johnxcode.gci',
              ),
              PolylineLayer(
                polylines: [
                  if (_routePoints.isNotEmpty)
                    Polyline(
                      points: _routePoints,
                      strokeWidth: _isRecording ? 5.0 : 4.0,
                      color: _isRecording ? Colors.redAccent : Colors.blue,
                    ),
                ],
              ),
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition!,
                      width: 20,
                      height: 20,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Header action overlay for "Finalizar" since BasePage doesn't emit actions in AppBar
          if (_routePoints.isNotEmpty)
            Positioned(
              top: 10,
              right: 10,
              child: SafeArea(
                child: JxElevatedButton(
                  onPressed: _finishAndSave,
                  buttonType: JxButtonType.primary,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.save, size: 16),
                      SizedBox(width: 8),
                      Text('Finalizar'),
                    ],
                  ),
                ),
              ),
            ),

          // Painel flutuante de status
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isRecording ? 'GRAVANDO...' : 'PAUSADO',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _isRecording ? Colors.red : Colors.grey,
                          ),
                        ),
                        Text(
                          '${_totalDistance.toStringAsFixed(0)} m',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ],
                    ),
                    FloatingActionButton(
                      heroTag: 'recorder_fab',
                      onPressed: _toggleRecording,
                      backgroundColor: _isRecording
                          ? Colors.orange
                          : Colors.green,
                      child: Icon(
                        _isRecording ? Icons.pause : Icons.play_arrow,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
