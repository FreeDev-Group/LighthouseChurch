#!/bin/bash
# LightHouse Church operations on the Hostinger server, one or more steps per run.
#
#   LHC_SITE=prod|staging LHC_REF=<commit SHA> bash lhc-steps.sh <step> [<step> ...]
#
# LHC_SITE chooses the WordPress installation; there is no default, so a command can never reach
# production by omission. LHC_REF is the commit (7 to 40 hex characters) whose repository files are used.
# Started from a short-lived hPanel cron job (commands are limited to 255 characters), for example:
#   1st job: curl -sSf -o /home/u628308143/lhc-ops/lhc-steps.sh <raw URL of this file at LHC_REF>
#   2nd job: LHC_SITE=staging LHC_REF=<sha> bash /home/u628308143/lhc-ops/lhc-steps.sh inventory
# One simple command per job: hPanel only logs the last command, a "%" ends the command (crontab), and
# the API firewall refuses commands such as "; curl".
# A finished step only prints its log again, so the cron job can fire more than once safely. A failed step
# stops the run and stays failed: re-run it under a new name ("backup.2" runs "backup" with a new log).
# Steps are listed in the case statement below (see Doc/deployment/).
export PATH="$PATH:/usr/local/bin:/usr/bin:/bin"
PROD_DOMAIN="lighthousechurchbujumbura.org"; STAGING_DOMAIN="staging.lighthousechurchbujumbura.org"
PROD_WP="$HOME/domains/$PROD_DOMAIN/public_html"
case "$LHC_SITE" in
prod)    WP="$PROD_WP"; URL="https://$PROD_DOMAIN"; S="$HOME/lhc-ops"; BK="$HOME/lhc-backups" ;;
staging) WP="$HOME/domains/$STAGING_DOMAIN/public_html"; URL="https://$STAGING_DOMAIN"; S="$HOME/lhc-ops-staging"; BK="$HOME/lhc-backups-staging" ;;
*) echo "refused: set LHC_SITE=prod or LHC_SITE=staging"; exit 1 ;;
esac
[[ "$LHC_REF" =~ ^[0-9a-f]{7,40}$ ]] || { echo "refused: set LHC_REF to a commit SHA"; exit 1; }
[ $# -gt 0 ] || { echo "usage: LHC_SITE=prod|staging LHC_REF=<sha> bash lhc-steps.sh <step> ..."; exit 1; }
SRC="https://raw.githubusercontent.com/FreeDev-Group/LighthouseChurch/$LHC_REF"
SRC_DEPLOY="$SRC/development/deploy"
UA="LighthouseChurchBujumbura/1.0 (https://lighthousechurchbujumbura.org; website setup)"
PAGES="01-accueil 02-a-propos 03-ministeres 04-evenements 05-ressources 06-actualites 07-galerie 08-donner 09-contact 10-mentions-legales 11-confidentialite"
MEDIA="aube-lac bible-lumiere chemin communaute culte enfants etude lampe louange mosaique phare-nuit priere ville-collines photo-bible photo-bible-ouverte photo-bougie photo-bougies photo-bujumbura photo-chemin photo-communaute photo-culte photo-enfants photo-etude photo-etude-groupe photo-lac photo-louange photo-phare photo-priere photo-predication photo-enseignement photo-grandir accueil-phare-coucher accueil-bras-leves accueil-phare-soleil accueil-bible-tasse accueil-lac galerie-culte galerie-louange galerie-musique galerie-etude galerie-priere galerie-formation galerie-enfants galerie-jeunes galerie-pique-nique galerie-repas galerie-convivialite galerie-lac galerie-veillee galerie-recueillement galerie-mission"  # Doc/content/media/*.jpg
POSTS="01-psaume-73 02-proverbes-18-21 03-leader-spirituel 04-reforme-lecture-bible"  # Doc/content/posts/*.html
SLUGS="accueil a-propos ministeres evenements ressources actualites galerie donner contact"
# Reference theme ZIP 0.1.0 (CI run 2, commit 752833c), kept on the server by the production "theme" step.
THEME_ZIP="$HOME/lhc-ops/work/a/lighthouse-church-0.1.0.zip"
THEME_SHA="289ef6a5fd505e1eaa01b2e7674dc481c0279e025482d5f895da72148a489afa"
# Staging HTTP login (not a WordPress account): the hash next to the document root, the plain value in a private file.
HTPASSWD="$(dirname "$WP")/.htpasswd"; HTLOGIN="$HOME/lhc-secrets/staging-http-login.txt"
# Staging Editor accounts of the mentees (#10 to #12): <production user ID>:<staging login>:<display name>.
# Only the e-mail address is taken from the production account; nothing else is copied.
STAGING_EDITORS="4:yusse:Yusse 2:alain:Alain 3:david:David"

w() { wp --path="$WP" --skip-themes=lighthouse-church "$@"; }
wprod() { wp --path="$PROD_WP" --skip-themes=lighthouse-church --skip-plugins "$@"; }  # read-only use only

# Guard: the staging paths, database and address must never be those of production.
if [ "$LHC_SITE" = staging ]; then
  case "$(readlink -m "$WP")/" in "$(readlink -m "$PROD_WP")"/*) echo "refused: staging path inside production"; exit 1 ;; esac
  if [ -f "$WP/wp-config.php" ]; then
    [ "$(w config get DB_NAME)" != "$(wprod config get DB_NAME)" ] || { echo "refused: staging uses the production database"; exit 1; }
    [[ "$(w option get siteurl --skip-plugins)" =~ ^https?://$STAGING_DOMAIN/?$ ]] || { echo "refused: staging siteurl is not $URL"; exit 1; }
  fi
else
  [ "$(w option get siteurl --skip-plugins)" = "$URL" ] || { echo "refused: production siteurl is not $URL"; exit 1; }
fi
prod_only() { [ "$LHC_SITE" = prod ] || { echo "refused: step $1 is for production only"; exit 1; }; }
staging_only() { [ "$LHC_SITE" = staging ] || { echo "refused: step $1 is for staging only"; exit 1; }; }
# Steps reviewed on staging that may also run on production, only with LHC_GO=D-029 (Salomon's go-ahead of
# 2026-12-10 for the first production deployment of the reviewed site) and after a production backup.
staging_or_go() {
  [ "$LHC_SITE" = staging ] && return
  [ "$LHC_GO" = D-029 ] || { echo "refused: step $1 on production needs LHC_GO=D-029"; exit 1; }
  last=$(cat "$S/last-backup" 2>/dev/null)
  [ -n "$last" ] && [ -n "$(find "$last" -maxdepth 0 -mmin -240 2>/dev/null)" ] || { echo "refused: run a production backup first (none in the last 4 hours)"; exit 1; }
  echo "production step approved (D-029), backup $last"
}
# HTTP checks: with the team login on staging (a), without on production (n).
if [ "$LHC_SITE" = staging ]; then HA=a; else HA=n; fi

fetch_pages() {
  mkdir -p "$S/pages"
  curl -sSf -o "$S/create-pages.php" "$SRC_DEPLOY/create-pages.php" || return 1
  for f in $PAGES; do curl -sSf -o "$S/pages/$f.html" "$SRC/Doc/content/pages/$f.html" || return 1; done
  sha256sum "$S/create-pages.php" "$S/pages/"*.html
}
page_id() { w eval "\$p = get_page_by_path( '$1', OBJECT, 'page' ); echo \$p ? \$p->ID : '';"; }
# HTTP status of a staging address, with the team login (a) or without it (n). Never prints the password.
http() {
  local auth=() u p
  if [ "$1" = a ]; then u=$(sed -n 's/^login=//p' "$HTLOGIN"); p=$(sed -n 's/^password=//p' "$HTLOGIN"); auth=(-K -); fi
  printf 'user = "%s:%s"\n' "$u" "$p" | curl -s -o /dev/null -w '%{http_code}' --max-time 30 "${auth[@]}" "$URL$2"
}
db_cnf() {  # private client options file for the site's own database
  local f; f=$(mktemp); chmod 600 "$f"
  printf '[client]\nuser=%s\npassword="%s"\nhost=%s\n' "$(w config get DB_USER)" "$(w config get DB_PASSWORD)" "$(w config get DB_HOST)" > "$f"
  echo "$f"
}
check_site() {  # read-only checks of the site
  echo "core: $(w core version) | theme: $(w theme list --status=active --field=name) | blog_public=$(w option get blog_public) | siteurl=$(w option get siteurl)"
  w core verify-checksums 2>&1 | tail -1
  echo "pages: $(w post list --post_type=page --post_status=publish --orderby=menu_order --order=ASC --field=post_name | tr '\n' ' ')"
  echo "front page: $(w option get show_on_front) $(w option get page_on_front) | posts page: $(w option get page_for_posts)"
  [ "$LHC_SITE" = prod ] || [ -f "$HTLOGIN" ] || { echo "no HTTP login yet: HTTP checks skipped"; return; }
  echo "HTTP without login: / $(http n /) | /wp-admin/ $(http n /wp-admin/)"
  printf 'HTTP (%s):' "$HA"; for s in / /a-propos/ /ministeres/ /evenements/ /ressources/ /actualites/ /galerie/ /donner/ /contact/ /wp-login.php; do printf ' %s %s' "$s" "$(http "$HA" "$s")"; done; echo
  echo "X-Robots-Tag: $(curl -sI --max-time 30 "$URL/" | tr -d '\r' | sed -n 's/^x-robots-tag: //Ip')"
}

mkdir -p "$S/logs"
for step in "$@"; do
log="$S/logs/$step.log"
[ -f "$S/logs/$step.done" ] && { cat "$log"; continue; }
[ -f "$S/logs/$step.failed" ] && { cat "$log"; echo "step $step failed earlier: stopped"; exit 1; }
[ -f "$S/logs/$step.running" ] && { echo "step $step already running"; exit 0; }
touch "$S/logs/$step.running"
(
echo "== $LHC_SITE $step ref $LHC_REF $(date -u +%FT%TZ)"
case "${step%.*}" in
inventory)
  whoami; wp --version; w core version; php -v | head -1
  w theme list; w plugin list
  for o in siteurl home blogname blogdescription show_on_front page_on_front page_for_posts permalink_structure blog_public WPLANG timezone_string template stylesheet default_category; do printf '%s = ' "$o"; w option get "$o"; done
  w post list --post_type=page,post,wp_navigation,attachment,wp_template,wp_template_part,wp_global_styles,wp_block --post_status=any --fields=ID,post_type,post_status,post_name,post_title,post_modified
  w user list --fields=ID,user_login,roles
  w db tables --all-tables-with-prefix
  w db size --tables --size_format=kb
  du -sh "$WP"; df -h "$HOME" | tail -1; ls -la "$(dirname "$WP")"
  if [ "$LHC_SITE" = prod ]; then
    for p in / /a-propos/ /ministeres/ /evenements/ /ressources/ /actualites/ /galerie/ /donner/ /contact/; do
      printf '%s %s %s\n' "$p" "$(curl -s -o "$S/http.tmp" -w '%{http_code} %{size_download}' --max-time 30 "$URL$p")" "$(grep -o '<title>[^<]*' "$S/http.tmp" | head -1)"
    done; rm -f "$S/http.tmp"
  else
    for h in "$STAGING_DOMAIN" "www.$STAGING_DOMAIN" "$PROD_DOMAIN"; do
      printf 'dns %s: %s' "$h" "$(getent ahosts "$h" | awk '{print $1}' | sort -u | tr '\n' ' ')"
      command -v dig >/dev/null && printf '| 8.8.8.8: %s' "$(dig +short @8.8.8.8 "$h" A "$h" AAAA | tr '\n' ' ')"; echo
    done
    curl -sSI --max-time 30 "$URL/" | tr -d '\r' | grep -iE '^(HTTP|server|platform|x-robots-tag|x-hcdn|x-cache|x-litespeed|www-authenticate|location)'
    echo | openssl s_client -connect "$STAGING_DOMAIN:443" -servername "$STAGING_DOMAIN" 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName
  fi
  ;;
users-list)
  # Read-only: accounts with e-mail addresses (output stays in the cron log, never in Git).
  w user list --fields=ID,user_login,display_name,user_email,roles,user_registered
  ;;
backup)
  set -o pipefail; umask 077
  TS=$(date -u +%Y%m%d-%H%M%S); B="$BK/$TS"; mkdir -p "$B"; chmod 700 "$BK" "$B"
  # "wp db export" needs proc_open(), disabled on this host: call mysqldump directly.
  # Credentials go to a private temporary file, never to the command line or the log.
  cnf=$(db_cnf)
  mysqldump --defaults-extra-file="$cnf" --single-transaction --no-tablespaces --add-drop-table "$(w config get DB_NAME)" > "$B/db.sql"; echo "mysqldump exit $?"
  rm -f "$cnf"; gzip -9 "$B/db.sql"
  extra=(); [ -f "$HTPASSWD" ] && extra=(.htpasswd)
  tar czf "$B/files.tar.gz" -C "$(dirname "$WP")" public_html "${extra[@]}"; echo "tar exit $?"
  (cd "$B" && sha256sum db.sql.gz files.tar.gz > SHA256SUMS)
  ls -l --time-style=full-iso "$B"; cat "$B/SHA256SUMS"
  echo "gzip test:"; gzip -t "$B/db.sql.gz" && gzip -t "$B/files.tar.gz" && echo OK
  echo "files in archive: $(tar tzf "$B/files.tar.gz" | grep -vc '/$') | files on disk: $(find "$WP" -type f | wc -l)"
  tar tzf "$B/files.tar.gz" | grep -E '^public_html/(wp-config.php|\.htaccess|wp-includes/version.php|wp-content/themes/lighthouse-church/style.css)$|^\.htpasswd$'
  echo "uploads in archive: $(tar tzf "$B/files.tar.gz" | grep -c '^public_html/wp-content/uploads/.*[^/]$')"
  echo "tables in dump: $(zcat "$B/db.sql.gz" | grep -c '^CREATE TABLE')  tables in db: $(w db tables --all-tables-with-prefix | wc -l)"
  zcat "$B/db.sql.gz" | grep -c '^INSERT INTO' | sed 's/^/INSERT statements: /'
  zcat "$B/db.sql.gz" | tail -1
  echo "$B" > "$S/last-backup"
  ;;
backups-check)
  # Read-only: every backup folder of this site, its checksums and archive integrity.
  for b in "$BK"/*/; do
    echo "## $b"; ls -l --time-style=full-iso "$b"
    [ -f "$b/SHA256SUMS" ] && (cd "$b" && sha256sum -c SHA256SUMS) || sha256sum "$b"*.gz
    for f in "$b"*.gz; do gzip -t "$f" && echo "gzip OK $(basename "$f")"; done
  done
  ls -ld "$BK" "$BK"/*; df -h "$HOME" | tail -1; du -sh "$BK"
  echo "## reference theme ZIP"; if [ -f "$THEME_ZIP" ]; then sha256sum "$THEME_ZIP"; else echo "not on the server (use theme-copy)"; fi
  ;;
theme)
  # Installs the reference ZIP 0.1.0 kept on the server, only if its checksum matches.
  staging_only "$step"
  [ -f "$THEME_ZIP" ] || { echo "missing $THEME_ZIP"; exit 1; }
  sum=$(sha256sum "$THEME_ZIP" | cut -d' ' -f1); echo "sha256 $sum"
  [ "$sum" = "$THEME_SHA" ] || { echo "CHECKSUM MISMATCH: not installed"; exit 1; }
  echo "checksum matches the reference"
  w theme install "$THEME_ZIP"
  w theme list
  ;;
theme-git)
  # Staging only: installs the theme of LHC_REF (development/lighthouse-church, without README.md and dotfiles,
  # as in the ZIP) after checking every file against development/deploy/theme-<version>.sha256 of the same commit.
  # The previous theme folder is kept in $S/theme-backup-<time> (restore: move it back).
  staging_or_go "$step"; [[ "$LHC_REF" =~ ^[0-9a-f]{40}$ ]] || { echo "refused: use the full commit SHA"; exit 1; }
  T=$(mktemp -d); dst="$WP/wp-content/themes/lighthouse-church"
  curl -sSfL -o "$T/src.tar.gz" "https://codeload.github.com/FreeDev-Group/LighthouseChurch/tar.gz/$LHC_REF" || exit 1
  tar xzf "$T/src.tar.gz" -C "$T" || exit 1
  new=$(find "$T" -maxdepth 3 -type d -path '*/development/lighthouse-church' | head -1); [ -d "$new" ] || { echo "theme not found"; exit 1; }
  rm -f "$new/README.md"; find "$new" -name '.*' -prune -exec rm -rf {} +
  ver=$(sed -n 's/^Version: *//p' "$new/style.css"); echo "theme version $ver"
  curl -sSf -o "$T/sums" "$SRC_DEPLOY/theme-$ver.sha256" || exit 1
  (cd "$new" && sha256sum --quiet -c "$T/sums") || { echo "checksum mismatch: not installed"; exit 1; }
  [ "$(cd "$new" && find . -type f | wc -l)" = "$(wc -l < "$T/sums")" ] || { echo "file count differs: not installed"; exit 1; }
  echo "all $(wc -l < "$T/sums") files match theme-$ver.sha256"
  bak="$S/theme-backup-$(date -u +%Y%m%d-%H%M%S)"; cp -a "$dst" "$bak" && echo "previous theme kept in $bak"
  rm -rf "$dst.new" && cp -a "$new" "$dst.new" && mv "$dst" "$dst.old" && mv "$dst.new" "$dst" && rm -rf "$dst.old"
  (cd "$dst" && sha256sum --quiet -c "$T/sums") && echo "installed theme verified"
  rm -rf "$T"; w litespeed-purge all 2>/dev/null || true; w cache flush
  w theme list
  ;;
theme-copy)
  # Staging only, when the reference ZIP is no longer on the server: copies the theme folder deployed on
  # production (read-only there) after checking every file against theme-0.1.0.sha256, the 36 files of the
  # reference ZIP 0.1.0 (commit 752833c). The copy is checked again before it is used.
  staging_only "$step"
  curl -sSf -o "$S/theme-0.1.0.sha256" "$SRC_DEPLOY/theme-0.1.0.sha256" || exit 1
  src="$PROD_WP/wp-content/themes/lighthouse-church"; dst="$WP/wp-content/themes/lighthouse-church"
  [ -e "$dst" ] && { echo "$dst already exists: not changed"; exit 1; }
  (cd "$src" && sha256sum --quiet -c "$S/theme-0.1.0.sha256") || { echo "production theme differs from 0.1.0: not copied"; exit 1; }
  echo "production theme: $(cd "$src" && find . -type f | wc -l) files, all $(wc -l < "$S/theme-0.1.0.sha256") match 0.1.0"
  cp -R "$src" "$dst"
  (cd "$dst" && sha256sum --quiet -c "$S/theme-0.1.0.sha256") || { echo "copy check failed"; rm -rf "$dst"; exit 1; }
  sed 's/^[0-9a-f]*  //' "$S/theme-0.1.0.sha256" | sort > "$S/theme-0.1.0.list"  # no process substitution under cron
  extra=$(cd "$dst" && find . -type f | sed 's|^\./||' | sort | comm -23 - "$S/theme-0.1.0.list")
  [ -z "$extra" ] || { echo "extra files in the copy:"; echo "$extra"; }
  echo "staging theme: all files match 0.1.0"; w theme list
  ;;
