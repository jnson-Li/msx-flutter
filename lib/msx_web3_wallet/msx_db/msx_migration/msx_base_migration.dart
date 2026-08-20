import 'package:sqflite/sqflite.dart';

abstract class MSXMigration {
  int startVersion;
  int toVersion;

  MSXMigration(this.startVersion, this.toVersion);

  Future<void> migrate(Database db);
}

class MSXMigrationUtils {
  static List<MSXMigration> migrations = [];

  static addMigration(MSXMigration migration) {
    migrations.add(migration);
  }

  static List<MSXMigration> findAMigrationList(int oldVersion, int newVersion) {
    var result = migrations.where((e) => e.startVersion >= oldVersion && e.toVersion <= newVersion);
    var targetMigrations = List<MSXMigration>.from(result);
    targetMigrations.sort((i1, i2) => i1.startVersion.compareTo(i2.startVersion));
    return targetMigrations;
  }

  static Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    List<MSXMigration> migrations = findAMigrationList(oldVersion, newVersion);
    for (var migration in migrations) {
      await migration.migrate(db);
    }
  }
}
