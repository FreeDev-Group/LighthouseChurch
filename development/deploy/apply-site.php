<?php
/**
 * Applies the reviewed site layout to the staging site, or to production when the fifth argument is
 * "production" (deployment approved by the Project Coordinator on 2026-12-10, D-029).
 *
 *   wp eval-file apply-site.php <pages-dir> <media-dir> <footer-file> [<force-slugs>] [production]
 *
 * - Copies the illustrations of <media-dir> (*.jpg) to wp-content/uploads/lhc/ and registers them in the
 *   Media Library once (page markup refers to them by the site-independent path /wp-content/uploads/lhc/<name>.jpg).
 * - Replaces the content of the nine pages with the files of <pages-dir> (Doc/content/pages/); WordPress keeps
 *   the previous content as a revision. Sets the page templates. A page someone edited in WordPress is skipped
 *   (it is that person's work) unless its slug is in <force-slugs> (comma-separated).
 * - Rebuilds "Menu principal" without "Donner" (D-022); the header "Donner" button is part of the theme and stays.
 * - Replaces the footer template part customisation with <footer-file>.
 *
 * Refuses to run on production without the fifth argument. Run a backup of the same site first.
 *
 * @package LightHouse_Church
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit( 1 );
}

/**
 * Prints one line of output.
 *
 * @param string $message Message.
 */
function lhc_site_say( $message ) {
	echo $message . "\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
}

$lhc_host = wp_parse_url( home_url(), PHP_URL_HOST );
if ( ( 'lighthousechurchbujumbura.org' === $lhc_host || 'www.lighthousechurchbujumbura.org' === $lhc_host ) && 'production' !== ( $args[4] ?? '' ) ) {
	lhc_site_say( "REFUSED  $lhc_host is the production site (fifth argument \"production\" missing)." );
	exit( 1 );
}
if ( count( $args ) < 3 ) {
	lhc_site_say( 'Use: wp eval-file apply-site.php <pages-dir> <media-dir> <footer-file>' );
	exit( 1 );
}
list( $lhc_pages_dir, $lhc_media_dir, $lhc_footer_file ) = array_map( 'untrailingslashit', array_slice( $args, 0, 3 ) );
// Optional 4th argument: comma-separated slugs of team-edited pages that may be overwritten anyway.
$lhc_force = isset( $args[3] ) ? array_filter( explode( ',', $args[3] ) ) : array();
lhc_site_say( "Site: $lhc_host" );

// The content comes from the reviewed repository files: keep the block markup as is.
kses_remove_filters();

// Pages this script does not change unless their slug is in <force-slugs>: the homepage stays as it is on staging
// (Project Coordinator, 2026-12-08); its corrections are applied only on his explicit decision.
$lhc_keep = array( 'accueil' );

// Page slug => source file, template, shown in the main menu (D-018, D-022).
$lhc_pages = array(
	'accueil'    => array( '01-accueil.html', 'page-full-width', true ),
	'a-propos'   => array( '02-a-propos.html', 'page-full-width', true ),
	'ministeres' => array( '03-ministeres.html', 'page-full-width', true ),
	'evenements' => array( '04-evenements.html', 'page-full-width', true ),
	'ressources' => array( '05-ressources.html', 'page-full-width', true ),
	'actualites' => array( '06-actualites.html', '', true ),
	'galerie'    => array( '07-galerie.html', 'page-full-width', true ),
	'donner'     => array( '08-donner.html', 'page-full-width', false ),
	'contact'    => array( '09-contact.html', 'page-full-width', true ),
	// Linked from the footer only; created when missing (D-030).
	'mentions-legales' => array( '10-mentions-legales.html', 'page-full-width', false, 'Mentions légales' ),
	'confidentialite'  => array( '11-confidentialite.html', 'page-full-width', false, 'Politique de confidentialité' ),
);