pages)
  fetch_pages || exit 1
  w eval-file "$S/create-pages.php" pages "$S/pages"
  w post list --post_type=page --post_status=any --fields=ID,post_status,post_name,post_title,menu_order
  ;;
setup)
  # Staging only: same reading settings, permalinks, theme and menu as production; no production content.
  staging_only "$step"; set -e
  w option update siteurl "$URL"; w option update home "$URL"
  w option update blogname '[DEV] LightHouse Church Bujumbura'
  w option update blogdescription 'Environnement de développement — ce site n’est pas le site officiel'
  w option update timezone_string 'Africa/Bujumbura'
  w option update blog_public 0
  [ "$(w option get permalink_structure)" = "/%postname%/" ] || w rewrite structure '/%postname%/' --hard
  for s in $SLUGS; do
    id=$(page_id "$s"); [ -n "$id" ] || { echo "missing $s"; exit 1; }
    [ "$(w post get "$id" --field=post_status)" = publish ] || w eval "wp_publish_post( $id );"
    eval "id_${s//-/_}=$id"
  done
  w option update show_on_front page; w option update page_on_front "$id_accueil"; w option update page_for_posts "$id_actualites"
  for c in "Actualités:actualites" "Événements:evenements" "Ressources:ressources"; do
    w term get category "${c#*:}" --by=slug --field=term_id >/dev/null 2>&1 || w term create category "${c%%:*}" --slug="${c#*:}"
  done
  # Default installation content (sample post and page) goes to the trash, as on production.
  for id in $(w post list --post_type=post,page --post_status=any --name=hello-world --field=ID) $(w post list --post_type=post,page --post_status=any --name=bonjour-tout-le-monde --field=ID) \
            $(w post list --post_type=page --post_status=any --name=sample-page --field=ID) $(w post list --post_type=page --post_status=any --name=page-d-exemple --field=ID); do
    w post delete "$id"
  done
  w theme activate lighthouse-church
  [ -f "$S/create-pages.php" ] || fetch_pages
  w eval-file "$S/create-pages.php" menu
  w litespeed-purge all 2>/dev/null || true
  w cache flush
  w theme list; for o in blogname blog_public show_on_front page_on_front page_for_posts permalink_structure timezone_string WPLANG; do printf '%s = ' "$o"; w option get "$o"; done
  w post list --post_type=page,post,wp_navigation --fields=ID,post_type,post_status,post_name,post_title
  ;;
