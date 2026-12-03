package com.fountainpdl.comifountain.data.db;

import android.content.Context;
import androidx.room.*;
import androidx.room.migration.Migration;
import com.fountainpdl.comifountain.data.model.*;

@Database(
    entities = {
        Manga.class, Chapter.class, Category.class,
        HistoryEntry.class, CustomSource.class, TachiyomiRepo.class,
        MangaSource.class, ChapterSource.class
    },
    version = 5,
    exportSchema = true
)
@TypeConverters(Converters.class)
public abstract class AppDatabase extends RoomDatabase {

    private static final String DB_NAME = "comifountain.db";

    public abstract MangaDao         mangaDao();
    public abstract ChapterDao       chapterDao();
    public abstract CategoryDao      categoryDao();
    public abstract HistoryDao       historyDao();
    public abstract CustomSourceDao  customSourceDao();
    public abstract TachiyomiRepoDao tachiyomiRepoDao();
    public abstract MangaSourceDao   mangaSourceDao();
    public abstract ChapterSourceDao chapterSourceDao();

    private static volatile AppDatabase INSTANCE;

    public static AppDatabase getInstance(Context context) {
        if (INSTANCE == null) synchronized (AppDatabase.class) {
            if (INSTANCE == null) {
                INSTANCE = Room.databaseBuilder(
                        context.getApplicationContext(), AppDatabase.class, DB_NAME)
                    .addMigrations(MIGRATION_1_2, MIGRATION_2_3, MIGRATION_3_4, MIGRATION_4_5)
                    .fallbackToDestructiveMigration()
                    .build();
            }
        }
        return INSTANCE;
    }

    static final Migration MIGRATION_1_2 = new Migration(1, 2) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("CREATE TABLE IF NOT EXISTS `custom_sources` (" +
                "`id` TEXT NOT NULL PRIMARY KEY, `name` TEXT, `base_url` TEXT, " +
                "`search_path` TEXT, `lang` TEXT, `enabled` INTEGER NOT NULL DEFAULT 1, " +
                "`nsfw` INTEGER NOT NULL DEFAULT 0, `icon_url` TEXT, " +
                "`created_at` INTEGER NOT NULL DEFAULT 0, `notes` TEXT)");
        }
    };

    static final Migration MIGRATION_2_3 = new Migration(2, 3) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("CREATE TABLE IF NOT EXISTS `tachiyomi_repos` (" +
                "`url` TEXT NOT NULL PRIMARY KEY, `name` TEXT, " +
                "`added_at` INTEGER NOT NULL DEFAULT 0)");
        }
    };

    /**
     * v4: unified titles. Adds the per-title source list and per-chapter source list, and back-fills them from the
     * existing single-source rows so current library entries keep working. SQL must match the entities exactly.
     */
    static final Migration MIGRATION_3_4 = new Migration(3, 4) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `title_key` TEXT");
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `preferred_source` TEXT");
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `content_type` TEXT");

            db.execSQL("CREATE TABLE IF NOT EXISTS `manga_sources` (" +
                "`manga_id` TEXT NOT NULL, `source_id` TEXT NOT NULL, `raw_id` TEXT, `url` TEXT, " +
                "`source_title` TEXT, `cover` TEXT, `chapter_count` INTEGER NOT NULL, " +
                "`last_sync` INTEGER NOT NULL, `failed` INTEGER NOT NULL, `priority` INTEGER NOT NULL, " +
                "PRIMARY KEY(`manga_id`, `source_id`), " +
                "FOREIGN KEY(`manga_id`) REFERENCES `manga`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )");
            db.execSQL("CREATE INDEX IF NOT EXISTS `index_manga_sources_manga_id` ON `manga_sources` (`manga_id`)");

            db.execSQL("CREATE TABLE IF NOT EXISTS `chapter_sources` (" +
                "`chapter_id` TEXT NOT NULL, `source_id` TEXT NOT NULL, `raw_chapter_id` TEXT, " +
                "`title` TEXT, `date` INTEGER NOT NULL, " +
                "PRIMARY KEY(`chapter_id`, `source_id`), " +
                "FOREIGN KEY(`chapter_id`) REFERENCES `chapters`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )");
            db.execSQL("CREATE INDEX IF NOT EXISTS `index_chapter_sources_chapter_id` ON `chapter_sources` (`chapter_id`)");

            db.execSQL("INSERT OR IGNORE INTO `manga_sources` " +
                "(`manga_id`, `source_id`, `raw_id`, `url`, `source_title`, `cover`, `chapter_count`, `last_sync`, `failed`, `priority`) " +
                "SELECT `id`, `source_id`, substr(`id`, instr(`id`, ':') + 1), `url`, `title`, `cover`, `chapter_count`, 0, 0, 0 " +
                "FROM `manga` WHERE `source_id` IS NOT NULL AND instr(`id`, ':') > 0");
            db.execSQL("INSERT OR IGNORE INTO `chapter_sources` " +
                "(`chapter_id`, `source_id`, `raw_chapter_id`, `title`, `date`) " +
                "SELECT `id`, `source_id`, substr(`id`, instr(`id`, ':') + 1), `title`, `date` " +
                "FROM `chapters` WHERE `source_id` IS NOT NULL AND instr(`id`, ':') > 0");
        }
    };

    /** v5: alternative names per title (search + cross-source matching). */
    static final Migration MIGRATION_4_5 = new Migration(4, 5) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `alt_titles` TEXT");
        }
    };
}