// 1. Illustrations.
require_once ABSPATH . 'wp-admin/includes/image.php';
$lhc_uploads = wp_upload_dir();
$lhc_target  = trailingslashit( $lhc_uploads['basedir'] ) . 'lhc';
wp_mkdir_p( $lhc_target );
// Photos from free sources: <media-dir>/credits.tsv (name, alt, source, licence, page) gives their alt text and credit.
$lhc_credits = array();
if ( is_readable( "$lhc_media_dir/credits.tsv" ) ) {
	foreach ( file( "$lhc_media_dir/credits.tsv", FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES ) as $lhc_line ) {
		$lhc_c                    = explode( "\t", $lhc_line );
		$lhc_credits[ $lhc_c[0] ] = $lhc_c;
	}
}
foreach ( glob( "$lhc_media_dir/*.jpg" ) as $lhc_source ) {
	$lhc_name = basename( $lhc_source );
	$lhc_file = "$lhc_target/$lhc_name";
	copy( $lhc_source, $lhc_file );
	$lhc_existing = get_posts(
		array(
			'post_type'   => 'attachment',
			'post_status' => 'inherit',
			'meta_key'    => '_wp_attached_file', // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_key
			'meta_value'  => "lhc/$lhc_name", // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_value
			'fields'      => 'ids',
		)
	);
	if ( $lhc_existing ) {
		wp_update_attachment_metadata( $lhc_existing[0], wp_generate_attachment_metadata( $lhc_existing[0], $lhc_file ) );
		lhc_site_say( "MEDIA  $lhc_name updated (ID {$lhc_existing[0]})" );
		continue;
	}
	$lhc_c  = isset( $lhc_credits[ basename( $lhc_name, '.jpg' ) ] ) ? $lhc_credits[ basename( $lhc_name, '.jpg' ) ] : null;
	$lhc_id = wp_insert_attachment(
		array(
			'post_mime_type' => 'image/jpeg',
			'post_title'     => $lhc_c ? $lhc_c[1] : 'Illustration ' . basename( $lhc_name, '.jpg' ),
			'post_content'   => $lhc_c
				? "Photo libre de droits (licence {$lhc_c[3]}), ne représente pas LightHouse Church. Source : {$lhc_c[2]} — {$lhc_c[4]}"
				: 'Illustration originale créée pour le site (Doc/content/media/illustrations.py), à remplacer par des photos approuvées de l’Église.',
			'post_status'    => 'inherit',
		),
		$lhc_file
	);
	if ( $lhc_c ) {
		update_post_meta( $lhc_id, '_wp_attachment_image_alt', $lhc_c[1] );
	}
	wp_update_attachment_metadata( $lhc_id, wp_generate_attachment_metadata( $lhc_id, $lhc_file ) );
	lhc_site_say( "MEDIA  $lhc_name added (ID $lhc_id)" );
}

// Site logo (header): <media-dir>/logo.png, registered once and set as the site logo.
if ( is_readable( "$lhc_media_dir/logo.png" ) ) {
	copy( "$lhc_media_dir/logo.png", "$lhc_target/logo.png" );
	$lhc_logo = get_posts(
		array(
			'post_type'   => 'attachment',
			'post_status' => 'inherit',
			'meta_key'    => '_wp_attached_file', // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_key
			'meta_value'  => 'lhc/logo.png', // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_value
			'fields'      => 'ids',
		)
	);
	$lhc_logo_id = $lhc_logo ? $lhc_logo[0] : wp_insert_attachment(
		array(
			'post_mime_type' => 'image/png',
			'post_title'     => 'Logo LightHouse Church',
			'post_status'    => 'inherit',
		),
		"$lhc_target/logo.png"
	);
	wp_update_attachment_metadata( $lhc_logo_id, wp_generate_attachment_metadata( $lhc_logo_id, "$lhc_target/logo.png" ) );
	update_post_meta( $lhc_logo_id, '_wp_attachment_image_alt', 'LightHouse Church Bujumbura' );
	update_option( 'site_logo', $lhc_logo_id );
	set_theme_mod( 'custom_logo', $lhc_logo_id );
	lhc_site_say( "LOGO   site logo set (ID $lhc_logo_id)" );
}