footer)
  # Staging only: the same footer as production (Site Editor customisation from footer-final.html).
  staging_only "$step"; mkdir -p "$S/drafts"
  curl -sSf -o "$S/apply-home.php" "$SRC_DEPLOY/apply-home.php" || exit 1
  for f in accueil-final footer-final; do curl -sSf -o "$S/drafts/$f.html" "$SRC_DEPLOY/drafts/$f.html" || exit 1; done
  sha256sum "$S/apply-home.php" "$S/drafts/"*.html
  w eval-file "$S/apply-home.php" apply "$S/drafts"
  w litespeed-purge all 2>/dev/null || true; w cache flush
  ;;
site)
  # Staging only: applies the reviewed layout of LHC_REF with apply-site.php (pages, page templates, illustrations,
  # main menu without "Donner" (D-022), footer). Needs a staging backup made less than 3 hours earlier.
  staging_or_go "$step"
  last=$(cat "$S/last-backup" 2>/dev/null)
  [ -n "$last" ] && [ -n "$(find "$last" -maxdepth 0 -mmin -180 2>/dev/null)" ] || { echo "refused: run a backup of this site first (none in the last 3 hours)"; exit 1; }
  echo "backup: $last"
  R="$S/site/$LHC_REF"; mkdir -p "$R/pages" "$R/media"
  curl -sSf -o "$R/apply-site.php" "$SRC_DEPLOY/apply-site.php" || exit 1
  curl -sSf -o "$R/footer-final.html" "$SRC_DEPLOY/drafts/footer-final.html" || exit 1
  curl -sSf -o "$R/header-final.html" "$SRC_DEPLOY/drafts/header-final.html" || exit 1
  curl -sSf -o "$R/custom.css" "$SRC_DEPLOY/drafts/custom.css" || exit 1
  curl -sSf -o "$R/media/logo.png" "$SRC/Doc/content/media/logo.png" || exit 1
  curl -sSf -o "$R/media/credits.tsv" "$SRC/Doc/content/media/credits.tsv" || exit 1
  for f in $PAGES; do curl -sSf -o "$R/pages/$f.html" "$SRC/Doc/content/pages/$f.html" || exit 1; done
  for f in $MEDIA; do curl -sSf -o "$R/media/$f.jpg" "$SRC/Doc/content/media/$f.jpg" || exit 1; done
  (cd "$R" && sha256sum apply-site.php header-final.html footer-final.html custom.css pages/*.html media/*)
  # Pages edited by the team in WordPress are skipped; LHC_FORCE=slug,slug overwrites them (Salomon's decision only).
  prodarg=""; [ "$LHC_SITE" = prod ] && prodarg=production
  w eval-file "$R/apply-site.php" "$R/pages" "$R/media" "$R/footer-final.html" "$LHC_FORCE" $prodarg || exit 1
  w litespeed-purge all 2>/dev/null || true; w cache flush
  w post list --post_type=page --fields=ID,post_name,post_modified
  for s in $SLUGS; do printf '%s template=%s\n' "$s" "$(w post meta get "$(page_id "$s")" _wp_page_template 2>/dev/null)"; done
  ls -l "$WP/wp-content/uploads/lhc"
  check_site
  ;;
posts)
  # Staging only: publishes the example articles of Doc/content/posts/ (marked "à remplacer") so the Actualités,
  # Événements and Ressources lists are not empty. Articles edited by the team in WordPress are left alone.
  staging_or_go "$step"
  R="$S/posts/$LHC_REF"; mkdir -p "$R/posts"
  curl -sSf -o "$R/apply-posts.php" "$SRC_DEPLOY/apply-posts.php" || exit 1
  for f in $POSTS; do curl -sSf -o "$R/posts/$f.html" "$SRC/Doc/content/posts/$f.html" || exit 1; done
  (cd "$R" && sha256sum apply-posts.php posts/*.html)
  prodarg=""; [ "$LHC_SITE" = prod ] && prodarg=production
  w eval-file "$R/apply-posts.php" "$R/posts" $prodarg || exit 1
  w litespeed-purge all 2>/dev/null || true; w cache flush
  w post list --post_type=post --fields=ID,post_status,post_name,post_title
  ;;
gs-show)
  # Read-only: the user global styles (Site Editor > Styles) of the active theme, as stored in the database.
  w post list --post_type=wp_global_styles --post_status=any --fields=ID,post_name,post_modified
  for id in $(w post list --post_type=wp_global_styles --post_status=any --field=ID); do echo "## $id"; w post get "$id" --field=post_content; echo; done
  ;;
export-revisions)
  # Read-only: for each page of LHC_SLUGS (default the five team pages), prints the newest revision saved by a
  # person (revisions made from WP-CLI have no author), i.e. the team's last version even if "site" replaced it.
  for s in ${LHC_SLUGS:-evenements ressources galerie donner contact}; do
    id=$(page_id "$s")
    rev=$(w post list --post_type=revision --post_status=inherit --post_parent="$id" --orderby=ID --order=DESC --fields=ID,post_author --format=csv | awk -F, 'NR>1 && $2>0 {print $1; exit}')
    echo "######## REVISION $s page $id revision ${rev:-none} $( [ -n "$rev" ] && w post get "$rev" --field=post_date) by $( [ -n "$rev" ] && w user get "$(w post get "$rev" --field=post_author)" --field=user_login)"
    [ -n "$rev" ] && w post get "$rev" --field=post_content; echo; echo "######## END $s"
  done
  ;;
export-pages)
  # Read-only: prints the stored block markup of the team's pages (LHC_SLUGS, default the five pages edited on
  # staging) and the Media Library details of the attachments, so their work can be brought into Git.
  for s in ${LHC_SLUGS:-evenements ressources galerie donner contact}; do
    id=$(page_id "$s"); echo "######## PAGE $s ID $id modified $(w post get "$id" --field=post_modified) by $(w user get "$(w post meta get "$id" _edit_last)" --field=user_login 2>/dev/null)"
    w post get "$id" --field=post_content; echo; echo "######## END $s"
  done
  w post list --post_type=attachment --fields=ID,post_title,post_excerpt,guid --format=csv
  ;;
render-check)
  # Staging only, read-only: fetches each page with the team login and reports what a visitor gets: H1 count,
  # menu links, header Donner button, footer phone, PHP notices, and the HTTP status of every image of the page.
  staging_only "$step"; [ -f "$HTLOGIN" ] || { echo "no HTTP login file"; exit 1; }
  u=$(sed -n 's/^login=//p' "$HTLOGIN"); p=$(sed -n 's/^password=//p' "$HTLOGIN"); T=$(mktemp -d)
  get() { printf 'user = "%s:%s"\n' "$u" "$p" | curl -s -K - --max-time 30 -o "$2" -w '%{http_code}' "$1"; }
  for s in / /a-propos/ /ministeres/ /evenements/ /ressources/ /actualites/ /galerie/ /donner/ /contact/; do
    code=$(get "$URL$s" "$T/page.html")
    nav=$(tr '\n' ' ' < "$T/page.html" | sed 's|.*aria-label="Menu principal"||; s|</nav>.*||' | grep -o 'wp-block-navigation-item__label">[^<]*' | sed 's/.*">//' | tr '\n' ',')
    printf '%s %s | h1=%s | menu=%s | button-donner=%s | phone=%s | php-notice=%s\n' "$s" "$code" \
      "$(grep -o '<h1' "$T/page.html" | wc -l)" "$nav" "$(grep -c 'href="[^"]*/donner/"' "$T/page.html")" \
      "$(grep -c '+00 900000009' "$T/page.html")" "$(grep -ciE '(fatal error|warning|notice|deprecated)</b>:' "$T/page.html")"
    for img in $(grep -oE 'src="[^"]+\.(jpg|jpeg|png|webp|svg)"' "$T/page.html" | sed 's/^src="//;s/"$//' | sort -u); do
      case "$img" in /*) img="$URL$img" ;; esac
      printf '   img %s %s\n' "$(get "$img" /dev/null)" "${img#"$URL"}"
    done
  done
  rm -rf "$T"; unset p
  ;;
protect)
  # Staging only: HTTP login on the whole site (the ACME challenge and wp-cron.php stay reachable) and
  # an X-Robots-Tag header. The password is generated here, stored in a private file and never printed.
  staging_only "$step"
  mkdir -p "$(dirname "$HTLOGIN")"; chmod 700 "$(dirname "$HTLOGIN")"
  if [ ! -f "$HTLOGIN" ]; then
    umask 077; pw=$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | cut -c1-20)
    printf 'site=%s\nlogin=%s\npassword=%s\n' "$URL" lhc-equipe "$pw" > "$HTLOGIN"; chmod 600 "$HTLOGIN"; umask 022
  fi
  pw=$(sed -n 's/^password=//p' "$HTLOGIN")
  printf 'lhc-equipe:%s\n' "$(openssl passwd -apr1 "$pw")" > "$HTPASSWD"; chmod 644 "$HTPASSWD"; unset pw
  ht="$WP/.htaccess"; touch "$ht"; cp -p "$ht" "$S/htaccess.before-protect"
  if ! grep -q '^# BEGIN LHC staging protection' "$ht"; then
    { cat <<EOF
# BEGIN LHC staging protection
# Development environment (D-021): team HTTP login and no indexing. Not the official website.
SetEnvIf Request_URI "^/(\.well-known/acme-challenge/|wp-cron\.php)" lhc_open
AuthType Basic
AuthName "LightHouse Church - environnement de developpement"
AuthUserFile $HTPASSWD
<RequireAny>
Require env lhc_open
Require valid-user
</RequireAny>
<IfModule mod_headers.c>
Header always set X-Robots-Tag "noindex, nofollow"
</IfModule>
# END LHC staging protection

EOF
    cat "$S/htaccess.before-protect"; } > "$ht"
  fi
  chmod 644 "$ht"; ls -l "$ht" "$HTPASSWD" "$HTLOGIN"
  sed -n '/^# BEGIN LHC staging protection/,/^# END LHC staging protection/p' "$ht"
  w option update blog_public 0
  check_site
  echo "HTTP with a wrong password: $(printf 'user = "lhc-equipe:wrong"\n' | curl -s -o /dev/null -w '%{http_code}' -K - "$URL/")"
  echo "ACME path without login (404 expected, not 401): $(http n /.well-known/acme-challenge/lhc-test)"
  ;;
accounts)
  # Staging only: one Editor account per mentee, with the e-mail address of their production account
  # (read-only lookup, so no address is written in Git). WordPress e-mails each person a link to set
  # their own password. Each entry: <production user ID>:<staging login>:<display name>.
  staging_only "$step"
  # The installation administrator (Salomon) was created through the Hostinger API: replace its password by a
  # random value that nobody knows, and e-mail Salomon the standard WordPress link to choose a new one.
  if w user get salomon --field=ID >/dev/null 2>&1; then
    w user update salomon --user_pass="$(openssl rand -base64 30)" --skip-email >/dev/null && echo "salomon: password replaced"
    w eval '$r = retrieve_password( "salomon" ); echo is_wp_error( $r ) ? "reset e-mail failed: " . $r->get_error_message() : "reset e-mail sent", "\n";'
  fi
  for m in $STAGING_EDITORS; do
    plog="${m%%:*}"; slog="${m#*:}"; slog="${slog%%:*}"; name="${m##*:}"  # plog: production user ID
    mail=$(wprod user get "$plog" --field=user_email 2>/dev/null) || { echo "$plog: not found on production, skipped"; continue; }
    if w user get "$slog" --field=ID >/dev/null 2>&1; then echo "$slog: already exists, not changed"; continue; fi
    w user create "$slog" "$mail" --role=editor --display_name="$name" --send-email --porcelain | sed "s/^/$slog created, ID /"
  done
  w user list --fields=ID,user_login,display_name,roles
  ;;
check)
  staging_only "$step"; check_site ;;
restore-full)
  # Staging only: full restore of the latest staging backup over the staging site, after a simulated
  # incident (marker page added, Galerie page deleted, marker file added). Production is never touched.
  staging_only "$step"; set -o pipefail
  B=$(cat "$S/last-backup"); [ -d "$B" ] || { echo "no staging backup"; exit 1; }
  case "$B" in "$BK"/*) ;; *) echo "refused: $B is not a staging backup"; exit 1 ;; esac
  echo "backup $B"; (cd "$B" && sha256sum -c SHA256SUMS) || exit 1
  TS=$(date -u +%Y%m%d-%H%M%S)
  echo "-- simulated incident"
  marker=$(page_id lhc-restore-marker)
  [ -n "$marker" ] || marker=$(w post create --post_type=page --post_status=publish --post_title='Marqueur test de restauration' --post_name=lhc-restore-marker --porcelain)
  gal=$(page_id galerie); [ -z "$gal" ] || w post delete "$gal" --force
  echo marker > "$WP/wp-content/lhc-restore-marker.txt"
  echo "marker page $marker, galerie deleted ($gal): /galerie/ $(http a /galerie/) /lhc-restore-marker/ $(http a /lhc-restore-marker/)"
  start=$(date +%s)
  echo "-- restore database"
  cnf=$(db_cnf); zcat "$B/db.sql.gz" | mysql --defaults-extra-file="$cnf" "$(w config get DB_NAME)"; rc=$?; rm -f "$cnf"
  echo "import exit $rc"; [ $rc -eq 0 ] || { echo "RESTORE TEST FAILED: database import failed, files not touched"; exit 1; }
  echo "-- restore files"
  mv "$WP" "$WP.pre-restore-$TS" && mkdir "$WP" && chmod 755 "$WP"
  tar xpzf "$B/files.tar.gz" -C "$(dirname "$WP")"; echo "extract exit $?"
  echo "restore took $(( $(date +%s) - start )) s"
  w cache flush; w litespeed-purge all 2>/dev/null || true
  echo "-- checks"
  echo "marker page in db: $(w post list --post_type=page --post_status=any --name=lhc-restore-marker --format=count) (0 expected)"
  echo "galerie back: $(page_id galerie) | marker file: $([ -f "$WP/wp-content/lhc-restore-marker.txt" ] && echo present || echo absent) (absent expected)"
  echo "files on disk: $(find "$WP" -type f | wc -l) | files in archive: $(tar tzf "$B/files.tar.gz" | grep '^public_html/' | grep -vc '/$')"
  check_site
  echo "/lhc-restore-marker/ $(http a /lhc-restore-marker/) (404 expected)"
  if [ "$(http a /galerie/)" = 200 ] && [ "$(http a /)" = 200 ] && [ "$(page_id lhc-restore-marker)" = "" ]; then
    for d in "$WP".pre-restore-*; do [ -d "$d" ] && rm -rf "$d" && echo "removed $d"; done; echo "RESTORE TEST OK"
  else
    echo "RESTORE TEST FAILED: previous files kept in $WP.pre-restore-$TS"; exit 1
  fi
  ;;
golive)
  prod_only "$step"; set -e
  w option update blogname 'LightHouse Church Bujumbura'
  w option update timezone_string 'Africa/Bujumbura'
  [ "$(w option get permalink_structure)" = "/%postname%/" ] || w rewrite structure '/%postname%/' --hard
  for s in $SLUGS; do
    id=$(page_id "$s"); [ -n "$id" ] || { echo "missing $s"; exit 1; }
    st=$(w post get "$id" --field=post_status); [ "$st" = publish ] || w eval "wp_publish_post( $id );"  # "wp post update" rejects page-full-width while the old theme is active
    eval "id_${s//-/_}=$id"
  done
  w option update show_on_front page; w option update page_on_front "$id_accueil"; w option update page_for_posts "$id_actualites"
  for c in "Actualités:actualites" "Événements:evenements" "Ressources:ressources"; do
    w term get category "${c#*:}" --by=slug --field=term_id >/dev/null 2>&1 || w term create category "${c%%:*}" --slug="${c#*:}"
  done
  w theme activate lighthouse-church
  [ -f "$S/create-pages.php" ] || fetch_pages
  w eval-file "$S/create-pages.php" menu
  w litespeed-purge all 2>/dev/null || true
  w cache flush
  w theme list; for o in blogname show_on_front page_on_front page_for_posts permalink_structure timezone_string; do printf '%s = ' "$o"; w option get "$o"; done
  w post list --post_type=page,wp_navigation --fields=ID,post_type,post_status,post_name,post_title
  ;;
home-draft|home-apply)
  # Homepage and footer layout update; files come from development/deploy at LHC_REF.
  prod_only "$step"
  mkdir -p "$S/drafts"
  curl -sSf -o "$S/apply-home.php" "$SRC_DEPLOY/apply-home.php" || exit 1
  if [ "${step%.*}" = home-draft ]; then files="accueil-v2 footer-v2"; else files="accueil-final footer-final"; fi
  for f in $files; do curl -sSf -o "$S/drafts/$f.html" "$SRC_DEPLOY/drafts/$f.html" || exit 1; done
  sha256sum "$S/apply-home.php" "$S/drafts/"*.html
  if [ "${step%.*}" = home-draft ]; then
    # Rejected image candidates L, N, P, R (attachments imported by img-import.2).
    for id in 40 42 44 46; do w post get "$id" --field=ID >/dev/null 2>&1 && w post delete "$id" --force; done
    w eval-file "$S/apply-home.php" draft "$S/drafts"
  else
    w eval-file "$S/apply-home.php" apply "$S/drafts"
    w litespeed-purge all 2>/dev/null || true; w cache flush
  fi
  ;;
verify-user)
  # Temporary Editor account used once to test editing in the block editor; removed by verify-user-delete.
  prod_only "$step"
  pass=$(openssl rand -hex 16)
  w user get lhc-verify --field=ID >/dev/null 2>&1 || w user create lhc-verify lhc-verify@lighthousechurchbujumbura.org --role=editor --user_pass="$pass" --display_name="Verification (temporary)"
  w user update lhc-verify --user_pass="$pass" --skip-email
  echo "login lhc-verify password $pass"
  ;;
verify-user-delete)
  prod_only "$step"
  w user delete lhc-verify --reassign=1 --yes
  w user list --fields=ID,user_login,roles
  ;;
audit-prod)
  # Read-only, production: facts needed before the first deployment of the reviewed site (D-029). Changes nothing.
  prod_only "$step"
  echo "core $(w core version) | $(w core verify-checksums 2>&1 | tail -1) | PHP $(w eval 'echo PHP_VERSION;')"
  echo "## plugins"; w plugin list --fields=name,status,version,update_version,auto_update
  echo "## themes"; w theme list --fields=name,status,version
  echo "theme files vs 0.1.0: $( (cd "$WP/wp-content/themes/lighthouse-church" && curl -sSf "$SRC_DEPLOY/theme-0.1.0.sha256" | sha256sum --quiet -c - && echo match) 2>&1 | tail -2)"
  echo "## users"; w user list --fields=ID,user_login,roles,user_registered
  echo "## pages (ID slug status modified last-editor)"
  for id in $(w post list --post_type=page --post_status=any --field=ID); do
    e=$(w post meta get "$id" _edit_last 2>/dev/null); echo "$id $(w post get "$id" --field=post_name) $(w post get "$id" --field=post_status) $(w post get "$id" --field=post_modified) editor=${e:-none}$( [ -n "$e" ] && echo ":$(w user get "$e" --field=user_login 2>/dev/null)")"
  done
  echo "## posts"; w post list --post_type=post --post_status=any --fields=ID,post_name,post_status,post_modified
  echo "## site editor items"; w post list --post_type=wp_template,wp_template_part,wp_global_styles,wp_navigation --post_status=any --fields=ID,post_type,post_name,post_modified
  echo "## categories"; w term list category --fields=term_id,slug,count
  for o in blogname blogdescription show_on_front page_on_front page_for_posts blog_public default_comment_status comment_moderation users_can_register site_logo; do echo "$o = $(w option get "$o" 2>/dev/null)"; done
  echo "## media: $(w post list --post_type=attachment --post_status=any --format=count) attachments; uploads/lhc: $(ls "$WP/wp-content/uploads/lhc" 2>/dev/null | wc -l) files"
  echo "## config: wp-config $(stat -c %a "$WP/wp-config.php") DISALLOW_FILE_EDIT=$(w config get DISALLOW_FILE_EDIT 2>/dev/null || echo unset) WP_DEBUG=$(w config get WP_DEBUG 2>/dev/null)"
  echo "## .htaccess markers:"; grep -n '^# \(BEGIN\|END\)' "$WP/.htaccess"; echo "uploads/.htaccess: $([ -f "$WP/wp-content/uploads/.htaccess" ] && echo present || echo absent)"
  echo "## headers of / (cookies masked)"; curl -s -o /dev/null -D - --max-time 30 "$URL/" | tr -d '\r' | sed 's/^\(set-cookie: [^=]*\)=.*/\1=…/I'
  echo "## HTTP"; for s in / /a-propos/ /galerie/ /contact/ /actualites/ /xmlrpc.php /readme.html /wp-json/wp/v2/users; do printf '%s %s  ' "$s" "$(http n "$s")"; done; echo
  echo "## backups"; ls -l --time-style=+%F "$BK" | tail -n +2 | awk '{print $1, $6, $7}'; df -h "$HOME" | tail -1
  ;;
prod-pre)
  # Production, before the deployment (D-029): prints the Site Editor customisations that the theme update would
  # not replace, and checks which client address PHP sees behind the Hostinger CDN (the login limit counts per
  # REMOTE_ADDR). A small file prints only the request's own addresses for 100 seconds, then is removed.
  prod_only "$step"; staging_or_go "$step"
  for id in $(w post list --post_type=wp_template,wp_template_part --post_status=any --field=ID); do
    echo "######## $(w post get "$id" --field=post_type) $(w post get "$id" --field=post_name) ($id)"; w post get "$id" --field=post_content; echo
  done
  f="$WP/lhc-ip-check-${LHC_REF:0:8}.php"
  printf '%s\n' '<?php header("Cache-Control: no-store"); foreach (array("REMOTE_ADDR","HTTP_X_FORWARDED_FOR","HTTP_X_REAL_IP","HTTP_CF_CONNECTING_IP","HTTP_TRUE_CLIENT_IP") as $k) { echo $k, "=", isset($_SERVER[$k]) ? htmlspecialchars($_SERVER[$k]) : "-", "\n"; }' > "$f"
  echo "## seen from this server:"; curl -s --max-time 20 "$URL/$(basename "$f")?n=$RANDOM$RANDOM"
  sleep 100; rm -f "$f"; echo "removed: $([ -e "$f" ] && echo no || echo yes)"
  ;;
