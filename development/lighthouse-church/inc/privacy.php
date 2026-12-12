<?php
/**
 * Privacy policy support (D-030), kept in the theme because no plugin is approved for it (D-006).
 *
 * - Comments that were never approved (pending or spam) are deleted after 30 days, as the privacy policy says.
 * - The comment form links to the privacy policy page (Settings › Privacy).
 *
 * @package LightHouse_Church
 */

if ( ! defined( 'ABSPATH' ) ) {
	exit;
}

const LIGHTHOUSE_CHURCH_UNAPPROVED_COMMENT_DAYS = 30;

/**
 * Deletes pending and spam comments older than 30 days (permanently: they were never published).
 */
function lighthouse_church_delete_old_unapproved_comments() {
	foreach ( array( 'hold', 'spam' ) as $status ) {
		$ids = get_comments(
			array(
				'status'     => $status,
				'fields'     => 'ids',
				'number'     => 500,
				'date_query' => array(
					array(
						'column' => 'comment_date_gmt',
						'before' => LIGHTHOUSE_CHURCH_UNAPPROVED_COMMENT_DAYS . ' days ago',
					),
				),
			)
		);
		foreach ( $ids as $id ) {
			wp_delete_comment( $id, true );
		}
	}
}
add_action( 'lighthouse_church_comment_cleanup', 'lighthouse_church_delete_old_unapproved_comments' );

/**
 * Runs the clean-up once a day while the theme is active.
 */
function lighthouse_church_schedule_comment_cleanup() {
	if ( ! wp_next_scheduled( 'lighthouse_church_comment_cleanup' ) ) {
		wp_schedule_event( time() + HOUR_IN_SECONDS, 'daily', 'lighthouse_church_comment_cleanup' );
	}
}
add_action( 'init', 'lighthouse_church_schedule_comment_cleanup' );

/**
 * Stops the daily clean-up when another theme is activated.
 */
function lighthouse_church_unschedule_comment_cleanup() {
	wp_clear_scheduled_hook( 'lighthouse_church_comment_cleanup' );
}
add_action( 'switch_theme', 'lighthouse_church_unschedule_comment_cleanup' );

/**
 * Adds a link to the privacy policy above the comment form.
 *
 * @param array $defaults Comment form settings.
 * @return array
 */
function lighthouse_church_comment_form_privacy_link( $defaults ) {
	$url = get_privacy_policy_url();
	if ( $url ) {
		$defaults['comment_notes_before'] .= sprintf(
			'<p class="comment-notes">%s <a href="%s">%s</a>.</p>',
			esc_html__( 'Votre commentaire sera relu avant publication. Pour savoir comment vos données sont utilisées, consultez notre', 'lighthouse-church' ),
			esc_url( $url ),
			esc_html__( 'politique de confidentialité', 'lighthouse-church' )
		);
	}
	return $defaults;
}
add_filter( 'comment_form_defaults', 'lighthouse_church_comment_form_privacy_link' );
