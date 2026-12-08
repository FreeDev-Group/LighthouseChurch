<?php
/**
 * Applies the reviewed site layout to the STAGING site (never production).
 *
 *   wp eval-file apply-site.php <pages-dir> <media-dir> <footer-file> [<force-slugs>]
 *
 * - Copies the illustrations of <media-dir> (*.jpg) to wp-content/uploads/lhc/ and registers them in the
 *   Media Library once (page markup refers to them by the site-independent path /wp-content/uploads/lhc/<name>.jpg).
 * - Replaces the content of the nine pages with the files of <pages-dir> (Doc/content/pages/); WordPress keeps
 *   the previous content as a revision. Sets the page templates. A page someone edited in WordPress is skipped
 *   (it is that person's work) unless its slug is in <force-slugs> (comma-separated).
 * - Rebuilds "Menu principal" without "Donner" (D-022); the header "Donner" button is part of the theme and stays.
 * - Replaces the footer template part customisation with <footer-file>.
 *
 * Refuses to run when the site address is the production one. Run a staging backup first.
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
if ( 'lighthousechurchbujumbura.org' === $lhc_host || 'www.lighthousechurchbujumbura.org' === $lhc_host ) {
	lhc_site_say( "REFUSED  $lhc_host is the production site. This script only updates staging." );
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

// Pages this script never changes: the homepage stays as it is on staging (Project Coordinator, 2026-12-08).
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
);

// 1. Illustrations.
require_once ABSPATH . 'wp-admin/includes/image.php';
$lhc_uploads = wp_upload_dir();
$lhc_target  = trailingslashit( $lhc_uploads['basedir'] ) . 'lhc';
wp_mkdir_p( $lhc_target );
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
	$lhc_id = wp_insert_attachment(
		array(
			'post_mime_type' => 'image/jpeg',
			'post_title'     => 'Illustration ' . basename( $lhc_name, '.jpg' ),
			'post_content'   => 'Illustration originale créée pour le site (Doc/content/media/illustrations.py), à remplacer par des photos approuvées de l’Église.',
			'post_status'    => 'inherit',
		),
		$lhc_file
	);
	wp_update_attachment_metadata( $lhc_id, wp_generate_attachment_metadata( $lhc_id, $lhc_file ) );
	lhc_site_say( "MEDIA  $lhc_name added (ID $lhc_id)" );
}

// 2. Pages. A page a person has edited in WordPress (it has an "_edit_last" user) belongs to that person's task
// (CLAUDE.md §6): it is skipped unless its slug is listed in <force-slugs>. It keeps its menu entry either way.
$lhc_menu    = array();
$lhc_skipped = array();
foreach ( $lhc_pages as $lhc_slug => $lhc_page ) {
	list( $lhc_file, $lhc_template, $lhc_in_menu ) = $lhc_page;
	$lhc_post = get_page_by_path( $lhc_slug, OBJECT, 'page' );
	if ( ! $lhc_post ) {
		lhc_site_say( "ERROR  page /$lhc_slug/ not found; nothing else changed for it." );
		continue;
	}
	$lhc_editor = (int) get_post_meta( $lhc_post->ID, '_edit_last', true );
	if ( in_array( $lhc_slug, $lhc_keep, true ) ) {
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
		$lhc_result = wp_update_post(
			wp_slash(
				array(
					'ID'           => $lhc_post->ID,
					'post_content' => file_get_contents( $lhc_path ), // phpcs:ignore WordPress.WP.AlternativeFunctions.file_get_contents_file_get_contents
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

// 4. Footer (same storage as a Site Editor customisation; "Reset" in the Site Editor restores the theme footer).
$lhc_footer = file_get_contents( $lhc_footer_file ); // phpcs:ignore WordPress.WP.AlternativeFunctions.file_get_contents_file_get_contents
$lhc_theme  = get_stylesheet();
$lhc_part   = get_posts(
	array(
		'post_type'   => 'wp_template_part',
		'post_status' => 'any',
		'name'        => 'footer',
		'numberposts' => 1,
		'tax_query'   => array( // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_tax_query
			array(
				'taxonomy' => 'wp_theme',
				'field'    => 'name',
				'terms'    => $lhc_theme,
			),
		),
	)
);
$lhc_part_id = $lhc_part
	? wp_update_post( wp_slash( array( 'ID' => $lhc_part[0]->ID, 'post_content' => $lhc_footer ) ), true )
	: wp_insert_post( wp_slash( array( 'post_type' => 'wp_template_part', 'post_status' => 'publish', 'post_title' => 'Footer', 'post_name' => 'footer', 'post_content' => $lhc_footer ) ), true );
if ( is_wp_error( $lhc_part_id ) ) {
	lhc_site_say( 'ERROR  footer: ' . $lhc_part_id->get_error_message() );
	exit( 1 );
}
wp_set_object_terms( $lhc_part_id, $lhc_theme, 'wp_theme' );
wp_set_object_terms( $lhc_part_id, 'footer', 'wp_template_part_area' );
lhc_site_say( "FOOTER updated (ID $lhc_part_id)." );
