// ignore_for_file: avoid_print
import 'package:material_ui/material_ui.dart';
import 'package:than_pdf_engine/core/high_level_api/multi_worker/pdf_multi_worker.dart';
import 'package:than_pdf_engine_example/my_page.dart';
import 'package:than_pkg/than_pkg.dart' show ThanPkg;

void main() {
  runApp(MaterialApp(theme: ThemeData.light(), home: const MyApp()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: _content(), floatingActionButton: button());
  }

  final mt = MultiWorker();
  final path = '/home/thancoder/Documents/PDF';

  Widget button() {
    return Column(
      mainAxisSize: .min,
      children: [
        FloatingActionButton(
          heroTag: 'Init',
          onPressed: () async {
            try {
              if (!await ThanPkg.platform.isStoragePermissionGranted()) {
                await ThanPkg.platform.requestStoragePermission();
              }

              await mt.init();
              // final pdfOpRs = await mt.openPdf(
              //   '$path/Lord of the Mysteries-ch-1-310.pdf',
              // );
              // pdfOpRs.onResult(onErr: print, onOk: print);

              // final pdf2OpRs = await mt.openPdf('$path/openclaw-book.pdf');
              // pdf2OpRs.onResult(onErr: print, onOk: print);

              final pdf1Res = await mt.openedPdfs;
              pdf1Res.onResult(onErr: print, onOk: print);

              final closeRes = await mt.closePdf(2);
              closeRes.onResult(onErr: print, onOk: print);

              final pdfRes = await mt.openedPdfs;
              pdfRes.onResult(onErr: print, onOk: print);

              final pagesRes = await mt.getPageCount(3);
              pagesRes.onResult(onErr: print, onOk: print);

              // gen pdf
              // final genRes = await mt.generate(
              //   '$path/Lord of the Mysteries-ch-1-310.pdf',
              //   outPath: '$path/gen.jpg',
              // );
              // genRes.onResult(onErr: print, onOk: print);
            } catch (e) {
              debugPrint(e.toString());
            }
          },
        ),
        FloatingActionButton(
          heroTag: 'dispose',
          onPressed: () async {
            final res = await mt.dispose();
            res.onResult(onErr: print, onOk: print);
          },
          child: Text('Dispose'),
        ),
      ],
    );
  }

  final _pdfPath = '/home/thancoder/Documents/PDF';

  Center _content() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton(
            child: Text('Test'),
            onPressed: () => goPage(
              '$_pdfPath/HarryPotter_or_Hogwartsရဲ့မှော်ပညာလောကထဲကJohnရဲ့စွန့်စားခန်းများ.pdf',
            ),
          ),
          TextButton(
            child: Text('Test 1'),
            onPressed: () =>
                goPage('$_pdfPath/Lord of the Mysteries-ch-1-310.pdf'),
          ),
          TextButton(
            child: Text('Test 2'),
            onPressed: () => goPage(
              '$_pdfPath/money-spent-in-the-land-of-the-dead-1691980896921.pdf',
            ),
          ),
          TextButton(
            child: Text('Test 3'),
            onPressed: () => goPage('$_pdfPath/test3.pdf'),
          ),
          TextButton(
            onPressed: () => goPage('/storage/emulated/0/ts.pdf'),
            child: Text('Android Small Pdf'),
          ),
          TextButton(
            onPressed: () => goPage('/storage/emulated/0/test2.pdf'),
            child: Text('Android Big Pdf'),
          ),
        ],
      ),
    );
  }

  void goPage(String path) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MyPage(path: path)),
    );
  }
}