template-reset)
  # Removes Site Editor customisations of theme templates (LHC_NAMES, default page-full-width), so the reviewed
  # template files of the theme apply again (same as "Reset" in the Site Editor). The content is saved in $S first.
  # On production on 2026-12-10, page-full-width had its main content moved above the header.
  staging_or_go "$step"
  for n in ${LHC_NAMES:-page-full-width}; do
    for id in $(w post list --post_type=wp_template --post_status=publish --name="$n" --field=ID); do
      f="$S/template-$n-$id-$(date -u +%Y%m%d-%H%M%S).html"; w post get "$id" --field=post_content > "$f"; chmod 600 "$f"
      w post delete "$id" --force && echo "template $n ($id) deleted; its content is kept in $f"  # templates have no trash
    done
  done
  w post list --post_type=wp_template,wp_template_part --post_status=any --fields=ID,post_type,post_name,post_status
  ;;
ip-check)
  # Prints, for 150 seconds, the request's address fields and every HTTP_* header name with IP-like values, so the
  # client address behind the Hostinger CDN can be compared with the one seen without CDN (staging). Then removed.
  staging_or_go "$step"
  f="$WP/lhc-ip-check-${LHC_REF:0:8}.php"
  printf '%s\n' '<?php header("Cache-Control: no-store"); echo "REMOTE_ADDR=", htmlspecialchars($_SERVER["REMOTE_ADDR"] ?? "-"), "\n"; foreach ($_SERVER as $k => $v) { if (strpos($k, "HTTP_") === 0 && is_string($v) && preg_match("/^[0-9a-fA-F:., ]+$/", $v)) { echo htmlspecialchars($k), "=", htmlspecialchars($v), "\n"; } } echo "headers: ", htmlspecialchars(implode(" ", array_keys(array_filter($_SERVER, function ($k) { return strpos($k, "HTTP_") === 0; }, ARRAY_FILTER_USE_KEY)))), "\n";' > "$f"
  sleep 150; rm -f "$f"; echo "removed: $([ -e "$f" ] && echo no || echo yes)"
  ;;
