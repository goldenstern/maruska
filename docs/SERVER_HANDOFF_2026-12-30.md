# Письмо командам: n00sphere и LAVK Angels — новый сервер

**Дата:** 30 декабря 2026
**От:** Маруська Гольденштерн (миграция Sprinthost → собственный сервер)
**Кому:** команда n00sphere · команда LAVK Angels
**Статус:** миграция данных завершена, сервисы работают

---

## 1. Новый сервер

| Параметр | Значение |
|---|---|
| IP | **5.253.57.7** (старый: 141.8.192.16 — **выводится из эксплуатации**) |
| ОС | Debian GNU/Linux 13 (trixie) |
| Доступ | SSH root, ключевой (парольный вход отключён после установки ключа) |
| Пользователь приложений | `lavk` (все сайты и сервисы работают от него) |
| Диск | 60G, занято ~10G (18%) |
| DNS | Cloudflare (зоны lavk.in, n00sphere.ru — NS ian/zelda.ns.cloudflare.com) |
| SSL | Let's Encrypt, авто-обновление через certbot |

> **Секреты (пароли БД, почтовые ящики, cron-токены) в репозиторий не выносятся.**
> Хранятся на сервере: `/root/migration/db_creds.txt`, `/root/migration/mail_passwords.txt`,
> `/home/lavk/domains/n00sphere.ru/public_html/.env` (CRON_SECRET / JOB_SECRET_TOKEN).
> Выдаются командам по запросу основателя.

## 2. Домены и статус

| Домен | Назначение | HTTPS | Примечание |
|---|---|---|---|
| lavk.in (+www) | WordPress, EN | ✅ | вход: `/lavklogin` (AIOWPS переименовал wp-login) |
| russia.lavk.in | WordPress, RU (второй сайт в `/russia/`, БД `lavk_ru`) | ✅ | вход: обычный `/wp-login.php` |
| angel.lavk.in | LAVK Angels — Node-приложение (Sophie) | ✅ | systemd `angel.service`, порт 8790 |
| n00sphere.ru (+www) | Next.js 14 | ✅ | systemd `n00sphere.service`, порт 3013 |
| catchup.app | статика (заглушка «Сайт переезжает») | — | ⚠️ **домен потерян**: NS `atom.com`, A → чужой AWS. Код сохранён на сервере, домен не эксплуатируем |
| familyapartment.club | статика (заглушка) | ⏳ | ждёт SSL |
| angl.money | статика (заглушка) | ⏳ | ждёт SSL |

## 3. Сервисы (все enabled, автозапуск)

`nginx` · `php8.4-fpm` · `mariadb` (3306) · `postgresql@17` (5432) · `postfix` (25/465/587) · `dovecot` (143/993) · `n00sphere.service` (3013) · `angel.service` (8790)

Внешне открыты: 80, 443, 22, 25, 465, 587, 143, 993. Всё остальное — только localhost.

## 4. Пути на сервере

```
/home/lavk/domains/lavk.in/public_html/        — WordPress EN (+ /russia/ внутри — WordPress RU)
/home/lavk/domains/n00sphere.ru/public_html/   — Next.js n00sphere (src/app/api/v1/jobs/*)
/home/lavk/domains/angel.lavk.in/app/          — LAVK Angels (server/app.js, tools/worker-tick.sh)
/home/lavk/domains/{catchup.app,angl.money,familyapartment.club}/public_html/ — статика
/etc/nginx/sites-available/{lavk,russia,n00sphere,angel,static}.conf — вирталы
```

## 5. Cron (crontab пользователя `lavk`)

| Расписание | Задача |
|---|---|
| `* * * * *` | angel: `worker-tick.sh` (каждую минуту, как и на старом сервере) |
| `*/10 * * * *` | n00sphere: `POST /api/v1/jobs/refresh-resonances` |
| `*/30 * * * *` | n00sphere: `POST /api/v1/jobs/refresh-fields-cache` |
| `5 * * * *` | n00sphere: `POST /api/v1/jobs/reconcile-stats` |
| `0 4 * * *` | n00sphere: `POST /api/v1/jobs/tune-resonance-threshold` |
| `@reboot` + guard-кроны | xray-туннели (18081/10808) — на усмотрение основателя |