// 2. Pages. A page a person has edited in WordPress (it has an "_edit_last" user) belongs to that person's task
// (CLAUDE.md §6): it is skipped unless its slug is listed in <force-slugs>. It keeps its menu entry either way.
$lhc_menu    = array();
$lhc_skipped = array();
foreach ( $lhc_pages as $lhc_slug => $lhc_page ) {
	list( $lhc_file, $lhc_template, $lhc_in_menu ) = $lhc_page;
	$lhc_post = get_page_by_path( $lhc_slug, OBJECT, 'page' );
	if ( ! $lhc_post && isset( $lhc_page[3] ) ) {
		$lhc_new = wp_insert_post( array( 'post_type' => 'page', 'post_status' => 'publish', 'post_name' => $lhc_slug, 'post_title' => $lhc_page[3] ), true );
		if ( ! is_wp_error( $lhc_new ) ) {
			$lhc_post = get_post( $lhc_new );
			lhc_site_say( "PAGE   /$lhc_slug/ created (ID $lhc_new)" );
		}
	}
	if ( $lhc_post && 'confidentialite' === $lhc_slug ) {
		update_option( 'wp_page_for_privacy_policy', $lhc_post->ID );
	}
	if ( ! $lhc_post ) {
		lhc_site_say( "ERROR  page /$lhc_slug/ not found; nothing else changed for it." );
		continue;
	}
	$lhc_editor = (int) get_post_meta( $lhc_post->ID, '_edit_last', true );
	if ( in_array( $lhc_slug, $lhc_keep, true ) && ! in_array( $lhc_slug, $lhc_force, true ) ) {
		lhc_site_say( "KEEP   /$lhc_slug/ is not modified by this script (Project Coordinator, 2026-12-08)." );
	} elseif ( $lhc_editor && ! in_array( $lhc_slug, $lhc_force, true ) ) {
		$lhc_user      = get_userdata( $lhc_editor );
		$lhc_skipped[] = $lhc_slug;
		lhc_site_say( "SKIP   /$lhc_slug/ edited in WordPress by " . ( $lhc_user ? $lhc_user->user_login : "user $lhc_editor" ) . " (last change {$lhc_post->post_modified}); not changed." );
	} else {
		$lhc_path = "$lhc_pages_dir/$lhc_file";
		if ( ! is_readable( $lhc_path ) ) {
			lhc_site_say( "ERROR  $lhc_path not found." );
			exit( 1 );
		}
		wp_save_post_revision( $lhc_post->ID );
		// Query blocks in the files name categories by their staging IDs (3 Événements, 4 Ressources): use this site's IDs.
		$lhc_markup = preg_replace_callback(
			'/"taxQuery":\{"include":\{"category":\[(\d+)\]\}\}/',
			function ( $m ) {
				$slug = array( '3' => 'evenements', '4' => 'ressources' )[ $m[1] ] ?? '';
				$term = $slug ? get_category_by_slug( $slug ) : false;
				return $term ? '"taxQuery":{"include":{"category":[' . $term->term_id . ']}}' : $m[0];
			},
			file_get_contents( $lhc_path ) // phpcs:ignore WordPress.WP.AlternativeFunctions.file_get_contents_file_get_contents
		);
		$lhc_result = wp_update_post(
			wp_slash(
				array(
					'ID'           => $lhc_post->ID,
					'post_content' => $lhc_markup,
				)
			),
			true
		);
		if ( is_wp_error( $lhc_result ) ) {
			lhc_site_say( "ERROR  /$lhc_slug/: " . $lhc_result->get_error_message() );
			exit( 1 );
		}
		// Stored as the editor does; wp_update_post() rejects theme templates from the command line.
		if ( $lhc_template ) {
			update_post_meta( $lhc_post->ID, '_wp_page_template', $lhc_template );
		} else {
			delete_post_meta( $lhc_post->ID, '_wp_page_template' );
		}
		lhc_site_say( "PAGE   /$lhc_slug/ updated (ID {$lhc_post->ID}, template " . ( $lhc_template ? $lhc_template : 'default' ) . ')' );
	}
	if ( $lhc_in_menu ) {
		$lhc_menu[] = sprintf(
			'<!-- wp:navigation-link %s /-->',
			wp_json_encode(
				array(
					'label' => get_the_title( $lhc_post ),
					'type'  => 'page',
					'id'    => $lhc_post->ID,
					'url'   => 'accueil' === $lhc_slug ? '/' : "/$lhc_slug/",
					'kind'  => 'post-type',
				),
				JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES
			)
		);
	}
}
if ( $lhc_skipped ) {
	lhc_site_say( 'Skipped (edited by the team): ' . implode( ' ', $lhc_skipped ) );
}

