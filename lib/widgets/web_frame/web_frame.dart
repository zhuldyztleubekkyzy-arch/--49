// Веб-нұсқада (PWA) бейнені iframe арқылы көрсету.
// Android/iOS қосымшасында WebView қолданылады, бұл виджет тек вебте шақырылады.
export 'web_frame_stub.dart' if (dart.library.js_interop) 'web_frame_web.dart';