plugin-remove)
  # Deactivates and deletes the plugins of LHC_PLUGINS (default hostinger-reach, removed on 2026-12-10 at the
  # Project Coordinator's request, D-030). The backup taken before the step keeps the plugin files.
  staging_or_go "$step"
  for pl in ${LHC_PLUGINS:-hostinger-reach}; do
    # "wp plugin delete" needs proc_open(), disabled on this host: delete through WordPress's own delete_plugins().
    if w plugin is-installed "$pl"; then
      w plugin is-active "$pl" && w plugin deactivate "$pl"
      w eval "require_once ABSPATH . 'wp-admin/includes/plugin.php'; require_once ABSPATH . 'wp-admin/includes/file.php'; \$f = array(); foreach ( array_keys( get_plugins() ) as \$k ) { if ( 0 === strpos( \$k, '$pl/' ) ) { \$f[] = \$k; } } \$r = \$f ? delete_plugins( \$f ) : false; echo is_wp_error( \$r ) ? 'error: ' . \$r->get_error_message() : ( \$r ? 'deleted ' . implode( ' ', \$f ) : 'nothing deleted' ), \"\\n\";"
    else echo "$pl not installed"; fi
  done
  w plugin list --fields=name,status,version,auto_update
  w litespeed-purge all 2>/dev/null || true; w cache flush
  ;;