// 3. Main menu.
$lhc_nav = get_posts(
	array(
		'post_type'   => 'wp_navigation',
		'post_status' => 'publish',
		'title'       => 'Menu principal',
		'numberposts' => 1,
	)
);
if ( $lhc_nav ) {
	wp_update_post(
		wp_slash(
			array(
				'ID'           => $lhc_nav[0]->ID,
				'post_content' => implode( "\n", $lhc_menu ),
			)
		)
	);
	lhc_site_say( "MENU   \"Menu principal\" (ID {$lhc_nav[0]->ID}) now has " . count( $lhc_menu ) . ' links, without Donner.' );
} else {
	lhc_site_say( 'ERROR  "Menu principal" not found; menu unchanged.' );
}

// 4. Header and footer template parts (same storage as a Site Editor customisation; "Reset" in the Site Editor
// restores the theme version). The header is read from header-final.html next to <footer-file>, when present.
/**
 * Creates or updates the customisation of a template part of the active theme.
 *
 * @param string $slug Template part slug (header, footer).
 * @param string $file Block markup file.
 */
function lhc_site_part( $slug, $file ) {
	$theme = get_stylesheet();
	$part  = get_posts(
		array(
			'post_type'   => 'wp_template_part',
			'post_status' => 'any',
			'name'        => $slug,
			'numberposts' => 1,
			'tax_query'   => array( // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_tax_query
				array(
					'taxonomy' => 'wp_theme',
					'field'    => 'name',
					'terms'    => $theme,
				),
			),
		)
	);
	$markup = file_get_contents( $file ); // phpcs:ignore WordPress.WP.AlternativeFunctions.file_get_contents_file_get_contents
	$id     = $part
		? wp_update_post( wp_slash( array( 'ID' => $part[0]->ID, 'post_content' => $markup ) ), true )
		: wp_insert_post( wp_slash( array( 'post_type' => 'wp_template_part', 'post_status' => 'publish', 'post_title' => ucfirst( $slug ), 'post_name' => $slug, 'post_content' => $markup ) ), true );
	if ( is_wp_error( $id ) ) {
		lhc_site_say( "ERROR  $slug: " . $id->get_error_message() );
		exit( 1 );
	}
	wp_set_object_terms( $id, $theme, 'wp_theme' );
	wp_set_object_terms( $id, $slug, 'wp_template_part_area' );
	lhc_site_say( strtoupper( $slug ) . " updated (ID $id)." );
}

$lhc_header_file = dirname( $lhc_footer_file ) . '/header-final.html';
if ( is_readable( $lhc_header_file ) ) {
	lhc_site_part( 'header', $lhc_header_file );
}
lhc_site_part( 'footer', $lhc_footer_file );

// 5. Additional CSS (Site Editor > Styles > Additional CSS): the block between the LHC markers is replaced by
// custom.css next to <footer-file>; CSS added by the team outside the markers is kept.
$lhc_css_file = dirname( $lhc_footer_file ) . '/custom.css';
if ( is_readable( $lhc_css_file ) ) {
	$lhc_gs   = WP_Theme_JSON_Resolver::get_user_data_from_wp_global_styles( wp_get_theme(), true );
	$lhc_json = json_decode( $lhc_gs['post_content'], true );
	if ( ! is_array( $lhc_json ) ) {
		$lhc_json = array( 'version' => 3, 'isGlobalStylesUserThemeJSON' => true );
	}
	$lhc_old = isset( $lhc_json['styles']['css'] ) ? $lhc_json['styles']['css'] : '';
	$lhc_old = trim( preg_replace( '#/\* BEGIN LHC \*/.*?/\* END LHC \*/#s', '', $lhc_old ) );
	$lhc_new = "/* BEGIN LHC */\n" . trim( file_get_contents( $lhc_css_file ) ) . "\n/* END LHC */"; // phpcs:ignore WordPress.WP.AlternativeFunctions.file_get_contents_file_get_contents
	$lhc_json['styles']['css'] = trim( $lhc_old . "\n\n" . $lhc_new );
	wp_update_post( wp_slash( array( 'ID' => $lhc_gs['ID'], 'post_content' => wp_json_encode( $lhc_json ) ) ) );
	lhc_site_say( "CSS    additional CSS updated (global styles ID {$lhc_gs['ID']})." );
}
