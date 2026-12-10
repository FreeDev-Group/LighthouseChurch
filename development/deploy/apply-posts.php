<?php
/**
 * Publishes the articles of Doc/content/posts/ (presentations of TGC Africa articles with a link to the original,
 * D-029) on staging, or on production when the second argument is "production" (D-029).
 *
 *   wp eval-file apply-posts.php <posts-dir> [production]
 *
 * Each file starts with <!-- lhc-post {"slug","title","category","image","excerpt"} --> followed by block markup.
 * An article is created when its slug is missing, updated when nobody has edited it in WordPress, and left alone
 * once a person has edited it (it is then that person's article). The four earlier example articles ("[Article
 * d’exemple, à remplacer]") are moved to the trash unless someone edited them.
 * The featured image is the illustration wp-content/uploads/lhc/<image>.jpg registered by apply-site.php.
 *
 * @package LightHouse_Church
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit( 1 );
}

$lhc_host = wp_parse_url( home_url(), PHP_URL_HOST );
if ( ( 'lighthousechurchbujumbura.org' === $lhc_host || 'www.lighthousechurchbujumbura.org' === $lhc_host ) && 'production' !== ( $args[1] ?? '' ) ) {
	echo "REFUSED  $lhc_host is the production site (second argument \"production\" missing).\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
	exit( 1 );
}
if ( empty( $args[0] ) || ! is_dir( $args[0] ) ) {
	echo "Use: wp eval-file apply-posts.php <posts-dir>\n";
	exit( 1 );
}
kses_remove_filters();

foreach ( array( 'bienvenue-sur-notre-site', 'culte-du-dimanche', 'groupes-etude-biblique', 'ressource-lire-la-bible' ) as $lhc_old ) {
	$lhc_post = get_page_by_path( $lhc_old, OBJECT, 'post' );
	if ( $lhc_post && 'trash' !== $lhc_post->post_status ) {
		if ( get_post_meta( $lhc_post->ID, '_edit_last', true ) ) {
			echo "KEEP   example $lhc_old edited in WordPress; not removed.\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
		} else {
			wp_trash_post( $lhc_post->ID );
			echo "TRASH  example $lhc_old (ID {$lhc_post->ID})\n"; // phpcs:ignore WordPress.Security.EscapeOutput.OutputNotEscaped
		}
	}
}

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