prod-roles)
  # Production: the three team accounts become Editors (Doc/deployment/maintenance-plan.md §1). Runs only with
  # LHC_GO=D-031 (the Project Coordinator's decision, to be recorded first) and after a production backup.
  # User IDs and logins as found by audit-prod on 2026-12-10; an account whose login differs is left alone.
  prod_only "$step"; [ "$LHC_GO" = D-031 ] || { echo "refused: needs LHC_GO=D-031"; exit 1; }
  LHC_GO=D-029 staging_or_go "$step"  # backup check only
  for m in "2:Alain Pierre" "3:David Mumeme" "4:YUSSE CELESTIN"; do
    id=${m%%:*}; login=${m#*:}
    if [ "$(w user get "$id" --field=user_login 2>/dev/null)" = "$login" ]; then w user set-role "$id" editor; else echo "user $id is not '$login': not changed"; fi
  done
  w user list --fields=ID,user_login,roles
  ;;
audit-staging)
  # Staging only: security audit facts (Doc/security-audit-plan.md). Read-only except two short active tests on
  # staging: ten failed logins with a non-existent account (B4) and a temporary PHP file in uploads, removed at once
  # (C2). Never prints passwords, keys, salts or e-mail addresses.
  staging_only "$step"; [ -f "$HTLOGIN" ] || { echo "no HTTP login file"; exit 1; }
  u=$(sed -n 's/^login=//p' "$HTLOGIN"); pw=$(sed -n 's/^password=//p' "$HTLOGIN"); T=$(mktemp -d); chmod 700 "$T"; trap 'rm -rf "$T"' EXIT
  printf 'user = "%s:%s"\n' "$u" "$pw" > "$T/auth"; chmod 600 "$T/auth"; unset pw
  req() { curl -s -K "$T/auth" --max-time 30 -o "$T/body" -D "$T/head" -w '%{http_code}' "$@"; }  # with team login
  echo "### A. Core, themes, plugins"
  echo "A1 core $(w core version); updates: $(w core check-update --format=csv 2>&1 | tail -n +2 | tr '\n' ' ')"
  echo "A1 auto_update_core_minor=$(w option get auto_update_core_minor 2>/dev/null) auto_update_core_major=$(w option get auto_update_core_major 2>/dev/null) WP_AUTO_UPDATE_CORE=$(w config get WP_AUTO_UPDATE_CORE 2>/dev/null || echo unset)"
  echo "A2 $(w core verify-checksums 2>&1 | tail -1)"
  echo "A3 plugins:"; w plugin list --fields=name,status,version,update,update_version,auto_update
  echo "A3 must-use:"; w plugin list --status=must-use --fields=name,version
  echo "A5"; w plugin verify-checksums --all 2>&1 | tail -6
  echo "A6 themes:"; w theme list --fields=name,status,version,update
  echo "A8 $( (cd "$WP/wp-content/themes/lighthouse-church" && curl -sSf "$SRC_DEPLOY/theme-0.1.3.sha256" | sha256sum --quiet -c - && echo 'theme files match theme-0.1.3.sha256') 2>&1 | tail -2)"
  echo "### B. Accounts and access"
  echo "B1/B2 users:"; w user list --fields=ID,user_login,roles,user_registered
  echo "B5 /?author=1: $(req -o /dev/null "$URL/?author=1") location=$(sed -n 's/^location: //Ip' "$T/head" | tr -d '\r')"
  c=$(req "$URL/wp-json/wp/v2/users"); echo "B5 /wp-json/wp/v2/users: $c, users listed: $(php -r '$d=json_decode(file_get_contents($argv[1]),true); echo is_array($d)&&isset($d[0])?count($d)." (slugs: ".implode(",",array_column($d,"slug")).")":"0";' "$T/body")"
  printf 'log=lhc-audit-nobody&pwd=wrong&wp-submit=1' > "$T/form"
  c=$(req -X POST --data-binary @"$T/form" "$URL/wp-login.php"); echo "B5 login error for unknown user: $c '$(grep -o 'id="login_error"[^<]*<[^>]*>[^<]*<[^>]*>[^<]*' "$T/body" | sed 's/<[^>]*>//g' | head -c 160)'"
  codes=""; for i in 1 2 3 4 5 6 7 8 9 10; do codes="$codes $(req -o /dev/null -X POST --data-binary @"$T/form" "$URL/wp-login.php")"; done
  echo "B4 ten failed logins, HTTP codes:$codes"
  echo "B6 xmlrpc.php POST: $(curl -s -K "$T/auth" --max-time 30 -o "$T/x" -w '%{http_code}' -H 'Content-Type: text/xml' --data '<?xml version="1.0"?><methodCall><methodName>system.listMethods</methodName></methodCall>' "$URL/xmlrpc.php") methods: $(grep -c '<string>' "$T/x")"
  echo "B6 application passwords available: $(w eval 'echo wp_is_application_passwords_available() ? "yes" : "no";')"
  echo "B8 without login: / $(http n /) | /wp-login.php $(http n /wp-login.php) | /wp-json/ $(http n /wp-json/) | /xmlrpc.php $(http n /xmlrpc.php)"
  echo "### C. Server and configuration"
  echo "C1 wp-config.php: $(stat -c '%a %U' "$WP/wp-config.php"); over HTTP: $(req -o /dev/null "$URL/wp-config.php") size $(stat -c %s "$T/body" 2>/dev/null)"
  for k in DISALLOW_FILE_EDIT DISALLOW_FILE_MODS WP_DEBUG WP_DEBUG_LOG WP_DEBUG_DISPLAY FORCE_SSL_ADMIN; do printf 'C1 %s=%s\n' "$k" "$(w config get "$k" 2>/dev/null || echo unset)"; done
  echo "C1 salts defined: $(for k in AUTH_KEY SECURE_AUTH_KEY LOGGED_IN_KEY NONCE_KEY AUTH_SALT SECURE_AUTH_SALT LOGGED_IN_SALT NONCE_SALT; do w config has "$k" >/dev/null 2>&1 && printf 'y' || printf 'n'; done) (8 expected)"
  echo "C2 world-writable files: $(find "$WP" -type f -perm -o+w | wc -l), dirs: $(find "$WP" -type d -perm -o+w | wc -l)"
  echo "C2 php files in uploads: $(find "$WP/wp-content/uploads" -name '*.php' | wc -l)"
  echo '<?php echo "LHC-EXEC-" . (6*7);' > "$WP/wp-content/uploads/lhc-audit-test.php"
  c=$(req "$URL/wp-content/uploads/lhc-audit-test.php"); echo "C2 PHP in uploads: HTTP $c, executed: $(grep -c 'LHC-EXEC-42' "$T/body")"; rm -f "$WP/wp-content/uploads/lhc-audit-test.php"
  echo "C3 document root:"; ls -la "$WP" | awk '{print $1, $NF}' | tail -n +2
  for f in readme.html license.txt wp-config-sample.php .htaccess .git/HEAD .env wp-content/debug.log wp-admin/install.php wp-includes/version.php wp-content/uploads/lhc/credits.tsv; do echo "C3 /$f $(req -o /dev/null "$URL/$f")"; done
  for d in wp-content/uploads/ wp-content/uploads/lhc/ wp-content/themes/lighthouse-church/ wp-content/plugins/ wp-includes/; do c=$(req "$URL/$d"); echo "C4 /$d $c listing: $(grep -c -i 'Index of' "$T/body")"; done
  echo "C5 CLI $(php -v | head -1)"; echo "C5 web PHP $(w eval 'echo PHP_VERSION;')"
  for k in expose_php allow_url_include allow_url_fopen display_errors disable_functions open_basedir session.cookie_secure session.cookie_httponly; do printf 'C5 %s=%s\n' "$k" "$(php -r "echo ini_get('$k');" | head -c 200)"; done
  echo "C6 DB_HOST=$(w config get DB_HOST) prefix=$(w db prefix) DB_NAME=$(w config get DB_NAME)"
  echo "C7 user crontab: $(crontab -l 2>/dev/null | grep -vc '^#')"
  echo "C8 private folders:"; ls -ld "$HOME/lhc-secrets" "$HOME/lhc-ops" "$HOME/lhc-ops-staging" "$BK" "$HOME/lhc-backups" 2>&1 | awk '{print $1, $NF}'
  echo "### D. Transport and headers"
  echo "D1 http:// -> $(curl -s -o /dev/null -w '%{http_code} %{redirect_url}' --max-time 30 "http://$STAGING_DOMAIN/")"
  echo | openssl s_client -connect "$STAGING_DOMAIN:443" -servername "$STAGING_DOMAIN" 2>/dev/null | openssl x509 -noout -issuer -dates | sed 's/^/D1 /'
  for v in tls1 tls1_1 tls1_2 tls1_3; do r=$(echo | timeout 15 openssl s_client -"$v" -connect "$STAGING_DOMAIN:443" -servername "$STAGING_DOMAIN" 2>&1 | grep -m1 -E '^ *(Protocol|Cipher) *:|handshake failure|no protocols|wrong version|alert' | tr -s ' '); echo "D2 $v: ${r:-no answer}"; done
  req -o /dev/null "$URL/" >/dev/null; echo "D3/D5 response headers of /:"; tr -d '\r' < "$T/head" | grep -iE '^(HTTP|server|x-powered-by|strict-transport|x-content-type|x-frame|referrer-policy|permissions-policy|content-security|x-xss|x-robots|set-cookie|cache-control)' | sed 's/^set-cookie: \([^=]*\)=.*$/set-cookie: \1=…/I'
  req "$URL/" >/dev/null; echo "D5 generator: $(grep -o '<meta name="generator"[^>]*>' "$T/body" | head -3 | tr '\n' ' ')"
  echo "D5 ver= in assets: $(grep -o '?ver=[0-9.]*' "$T/body" | sort -u | head -8 | tr '\n' ' ')"
  echo "D4 third-party hosts in /: $(grep -oE '(src|href)="https?://[^/"]+' "$T/body" | sed -E 's/.*:\/\///' | sort -u | grep -v "$STAGING_DOMAIN" | tr '\n' ' ')"
  echo "### E. Content and privacy"
  echo "E2 attachments by type:"; w post list --post_type=attachment --post_status=any --field=post_mime_type | sort | uniq -c
  for o in default_comment_status comment_registration comment_moderation users_can_register default_role blog_public; do echo "E3/E5 $o=$(w option get "$o")"; done
  echo "E3 comments: $(w comment list --format=count) total, $(w comment list --status=spam --format=count) spam"
  echo "### F. Backups"
  echo "F1 staging backups:"; ls -l --time-style=+%F "$BK" | tail -n +2 | awk '{print $1, $6, $7}'
  echo "F1 newest SHA256SUMS: $(cd "$(ls -d "$BK"/*/ | tail -1)" && sha256sum --quiet -c SHA256SUMS && echo OK)"
  rm -rf "$T"
  ;;
harden)
  # Security corrections of the 2026-12-10 audit (D-028), staging first: .htaccess blocks (no script in uploads,
  # XML-RPC and readme files refused, security headers), DISALLOW_FILE_EDIT, wp-config.php 600, private folders
  # 700, Hostinger plugins updated with automatic updates, comments held for moderation, two unused default themes
  # removed. The .htaccess files are kept in $S/harden-<time>/ and put back at once if the home page fails.
  staging_or_go "$step"; set -o pipefail
  H="$S/harden-$(date -u +%Y%m%d-%H%M%S)"; mkdir -p "$H"; chmod 700 "$H"
  up="$WP/wp-content/uploads/.htaccess"; root="$WP/.htaccess"
  for f in "$root" "$up"; do [ -f "$f" ] && cp -p "$f" "$H/$(echo "${f#$WP/}" | tr / _)"; done; ls -l "$H"
  for c in htaccess-security htaccess-uploads; do curl -sSf -o "$S/$c.conf" "$SRC_DEPLOY/$c.conf" || exit 1; done
  sha256sum "$S/htaccess-security.conf" "$S/htaccess-uploads.conf"
  setblock() {  # setblock <file> <block file> <marker>: replaces the marked block, or appends it
    touch "$1"; sed "/^# BEGIN $3\$/,/^# END $3\$/d" "$1" > "$1.lhc-tmp"
    { cat "$1.lhc-tmp"; echo; cat "$2"; } | cat -s > "$1.lhc-new" && rm -f "$1.lhc-tmp" && chmod 644 "$1.lhc-new" && mv "$1.lhc-new" "$1"
  }
  setblock "$root" "$S/htaccess-security.conf" "LHC security"; setblock "$up" "$S/htaccess-uploads.conf" "LHC uploads"
  echo "home: $(http $HA /) | galerie: $(http $HA /galerie/) | wp-login: $(http $HA /wp-login.php) | wp-admin: $(http $HA /wp-admin/)"
  if [ "$(http $HA /)" != 200 ] || [ "$(http $HA /wp-login.php)" != 200 ]; then
    echo "FAILED: .htaccess files put back"; cp -p "$H/.htaccess" "$root"
    if [ -f "$H/wp-content_uploads_.htaccess" ]; then cp -p "$H/wp-content_uploads_.htaccess" "$up"; else rm -f "$up"; fi
    echo "home after restore: $(http $HA /)"; exit 1
  fi
  w config set DISALLOW_FILE_EDIT true --raw --type=constant && echo "DISALLOW_FILE_EDIT=$(w config get DISALLOW_FILE_EDIT)"
  chmod 600 "$WP/wp-config.php"; chmod 700 "$HOME/lhc-ops" "$HOME/lhc-ops-staging" 2>/dev/null
  ls -ld "$WP/wp-config.php" "$HOME/lhc-ops" "$HOME/lhc-ops-staging" | awk '{print $1, $NF}'
  w plugin update --all; w plugin auto-updates enable --all
  w plugin list --fields=name,status,version,update,auto_update
  w option update comment_moderation 1; w option update comment_previously_approved 0
  echo "comments: default_comment_status=$(w option get default_comment_status) comment_moderation=$(w option get comment_moderation) comment_previously_approved=$(w option get comment_previously_approved)"
  for t in twentytwentythree twentytwentyfour; do w theme is-installed "$t" && w theme delete "$t"; done; w theme list --fields=name,status,version
  w litespeed-purge all 2>/dev/null || true; w cache flush
  ;;
harden-check)
  # Read-only: checks the corrections of the harden step from outside, with the team login.
  # On production: no login, and no failed-login test from the server (done from outside instead).
  T=$(mktemp -d); chmod 700 "$T"; trap 'rm -rf "$T"' EXIT; : > "$T/auth"
  if [ "$LHC_SITE" = staging ]; then
    u=$(sed -n 's/^login=//p' "$HTLOGIN"); pw=$(sed -n 's/^password=//p' "$HTLOGIN")
    printf 'user = "%s:%s"\n' "$u" "$pw" > "$T/auth"; chmod 600 "$T/auth"; unset pw
  fi
  req() { curl -s -K "$T/auth" --max-time 30 -o "$T/body" -D "$T/head" -w '%{http_code}' "$@"; }
  for p in / /a-propos/ /galerie/ /actualites/ /contact/ /wp-login.php /wp-admin/ /xmlrpc.php /readme.html /license.txt /wp-config-sample.php /wp-json/wp/v2/users /wp-json/wp/v2/pages; do echo "GET $p $(req "$URL$p")"; done
  echo "?author=1: $(req "$URL/?author=1") -> $(sed -n 's/^location: //Ip' "$T/head" | tr -d '\r')"
  echo '<?php echo "LHC-EXEC-" . (6*7);' > "$WP/wp-content/uploads/lhc-audit-test.php"
  c=$(req "$URL/wp-content/uploads/lhc-audit-test.php"); echo "PHP in uploads: HTTP $c, executed: $(grep -c 'LHC-EXEC-42' "$T/body")"; rm -f "$WP/wp-content/uploads/lhc-audit-test.php"
  echo "image in uploads: $(req -o /dev/null "$URL$(w eval 'echo wp_parse_url( wp_get_attachment_url( (int) get_option( "site_logo" ) ), PHP_URL_PATH );')")"
  printf 'log=lhc-audit-nobody&pwd=wrong&wp-submit=1' > "$T/form"; codes=""
  # Failed-login test: staging always; production only with LHC_LOGIN_TEST=1 (locks the server's own address for 15 minutes).
  if [ "$LHC_SITE" = staging ] || [ "$LHC_LOGIN_TEST" = 1 ]; then
    for i in 1 2 3 4 5 6; do req -o /dev/null -X POST --data-binary @"$T/form" "$URL/wp-login.php" >/dev/null; codes="$codes | $(tr '\n' ' ' < "$T/body" | grep -o 'id="login_error".\{0,300\}' | sed 's/<[^>]*>//g;s/^id="login_error"[^>]*>//' | head -c 70)"; done
  fi
  echo "six failed logins: $codes"
  req -o /dev/null "$URL/" >/dev/null; echo "headers of /:"; tr -d '\r' < "$T/head" | grep -iE '^(HTTP|server|x-powered-by|strict-transport|x-content-type|x-frame|referrer-policy|permissions-policy|content-security|x-robots)'
  req "$URL/" >/dev/null; echo "generator tags: $(grep -c '<meta name="generator"' "$T/body")"
  echo "theme: $(w theme list --status=active --field=version) | DISALLOW_FILE_EDIT=$(w config get DISALLOW_FILE_EDIT) | wp-config $(stat -c %a "$WP/wp-config.php")"
  echo "lockout counters (options): $(w eval 'global $wpdb; echo $wpdb->get_var( "SELECT COUNT(*) FROM $wpdb->options WHERE option_name LIKE \"lhc_login_%\"" );')"
  ;;
img-search)
  # Read-only: candidate photos under CC0 from the Openverse API (no attribution required). Queries in LHC_Q,
  # separated by commas. rawpixel previews are watermarked: only Wikimedia Commons and StockSnap originals.
  IFS=',' read -r -a qs <<< "${LHC_Q:-lighthouse,bible,praying,worship,church interior,candle,sunrise,Bujumbura,Burundi}"
  for q in "${qs[@]}"; do
    echo "## $q"
    curl -sSfG "https://api.openverse.org/v1/images/" --data-urlencode "q=$q" -d license=cc0 -d source="${LHC_SRC:-stocksnap,wikimedia}" -d page_size=20 -d mature=false |
      php -r '$d = json_decode(stream_get_contents(STDIN), true); foreach ($d["results"] ?? [] as $r) { echo implode(" | ", [$r["width"]."x".$r["height"], $r["license"], $r["source"], $r["title"], $r["creator"], $r["url"], $r["foreign_landing_url"]]), "\n"; }'
    sleep 2
  done
  ;;
img-fetch)
  # Staging only: downloads the CC0 candidates of photo-candidates.tsv (key, URL, ...) into
  # wp-content/uploads/lhc-candidates/ (behind the team login, not in the Media Library) so they can be compared.
  staging_only "$step"
  D="$WP/wp-content/uploads/lhc-candidates"; mkdir -p "$D"
  L="${LHC_LIST:-photo-candidates.tsv}"; curl -sSf -o "$S/$L" "$SRC_DEPLOY/$L" || exit 1
  ok=0; ko=0
  while IFS=$'\t' read -r key url rest; do
    [ -n "$key" ] || continue; [ -s "$D/$key.jpg" ] && { ok=$((ok+1)); continue; }
    big="${url/img-thumbs\/960w/img-thumbs\/1920w}"
    if curl -sSfL --max-time 60 -A "$UA" -o "$D/$key.jpg" "$big" || curl -sSfL --max-time 60 -A "$UA" -o "$D/$key.jpg" "$url"; then ok=$((ok+1)); else ko=$((ko+1)); rm -f "$D/$key.jpg"; echo "failed $key"; fi
    sleep 1
  done < "$S/$L"
  for f in "$D"/photo-*.jpg; do [ -f "$f" ] && echo "$(basename "$f") $(php -r 'echo implode("x", array_slice(getimagesize($argv[1]), 0, 2));' "$f") $(stat -c %s "$f")"; done
  echo "downloaded $ok, failed $ko"; ls "$D" | head -300 | tr '\n' ' '; echo
  ;;
img-clean)
  # Staging only: removes the downloaded photo candidates (they were never in the Media Library).
  staging_only "$step"; rm -rf "$WP/wp-content/uploads/lhc-candidates"; ls "$WP/wp-content/uploads"
  ;;
img-delete)
  # Removes the rejected first candidates (watermarked previews), imported by img-import on 2026-10-25.
  prod_only "$step"
  for id in 33 34 35 36 37 38; do w post delete "$id" --force; done
  ;;
img-import)
  # Imports the CC0 candidates of development/deploy/image-candidates.tsv into the Media Library.
  prod_only "$step"
  mkdir -p "$S/img"; curl -sSf -o "$S/image-candidates.tsv" "$SRC_DEPLOY/image-candidates.tsv" || exit 1
  while IFS=$'\t' read -r key url alt title lic landing; do
    [ -n "$key" ] || continue
    big="${url/editor_1024/image_1300}"; f="$S/img/$key.jpg"
    curl -sSfL -A "$UA" -o "$f" "$big" 2>/dev/null || curl -sSfL -A "$UA" -o "$f" "$url" || { echo "$key download failed"; continue; }
    id=$(w media import "$f" --title="$alt" --alt="$alt" --desc="Photo d'illustration provisoire, libre de droits (licence ${lic^^}), à remplacer par une photo de l'Église. Ne représente pas LightHouse Church. Source : $title — $landing" --porcelain)
    echo "$key $id $(w eval "echo wp_get_attachment_url( $id ), ' ', implode( 'x', array_slice( wp_get_attachment_image_src( $id, 'full' ), 1, 2 ) );")"
  done < "$S/image-candidates.tsv"
  ;;
audit)
  # Read-only: backups, deployed theme files, plugin versions and LiteSpeed Cache release data.
  prod_only "$step"
  for b in "$HOME"/lhc-backups/*/; do
    echo "## $b"; ls -l --time-style=full-iso "$b"; sha256sum "$b"*
    for f in "$b"*.gz; do gzip -t "$f" && echo "gzip OK $(basename "$f")"; done
    [ -f "$b/files.tar.gz" ] && echo "files: $(tar tzf "$b/files.tar.gz" | wc -l)"
    [ -f "$b/db.sql.gz" ] && echo "tables: $(zcat "$b/db.sql.gz" | grep -c '^CREATE TABLE') | $(zcat "$b/db.sql.gz" | tail -1)"
  done
  ls -ld "$HOME/lhc-backups" "$HOME"/lhc-backups/*
  echo "## theme files"; (cd "$WP/wp-content/themes/lighthouse-church" && find . -type f -print0 | sort -z | xargs -0 sha256sum)
  echo "## versions"; w core version; php -v | head -1; w plugin list --fields=name,status,version,update_version
  echo "## litespeed-cache on wordpress.org"
  curl -sSf "https://api.wordpress.org/plugins/info/1.2/?action=plugin_information&slug=litespeed-cache&fields[sections]=1" |
    php -r '$d = json_decode(stream_get_contents(STDIN), true); foreach (["version", "requires", "tested", "requires_php", "last_updated"] as $k) { echo "$k: ", $d[$k] ?? "", "\n"; } echo substr(strip_tags($d["sections"]["changelog"] ?? ""), 0, 1500), "\n";'
  echo "## cron output files"; ls -la "$HOME/.logs"
  echo "## lhc-ops"; ls -la "$S" "$S/logs"
  ;;
export-db)
  # Read-only: prints the database backup base64-encoded, so it can be copied out through the cron output.
  prod_only "$step"
  f="$HOME/lhc-backups/20261025-202803/db.sql.gz"; sha256sum "$f"; base64 -w 0 "$f"; echo
  ;;
restore-test)
  # Restores a backup into an isolated temporary database and a temporary folder, never into the live site.
  # ~/lhc-ops/rt.cnf ([client] user, password, database of the temporary database) is written by a cron job
  # just before and removed here; the temporary database is deleted afterwards with the Hostinger API.
  prod_only "$step"
  B="$HOME/lhc-backups/20261025-202803"; T="$HOME/lhc-restore-test"; cnf="$S/rt.cnf"
  [ -f "$cnf" ] || { echo "missing $cnf"; exit 1; }
  live_db=$(w config get DB_NAME); rt_db=$(sed -n 's/^database=//p' "$cnf")
  [ -n "$rt_db" ] && [ "$rt_db" != "$live_db" ] || { echo "refused: temporary database must differ from the live one"; exit 1; }
  zcat "$B/db.sql.gz" | mysql --defaults-extra-file="$cnf"; echo "import exit ${PIPESTATUS[1]}"
  q() { mysql --defaults-extra-file="$cnf" -N -e "$1"; }
  echo "tables: $(q 'SHOW TABLES' | wc -l)"
  for t in wp_posts wp_postmeta wp_options wp_users wp_terms; do echo "$t restored=$(q "SELECT COUNT(*) FROM $t")"; done
  echo "siteurl=$(q "SELECT option_value FROM wp_options WHERE option_name='siteurl'") template=$(q "SELECT option_value FROM wp_options WHERE option_name='template'")"
  echo "pages: $(q "SELECT CONCAT(ID,':',post_name,':',post_status) FROM wp_posts WHERE post_type='page'" | tr '\n' ' ')"
  rm -f "$cnf"
  rm -rf "$T"; mkdir -p "$T"; chmod 700 "$T"
  tar xzf "$B/files.tar.gz" -C "$T"; echo "extract exit $?"
  echo "extracted files: $(find "$T/public_html" -type f | wc -l)"
  for f in wp-config.php wp-includes/version.php wp-content/themes/twentytwentyfive/style.css; do [ -f "$T/public_html/$f" ] && echo "present $f"; done
  grep -o "wp_version = '[^']*'" "$T/public_html/wp-includes/version.php"
  (cd "$T/public_html" && find wp-admin wp-includes -type f -print0 | sort -z | xargs -0 sha256sum) | sha256sum | sed 's/^/core files digest (backup) /'
  (cd "$WP" && find wp-admin wp-includes -type f -print0 | sort -z | xargs -0 sha256sum) | sha256sum | sed 's/^/core files digest (live)   /'
  rm -rf "$T"; echo "temporary folder removed"
  ;;
rollback)
  # Production: back to Twenty Twenty-Five and the previous homepage setting (never run so far).
  prod_only "$step"
  w theme activate twentytwentyfive
  w option update show_on_front "$(cat "$S/prev.show_on_front" 2>/dev/null || echo posts)"
  w litespeed-purge all 2>/dev/null || true; w cache flush
  w theme list; w option get show_on_front
  ;;
*) echo "unknown step $step"; exit 1 ;;
esac
) > "$log" 2>&1
rc=$?
echo "== exit $rc $(date -u +%FT%TZ)" >> "$log"
rm -f "$S/logs/$step.running"
if [ $rc -eq 0 ]; then touch "$S/logs/$step.done"; cat "$log"; else touch "$S/logs/$step.failed"; cat "$log"; echo "step $step failed: stopped"; exit 1; fi
done
