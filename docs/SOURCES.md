# ComiFountain sources

Generated from `SourceCatalog.java`. Every site from the ImperialReaderApp reference and from the ComiFountain specs is registered, except video sites.

**How sources are used.** Search is global and streaming-style: every enabled source is queried at once and the answers are
merged so each work appears once. Inside a title, every source that carries it is listed per episode (like choosing a server),
including sources that lack that episode (greyed out), so you can pick the one with the translation you want.

**Honesty note.** Native API sources (MangaDex, Comick, AllManga) follow documented/known APIs. WordPress and Generic
sources were written without access to the live sites from the build environment: expect some to need fixes, and some
(JavaScript-rendered, Cloudflare-protected or token-protected sites such as MangaFire) may never work with plain HTTP.
Failures appear as "unavailable" in search and never break the other sources.

## Native sources (10)

Dedicated Java implementations.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| AllManga | https://allmanga.to | GraphQL | manga |  |
| MangaDex | https://mangadex.org | Official API | manga |  |
| MangaRead | https://www.mangaread.org | Madara scraper | manga |  |
| MangaPuma | https://mangapuma.com | HTML scraper | manga |  |
| RavenScans | https://ravenscans.com | ts_reader parser | manga |  |
| Comick | https://comick.live | JSON API | manga |  |
| nhentai.xxx | https://nhentai.xxx | Gallery layout parser | gallery | yes |
| imhentai.xxx | https://imhentai.xxx | Gallery layout parser | gallery | yes |
| Cyrisia | https://cyrisia.com | Catalog JSON + text chapters | novel |  |
| Witch Cult Translations | https://witchculttranslation.com | Re:Zero arcs | novel |  |

## WordPress sources (22)

One shared engine (`WpEngineSource`) that detects Madara vs MangaThemesia on first use.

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
| AllPornComic | https://allporncomic.com | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |

## Generic HTML sources (31)

`GenericHtmlSource`: heuristic parser driven by a search URL template. Experimental.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| QiManga | https://qimanga.com | Generic HTML engine, experimental | manga |  |
| WEBTOON | https://www.webtoons.com | Generic HTML engine, experimental | manga |  |
| MangaK | https://mangak.io | Generic HTML engine, experimental | manga |  |
| MangaKatana | https://mangakatana.com | Generic HTML engine, experimental | manga |  |
| MangaPill | https://mangapill.com | Generic HTML engine, experimental | manga |  |
| MangaFreak | https://ww3.mangafreak.me | Generic HTML engine, experimental | manga |  |
| MangaBuddy | https://mangabuddy.com | Generic HTML engine, experimental | manga |  |
| MangaTown | https://m.mangatown.com | Generic HTML engine, experimental | manga |  |
| MangaBerri | https://mangaberri.com | Generic HTML engine, experimental | manga |  |
| MangaDot | https://mangadot.net | Generic HTML engine, experimental | manga |  |
| MangaBall | https://mangaball.com | Generic HTML engine, experimental | manga |  |
| Atsumaru | https://atsu.moe | Generic HTML engine, experimental | manga |  |
| Toonkotsu | https://toonkotsu.com | Generic HTML engine, experimental | manga |  |
| Tapas | https://tapas.io | Generic HTML engine, experimental | manga |  |
| ReadComicsOnline | https://readcomicsonline.ru | Generic HTML engine, experimental | manga |  |
| MangaFire | https://mangafire.to | Generic HTML engine, experimental | manga |  |
| ManhwaFan | https://www.manhwafan.com | Generic HTML engine, experimental | manga |  |
| ManhwaZone | https://manhwazone.com | Generic HTML engine, experimental | manga |  |
| Mgeko | https://www.mgeko.cc | Generic HTML engine, experimental | manga |  |
| 9hentai.so | https://9hentai.so | Generic HTML engine, experimental | gallery | yes |
| Doujins.com | https://doujins.com | Generic HTML engine, experimental | gallery | yes |
| E-Hentai | https://e-hentai.org | Generic HTML engine, experimental | gallery | yes |
| HentaiDB | https://hentaidb.xyz | Generic HTML engine, experimental | gallery | yes |
| Hentai Cosplay | https://hentai-cosplay-xxx.com | Generic HTML engine, experimental | gallery | yes |
| Pawchive | https://pawchive.pw | Generic HTML engine, experimental | gallery | yes |
| SFM Compile | https://sfmcompile.club | Generic HTML engine, experimental | gallery | yes |
| Rule34 World | https://rule34.world | Generic HTML engine, experimental | gallery | yes |
| Rule34 Tube | https://rule34.tube | Generic HTML engine, experimental | gallery | yes |
| Baka-Tsuki | https://www.baka-tsuki.org | Generic HTML engine, experimental | novel |  |
| NovelPing | https://novelping.com | Generic HTML engine, experimental | novel |  |
| RoliaScans Novels | https://roliascan.com | Generic HTML engine, experimental | novel |  |

## Excluded (2)

Video/anime sites need a video player, which ComiFountain does not have yet.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| AnimePahe, AnimeFlixer, Anikoto, AnimeParadise, Gogoanime, AnimeStream | - | Anime streaming (needs a video player) | video |  |
| HentaiMama, HentaiPlay, MioHentai, XAnimePorn | - | Adult video sites (need a video player) | video |  |