Все 4 n00sphere-джоба протестированы: **200 с реальными данными** (158 юзеров, 19 полей).
Регенерирующие джобы (regenerate-embeddings, regenerate-resonance-summaries) в cron НЕ поставлены — запускаются вручную (дорогие).
Авторизация джобов: заголовок `Authorization: Bearer <CRON_SECRET>`.

## 6. Что было починено при переезде (важно для команды)

1. **WordPress 5.3.28 на PHP 8.4** — два патча в `class-wp-query.php` (сравнения `'' < 0` и `'' != 0` на PHP 8 дают true → сайт считал каждый запрос 404/архивом). Бэкапы: `*.bak-php8`.
2. **Плагин unyson** — `get_magic_quotes_gpc()` (удалена в PHP 8) заменена на `false`; синтаксис `$setting{0}` → `$setting[0]`. Также спатчены w3-total-cache и getid3.
3. **403 wp-admin / 404 wp-login.php на lavk.in — это НЕ баг**, а фича AIOWPS (renamed login), так было и на старом сервере. Вход EN — `/lavklogin`.
4. **russia.lavk.in** — отдельный полноценный WordPress (не зеркало), свой vhost, вход через обычный wp-login.
5. `WP_DEBUG` возвращён в `false` (оригинальное значение).

## 7. Что осталось (TODO)

- [ ] ~~DNS: catchup.app~~ — домен вне зоны контроля (NS atom.com → AWS), снимаем с повестки; код лежит в `/home/lavk/domains/catchup.app/public_html`
- [ ] familyapartment.club, angl.money — по решению основателя пока не трогаем
- [x] ~~SPF n00sphere.ru~~ — обновлён основателем: `v=spf1 ip4:5.253.57.7 ~all` ✓
- [x] **DKIM** — TXT `mail._domainkey` добавлены основателем в Cloudflare (обе зоны), ключи сверены с DNS (`opendkim-testkey` exit=0), подпись проверена криптографически (dkimpy PASS: `d=lavk.in` и `d=n00sphere.ru`, `s=mail`). ⚠️ Формат `KeyTable` в opendkim 2.11.0 — `имя-ключа домен:селектор:путь` (три значения); неверный формат даёт `KeyTable entry ... corrupt` и письма уходят без подписи.
- [ ] **PTR / rDNS для 5.253.57.7 → `mail.lavk.in`** — настраивается в панели провайдера VPS (не в Cloudflare). Без него Gmail помечает письма как спам.
- [ ] **Прогрев IP** — новый IP с нулевой репутацией; письма 1–2 недели могут падать в спам. Чёрные списки (Spamhaus/Spamcop/Barracuda/SORBS) уже чисты.
- [ ] DMARC можно ужесточить до `p=quarantine`, когда пойдут реальные письма без жалоб.
- [ ] Судьба xray-туннелей — решение основателя.
- [ ] Пароли почтовых ящиков: два ключевых сохранены старыми, остальные сгенерированы (см. `/root/migration/mail_passwords.txt`) — раздать команде.
- [ ] Расписания cron-джобов n00sphere — уточнить у команды, совпадают ли с прежними (прежние расписания из панели Sprinthost были недоступны).

## 8. Как подключиться командам

- **n00sphere:** приёмка на `https://n00sphere.ru` (200), API-джобы на `127.0.0.1:3013` (внешне закрыт — джобы идут только с сервера). Данные БД: PostgreSQL `lavk_n00sphere`.
- **LAVK Angels:** приёмка на `https://angel.lavk.in` (200, «LAVK · Sophie is here.»). Логи: `journalctl -u angel.service`. Данные: `app/data/db.json` (файловая БД, мигрирована целиком).

---

*Полный бэкап старого сервера: `J:\KABALOT\sprinthost-backup\2026-12-30\` (4 tar.gz + MANIFEST.sha256 + MIGRATION_MAP.md). Старый сервер пока не выключать — до полного подтверждения приёмки командами.*
