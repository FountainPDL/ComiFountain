# ComiFountain sources

Generated from `SourceCatalog.java`. Every site found in the ImperialReaderApp reference is listed here with its status.

**How sources are used.** Search is global: every enabled source is queried at once and the answers are merged so each
work appears once, with a "N sources" badge. Inside a title you pick the source (like choosing a server), per title or per chapter.

**Honesty note.** Sources marked *WordPress* and the gallery/novel scrapers were written from the site structure
without being run against the live sites from the build environment. Treat them as untested until you open them on a device.

## Native sources (9)

Dedicated Java implementations.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| AllManga | https://allmanga.to | GraphQL | manga |  |
| MangaDex | https://mangadex.org | Official API | manga |  |
| MangaRead | https://www.mangaread.org | Madara scraper | manga |  |
| MangaPuma | https://mangapuma.com | HTML scraper | manga |  |
| RavenScans | https://ravenscans.com | ts_reader parser | manga |  |
| nhentai.xxx | https://nhentai.xxx | Gallery layout parser | gallery | yes |
| imhentai.xxx | https://imhentai.xxx | Gallery layout parser | gallery | yes |
| Cyrisia | https://cyrisia.com | Catalog JSON + text chapters | novel |  |
| Witch Cult Translations | https://witchculttranslation.com | Re:Zero arcs | novel |  |

## WordPress sources (21)

Share one engine (`WpEngineSource`) that detects Madara vs MangaThemesia on first use.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| Toonily | https://toonily.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| KingOfShojo | https://kingofshojo.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| Cocomic | https://cocomic.co | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| RokariComics | https://rokaricomics.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| ManhwaRead | https://manhwaread.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| TritiniaScans | https://tritinia.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| VortexScans | https://vortexscans.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| ThunderScans | https://en-thunderscans.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| OceComic | https://ocecomic.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| RoliaScans | https://roliascan.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| DrakeComic | https://drakecomic.net | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| PhiliaScans | https://philiascans.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| StoneScape | https://stonescape.xyz | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| DemonicScans | https://demonicscans.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| AsuraScans | https://asurascans.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| ManhuaUS | https://manhuaus.com | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| ManhwaHub | https://manhwahub.to | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| Manhwa18 | https://manhwa18.cc | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| Hentara | https://hentara.com | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| Manga18 ME | https://manga18.me | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| NightScan | https://www.nightscan.net | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |

## Pending (33)

Listed but not implemented yet (need a custom scraper or JS-rendered pages).

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| Comick | https://comick.live | JSON API (rate limited) | manga |  |
| QiManga | https://qimanga.com | JSON API | manga |  |
| WEBTOON | https://www.webtoons.com | Own HTML + mobile API | manga |  |
| MangaK | https://mangak.io | JSON API | manga |  |
| MangaKatana | https://mangakatana.com | Own HTML | manga |  |
| MangaPill | https://mangapill.com | Own HTML | manga |  |
| MangaFreak | https://ww3.mangafreak.me | Own HTML | manga |  |
| MangaBuddy | https://mangabuddy.com | Own HTML | manga |  |
| MangaTown | https://m.mangatown.com | Own HTML | manga |  |
| MangaBerri | https://mangaberri.com | Own HTML | manga |  |
| MangaDot | https://mangadot.net | Own HTML/API | manga |  |
| MangaBall | https://mangaball.com | Own API | manga |  |
| Atsumaru | https://atsu.moe | Own API + CDN | manga |  |
| Toonkotsu | https://toonkotsu.com | Own HTML | manga |  |
| Tapas | https://tapas.io | Own HTML | manga |  |
| ReadComicsOnline | https://readcomicsonline.ru | Western comics, own HTML | manga |  |
| MangaFire | https://mangafire.to | Own HTML + token-protected pages | manga |  |
| ManhwaFan | https://www.manhwafan.com | Own HTML | manga |  |
| ManhwaZone | https://manhwazone.com | Own HTML | manga |  |
| Mgeko | https://www.mgeko.cc | Own HTML | manga |  |
| 9hentai.so | https://9hentai.so | Own JSON API | gallery | yes |
| Doujins.com | https://doujins.com | Own HTML | gallery | yes |
| E-Hentai | https://e-hentai.org | Own HTML + image servers | gallery | yes |
| HentaiDB | https://hentaidb.xyz | Own HTML | gallery | yes |
| AllPornComic | https://allporncomic.com | Madara variant (path /comic) | gallery | yes |
| Hentai Cosplay | https://hentai-cosplay-xxx.com | Photo galleries | gallery | yes |
| Pawchive | https://pawchive.pw | Own API | gallery | yes |
| SFM Compile | https://sfmcompile.club | Own HTML | gallery | yes |
| Rule34 World | https://rule34.world | Own API/CDN | gallery | yes |
| Rule34 Tube | https://rule34.tube | Own HTML | gallery | yes |
| Baka-Tsuki | https://www.baka-tsuki.org | MediaWiki parser | novel |  |
| NovelPing | https://novelping.com | Own HTML | novel |  |
| RoliaScans Novels | https://roliascan.com | Own HTML | novel |  |

## Excluded (2)

Video/anime sources need a video player, which ComiFountain does not have.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| AnimePahe, AnimeFlixer, Anikoto, AnimeParadise, Gogoanime, AnimeStream | - | Anime streaming (needs a video player) | video |  |
| HentaiMama, HentaiPlay, MioHentai, XAnimePorn | - | Adult video sites (need a video player) | video |  |

