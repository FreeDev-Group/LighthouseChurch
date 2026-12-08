<?php
/**
 * Publishes the example articles of Doc/content/posts/ on the STAGING site (never production).
 *
 *   wp eval-file apply-posts.php <posts-dir>
 *
 * Each file starts with <!-- lhc-post {"slug","title","category","image","excerpt"} --> followed by block markup.
 * The articles are clearly marked "[Article d’exemple — à remplacer]" and only fill the Actualités page until the
 * team publishes real articles. An article is created when its slug is missing, updated when nobody has edited
 * it in WordPress, and left alone once a person has edited it (it is then that person's article).
 * The featured image is the illustration wp-content/uploads/lhc/<image>.jpg registered by apply-site.php.
 *
 * @package LightHouse_Church
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit( 1 );
}

$lhc_host = wp_parse_url( home_url(), PHP_URL_HOST );
if ( 'lighthousechurchbujumbura.org' === $lhc_host || 'www.lighthousechurchbujumbura.org' === $lhc_host ) {
	echo "REFUSED  $lhc_host is the production site.\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
	exit( 1 );
}
if ( empty( $args[0] ) || ! is_dir( $args[0] ) ) {
	echo "Use: wp eval-file apply-posts.php <posts-dir>\n";
	exit( 1 );
}
kses_remove_filters();

foreach ( glob( untrailingslashit( $args[0] ) . '/*.html' ) as $lhc_file ) {
	$lhc_raw = file_get_contents( $lhc_file ); // phpcs:ignore WordPress.WP.AlternativeFunctions.file_get_contents_file_get_contents
	if ( ! preg_match( '/^<!-- lhc-post (\{.*\}) -->\n/', $lhc_raw, $lhc_m ) ) {
		echo 'ERROR  ' . basename( $lhc_file ) . ": no lhc-post header\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
		exit( 1 );
	}
	$lhc_meta = json_decode( $lhc_m[1], true );
	$lhc_cat  = get_category_by_slug( $lhc_meta['category'] );
	$lhc_post = get_page_by_path( $lhc_meta['slug'], OBJECT, 'post' );
	if ( $lhc_post && get_post_meta( $lhc_post->ID, '_edit_last', true ) ) {
		echo "SKIP   {$lhc_meta['slug']} edited in WordPress; not changed.\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
		continue;
	}
	$lhc_data = array(
		'post_type'     => 'post',
		'post_status'   => 'publish',
		'post_name'     => $lhc_meta['slug'],
		'post_title'    => $lhc_meta['title'],
		'post_excerpt'  => $lhc_meta['excerpt'],
		'post_content'  => substr( $lhc_raw, strlen( $lhc_m[0] ) ),
		'post_category' => $lhc_cat ? array( $lhc_cat->term_id ) : array(),
	);
	if ( $lhc_post ) {
		$lhc_data['ID'] = $lhc_post->ID;
	}
	$lhc_id = $lhc_post ? wp_update_post( wp_slash( $lhc_data ), true ) : wp_insert_post( wp_slash( $lhc_data ), true );
	if ( is_wp_error( $lhc_id ) ) {
		echo "ERROR  {$lhc_meta['slug']}: " . $lhc_id->get_error_message() . "\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
		exit( 1 );
	}
	$lhc_img = get_posts(
		array(
			'post_type'   => 'attachment',
			'post_status' => 'inherit',
			'meta_key'    => '_wp_attached_file', // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_key
			'meta_value'  => "lhc/{$lhc_meta['image']}.jpg", // phpcs:ignore WordPress.DB.SlowDBQuery.slow_db_query_meta_value
			'fields'      => 'ids',
		)
	);
	if ( $lhc_img ) {
		set_post_thumbnail( $lhc_id, $lhc_img[0] );
	}
	echo ( $lhc_post ? 'UPDATE ' : 'ADD    ' ) . "{$lhc_meta['slug']} (ID $lhc_id, category " . ( $lhc_cat ? $lhc_cat->slug : 'none' ) . ', image ' . ( $lhc_img ? $lhc_img[0] : 'none' ) . ")\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
}
