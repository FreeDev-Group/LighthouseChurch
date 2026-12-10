# Production deployment — 2026-12-10 (D-029)

First deployment to `https://lighthousechurchbujumbura.org/` of the site reviewed on staging. Go-ahead of the Project Coordinator on 2026-12-10 (D-029); every step ran from `development/deploy/lhc-steps.sh` through a short-lived hPanel cron job, one at a time, with `LHC_GO=D-029`. Times are UTC.

## Before

- Read-only audit (`audit-prod`, 19:14): WordPress 7.1.5 (core checksums OK), PHP 8.3.37, theme 0.1.0 (files identical to the reviewed 0.1.0), Hostinger CDN on, LiteSpeed Cache on. Plugins: Hostinger Tools, Easy Onboarding, Reach (all behind), LiteSpeed Cache, Theme Check, two Hostinger must-use plugins. Four accounts, all Administrators (see "Open points"). Pages unchanged since 2026-10-26 except `ministeres`, last edited by the temporary verification account (removed since). No posts. Site Editor: a customised `page-full-width` template (main content placed above the header) and the October footer with `[À CONFIRMER]` markers.
- Backup `backup.20261210` (19:19): folder `~/lhc-backups/20261210-191903`, `db.sql.gz` SHA-256 `9dfde68fb6e6ce0f6d96b7054263bb3bb81596768f6515d77d1cfbd00e21497b`, `files.tar.gz` SHA-256 `b94480eb07132885ff9fdcc6d12cbed121ab6297a4b3805126e119dce671d587`; exit 0, gzip OK, 21 of 21 tables, 6,260 files.
- `prod-pre` (19:23): printed the Site Editor customisations; a temporary file showed that PHP receives the visitor's own address behind the CDN (`REMOTE_ADDR` = `X-Forwarded-For` = `X-Real-IP`). The file was removed.

## Steps

| Time | Step | Result |
|---|---|---|
| 19:28 | `theme-git` | Theme 0.1.4, 38 files match `theme-0.1.4.sha256`; previous theme kept in `~/lhc-ops/theme-backup-20261210-192805`. |
| 19:33 | `template-reset.2` | Customised `page-full-width` template (ID 59) deleted so the theme file applies; its content saved in `~/lhc-ops/template-page-full-width-59-20261210-193305.html`. (The first run, `template-reset`, changed nothing: WP-CLI does not trash templates.) |
| 19:34 | `site` with `LHC_FORCE=accueil,ministeres` | 51 photos and illustrations added (IDs 62–112), logo (ID 113), the nine pages replaced (WordPress keeps the previous content as revisions), "Menu principal" without Donner, header (ID 124), footer (ID 53), additional CSS. All pages 200. |
| 19:37 | `posts` | Four presentations of TGC Africa articles (IDs 127–130), category Ressources. |
| 19:40 | `harden` | `.htaccess` security blocks, `wp-content/uploads/.htaccess`, `DISALLOW_FILE_EDIT`, `wp-config.php` 600, Hostinger plugins updated (Easy Onboarding 3.0.10, Reach 1.8.14, Hostinger Tools 3.0.85) and automatic updates on for all five plugins, comments held for moderation, Twenty Twenty-Three and Twenty Twenty-Four deleted. |
| 19:41 | Hostinger cache clear (server and CDN) | Accepted. |
| 19:50 | `theme-git.2` | Theme 0.1.5 (failed-login counters stored as options), 38 files match `theme-0.1.5.sha256`; previous theme kept in `~/lhc-ops/theme-backup-20261210-195005`. |
| 20:03 | `harden-check.3` with `LHC_LOGIN_TEST=1` | See checks. |
| 20:04 | Hostinger cache clear | Accepted. No cron job left. |

## Checks after the deployment

- All pages, the four articles, `wp-login.php`: 200. `/wp-admin/` 302 to the login.
- `xmlrpc.php`, `readme.html`, `license.txt`, `wp-config-sample.php`: 403. REST user list 403 for visitors; `?author=1` redirected to the home page.
- A test PHP file in `uploads`: 403, not executed, removed; images in `uploads` 200.
- Failed logins from the server's fixed address: five neutral errors, then the lockout message. (Tests from the Claude Code session cannot show the lockout on either site: the session's outgoing address changes from one request to the next.)
- Headers: HSTS, nosniff, Referrer-Policy, X-Frame-Options, Permissions-Policy and the minimal Content-Security-Policy present; no `X-Powered-By`, no generator tag.
- Browser checks from the session: behaviour 17 of 18 (the remaining one is again the Hostinger Reach script, blocked by the session's network); axe-core WCAG 2.2 AA: no violation on ten pages, desktop and mobile; homepage, Actualités, Galerie, Contact checked visually on desktop and mobile.

## How to undo

- Theme: move `~/lhc-ops/theme-backup-20261210-192805` (0.1.0) back to `wp-content/themes/lighthouse-church`.
- Pages: each page keeps its previous content as a revision (Pages › page › Revisions).
- `.htaccess`: the previous root file is in `~/lhc-ops/harden-<time>/`; delete `wp-content/uploads/.htaccess`.
- Everything: restore `backup.20261210` with the procedure of `Doc/deployment/backup-and-restore.md`.

## Open points

- **Accounts:** the four production accounts (`admin` and the three team members) are all Administrators. Proposal: Editor role for the team members and a personal Administrator account for Salomon instead of the shared `admin` login. Not changed: needs the Project Coordinator's decision.
- **Theme Check** plugin is active on production (a development tool); proposal: deactivate it.
- Phone number +00 900000009 kept by decision (D-023) until the validated number is supplied.
- Off-Hostinger backup copy (P-009), two-factor authentication (D-006), WordPress 7.2.
