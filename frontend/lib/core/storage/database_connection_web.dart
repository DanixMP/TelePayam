// ignore: deprecated_member_use
import 'package:drift/web.dart';

// localStorage holds only a few megabytes, too little for cached media, so the
// database lives in IndexedDB. Existing data is moved over on first open.
WebDatabase openAppDatabase() => WebDatabase.withStorage(
  DriftWebStorage.indexedDb('university_messenger'),
);
