import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecoswap_mobile/screens/barang/lokasi_picker_page.dart';
import 'package:ecoswap_mobile/services/lokasi_service.dart';

void main() {
  testWidgets('returns the selected location to its caller', (tester) async {
    const lokasi = LokasiPilihan(
      nama: 'Fasilkom UI',
      alamat: 'Universitas Indonesia, Depok',
      latitude: -6.3645,
      longitude: 106.8286,
    );
    LokasiPilihan? hasil;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                hasil = await Navigator.push<LokasiPilihan>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LokasiPickerPage(lokasiAwal: lokasi),
                  ),
                );
              },
              child: const Text('Buka lokasi'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka lokasi'));
    await tester.pumpAndSettle();

    expect(find.text('Fasilkom UI'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(FilledButton, 'Gunakan lokasi ini'));
    await tester.pumpAndSettle();

    expect(hasil, same(lokasi));
  });
}
